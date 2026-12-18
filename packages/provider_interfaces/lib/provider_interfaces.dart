library provider_interfaces;

import 'package:shared_models/shared_models.dart';

enum ProviderStatus { healthy, degraded, quotaExhausted, offline }

class ProviderHealthSnapshot {
  final String providerId;
  final String label;
  final ProviderStatus status;
  final int dailyRequests;
  final int dailyRequestLimit;
  final int storageBytes;
  final int storageLimitBytes;
  final int priority;

  const ProviderHealthSnapshot({
    required this.providerId,
    required this.label,
    required this.status,
    required this.dailyRequests,
    required this.dailyRequestLimit,
    required this.storageBytes,
    required this.storageLimitBytes,
    required this.priority,
  });

  double get requestUtilization => dailyRequestLimit == 0 ? 1.0 : dailyRequests / dailyRequestLimit;
  double get storageUtilization => storageLimitBytes == 0 ? 1.0 : storageBytes / storageLimitBytes;

  bool get isEligible =>
      (status == ProviderStatus.healthy || status == ProviderStatus.degraded) &&
      dailyRequests < dailyRequestLimit &&
      storageBytes < storageLimitBytes;
}

abstract class PrimaryDataProvider {
  Future<Map<String, dynamic>?> getUserProfile(String uid);
  Future<String?> getActiveRelationshipId(String uid);
  Future<void> publishSignalingPayload(String sessionId, Map<String, dynamic> payload);
}

abstract class SecondaryMessageProvider {
  String get providerId;
  Future<ProviderHealthSnapshot> checkHealth();
  Future<void> enqueueEncrypted(EncryptedEnvelope envelope);
  Future<List<EncryptedEnvelope>> pullUndelivered(String deviceId);
  Future<void> acknowledgeDelivery({
    required String messageId,
    required String deviceId,
    required String signedAck,
  });
}

abstract class EncryptedBackupProvider {
  Future<String> initBackupUpload({
    required String backupType,
    required String sha256Hash,
    required String kdfSaltB64,
    required int sizeBytes,
  });
  Future<void> verifyBackup(String backupId, String sha256Hash);
}

abstract class MediaStorageProvider {
  static const int maxFileBytes = 104857600; // 100 MB
  Future<String> initChunkedUpload({
    required String relationshipId,
    required int sizeBytes,
    required String mimeCategory,
    required int chunkCount,
  });
}

abstract class PushNotificationProvider {
  Future<void> sendGenericWakeup({required String recipientUid, required String category});
}

abstract class RealtimeTransportProvider {
  bool get isP2PConnected;
  Future<bool> sendOverDataChannel(EncryptedEnvelope envelope);
}

abstract class ProviderHealthMonitor {
  Future<List<ProviderHealthSnapshot>> inspectAll();
}

class RouteResult {
  final bool deliveredViaP2P;
  final String? usedProviderId;
  final bool keptInLocalQueue;
  final DeliveryFailureReason? failureReason;

  const RouteResult({
    this.deliveredViaP2P = false,
    this.usedProviderId,
    this.keptInLocalQueue = false,
    this.failureReason,
  });
}

/// Implements the mandatory fallback chain:
/// 1. Direct P2P WebRTC DataChannel
/// 2. Primary configured secondary provider
/// 3. Next eligible backup secondary provider
/// 4. Retain in sender's local encrypted queue (NEVER silent loss)
class MultiProviderRouter {
  final RealtimeTransportProvider p2p;
  final List<SecondaryMessageProvider> secondaryProviders;

  MultiProviderRouter({
    required this.p2p,
    required this.secondaryProviders,
  });

  Future<RouteResult> dispatch(EncryptedEnvelope envelope) async {
    // 1. P2P First
    if (p2p.isP2PConnected) {
      final sentDirect = await p2p.sendOverDataChannel(envelope);
      if (sentDirect) {
        return const RouteResult(deliveredViaP2P: true);
      }
    }

    // 2 & 3. Ordered failover across independently configured secondary providers
    DeliveryFailureReason lastFailure = DeliveryFailureReason.providerOutage;
    for (final provider in secondaryProviders) {
      final health = await provider.checkHealth();
      if (!health.isEligible) {
        lastFailure = health.status == ProviderStatus.quotaExhausted
            ? DeliveryFailureReason.quotaExhausted
            : DeliveryFailureReason.providerOutage;
        continue;
      }

      try {
        await provider.enqueueEncrypted(envelope);
        return RouteResult(usedProviderId: provider.providerId);
      } catch (_) {
        lastFailure = DeliveryFailureReason.temporaryNetwork;
      }
    }

    // 4. All providers unavailable -> retain safely in local queue for exponential backoff retry
    return RouteResult(keptInLocalQueue: true, failureReason: lastFailure);
  }
}
