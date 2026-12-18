library messaging_core;

import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto_core/crypto_core.dart';
import 'package:local_storage/local_storage.dart';
import 'package:provider_interfaces/provider_interfaces.dart';
import 'package:shared_models/shared_models.dart';

/// Orchestrates P2P-first encrypted sending, multi-provider offline fallback,
/// per-device delivery acknowledgments, and safe local retention.
class MessagingOrchestrator {
  final DuoCryptoEngine crypto;
  final LocalMessageRepository localRepo;
  final MultiProviderRouter router;

  MessagingOrchestrator({
    required this.crypto,
    required this.localRepo,
    required this.router,
  });

  /// Encrypts locally, persists immediately in SQLite/FTS5 as queuedLocally,
  /// and routes via P2P -> Secondary Queue -> Failover Provider -> Local Queue.
  Future<DuoMessage> sendTextMessage({
    required String messageId,
    required String relationshipId,
    required String senderUid,
    required String recipientUid,
    required List<DeviceRecord> recipientDevices,
    required String plaintext,
    bool isSilent = false,
    Duration? disappearAfter,
  }) async {
    final now = DateTime.now().toUtc();
    final idempotencyKey = 'msg-$messageId';

    var localMsg = DuoMessage(
      id: messageId,
      relationshipId: relationshipId,
      senderUid: senderUid,
      recipientUid: recipientUid,
      idempotencyKey: idempotencyKey,
      type: MessageType.text,
      state: MessageState.queuedLocally,
      plaintextBody: plaintext,
      isSilent: isSilent,
      disappearsAt: disappearAfter != null ? now.add(disappearAfter) : null,
      createdAt: now,
    );

    // 1. Always persist locally first (offline-first guarantee; never lost on network error)
    await localRepo.upsertMessage(localMsg);

    // 2. Fan-out encryption per authorized recipient device (phone + companion desktop)
    bool anyDeliveredP2P = false;
    bool anyQueuedCloud = false;

    for (final device in recipientDevices.where((d) => !d.revoked)) {
      final encrypted = await crypto.encryptForDevice(
        plaintext: Uint8List.fromList(utf8.encode(plaintext)),
        recipientX25519PubB64: device.x25519PublicKeyB64,
        associatedData: '$relationshipId:$messageId:${device.deviceId}',
      );

      final envelope = EncryptedEnvelope(
        messageId: messageId,
        relationshipId: relationshipId,
        recipientUid: recipientUid,
        recipientDeviceId: device.deviceId,
        idempotencyKey: '$idempotencyKey:${device.deviceId}',
        ciphertextB64: encrypted.ciphertextB64,
        nonceB64: encrypted.nonceB64,
        senderEphemeralPubB64: encrypted.ephemeralPublicKeyB64,
        messageType: MessageType.text,
      );

      final route = await router.dispatch(envelope);
      if (route.deliveredViaP2P) anyDeliveredP2P = true;
      if (route.usedProviderId != null) anyQueuedCloud = true;
    }

    // Separate transport upload ('sent') from confirmed receiver storage ('delivered')
    final nextState = anyDeliveredP2P
        ? MessageState.sent
        : (anyQueuedCloud ? MessageState.sent : MessageState.queuedLocally);

    localMsg = localMsg.copyWith(state: nextState);
    await localRepo.upsertMessage(localMsg);
    return localMsg;
  }

  /// Calculates capped exponential backoff delay for offline retry queue.
  static Duration computeBackoff(int attempt) {
    final seconds = (1 << attempt.clamp(0, 8)).clamp(2, 300);
    return Duration(seconds: seconds);
  }
}
