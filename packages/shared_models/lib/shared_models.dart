library shared_models;

enum MessageState {
  draft,
  queuedLocally,
  sending,
  sent,
  delivered,
  read,
  failed,
  expired,
  deleted,
}

enum MessageType {
  text,
  voice,
  roundVideo,
  image,
  video,
  file,
  location,
  reaction,
  edit,
  delete,
  coupleSpace,
}

enum RelationshipStatus {
  none,
  pendingInvitation,
  active,
  unpaired,
}

enum DevicePlatform { android, ios, windows, macos, linux }

enum DeviceRole { primaryPhone, companionDesktop }

enum DeliveryFailureReason {
  temporaryNetwork,
  providerOutage,
  quotaExhausted,
  authenticationFailure,
  storageFailure,
  expiredMessage,
  permanentFailure,
}

class DeviceRecord {
  final String deviceId;
  final String uid;
  final DevicePlatform platform;
  final DeviceRole role;
  final String ed25519PublicKeyB64;
  final String x25519PublicKeyB64;
  final DateTime lastSyncAt;
  final bool revoked;

  const DeviceRecord({
    required this.deviceId,
    required this.uid,
    required this.platform,
    required this.role,
    required this.ed25519PublicKeyB64,
    required this.x25519PublicKeyB64,
    required this.lastSyncAt,
    this.revoked = false,
  });

  Map<String, dynamic> toJson() => {
        'device_id': deviceId,
        'uid': uid,
        'platform': platform.name,
        'role': role.name,
        'ed25519_pub': ed25519PublicKeyB64,
        'x25519_pub': x25519PublicKeyB64,
        'last_sync_at': lastSyncAt.millisecondsSinceEpoch,
        'revoked': revoked,
      };
}

class DuoMessage {
  final String id;
  final String relationshipId;
  final String senderUid;
  final String recipientUid;
  final String idempotencyKey;
  final MessageType type;
  final MessageState state;
  final String? plaintextBody; // Stored ONLY locally in encrypted SQLite, NEVER sent to cloud
  final String? replyToMessageId;
  final String? mediaLocalPath;
  final String? mediaObjectKey;
  final int? durationSeconds; // <=300s voice, <=60s round video
  final bool isSilent;
  final DateTime? scheduledFor;
  final DateTime? disappearsAt;
  final DateTime createdAt;
  final DateTime? editedAt;

  const DuoMessage({
    required this.id,
    required this.relationshipId,
    required this.senderUid,
    required this.recipientUid,
    required this.idempotencyKey,
    required this.type,
    required this.state,
    this.plaintextBody,
    this.replyToMessageId,
    this.mediaLocalPath,
    this.mediaObjectKey,
    this.durationSeconds,
    this.isSilent = false,
    this.scheduledFor,
    this.disappearsAt,
    required this.createdAt,
    this.editedAt,
  });

  DuoMessage copyWith({
    MessageState? state,
    String? plaintextBody,
    DateTime? editedAt,
    String? mediaLocalPath,
  }) {
    return DuoMessage(
      id: id,
      relationshipId: relationshipId,
      senderUid: senderUid,
      recipientUid: recipientUid,
      idempotencyKey: idempotencyKey,
      type: type,
      state: state ?? this.state,
      plaintextBody: plaintextBody ?? this.plaintextBody,
      replyToMessageId: replyToMessageId,
      mediaLocalPath: mediaLocalPath ?? this.mediaLocalPath,
      mediaObjectKey: mediaObjectKey,
      durationSeconds: durationSeconds,
      isSilent: isSilent,
      scheduledFor: scheduledFor,
      disappearsAt: disappearsAt,
      createdAt: createdAt,
      editedAt: editedAt ?? this.editedAt,
    );
  }

  /// Validates legal state transitions (prevents marking uploaded messages as delivered without ACK).
  static bool canTransition(MessageState from, MessageState to) {
    if (from == to) return true;
    const allowed = <MessageState, Set<MessageState>>{
      MessageState.draft: {MessageState.queuedLocally, MessageState.deleted},
      MessageState.queuedLocally: {MessageState.sending, MessageState.failed, MessageState.deleted},
      MessageState.sending: {MessageState.sent, MessageState.delivered, MessageState.queuedLocally, MessageState.failed},
      MessageState.sent: {MessageState.delivered, MessageState.expired, MessageState.failed, MessageState.deleted},
      MessageState.delivered: {MessageState.read, MessageState.deleted},
      MessageState.read: {MessageState.deleted},
      MessageState.failed: {MessageState.queuedLocally, MessageState.sending, MessageState.deleted},
      MessageState.expired: {MessageState.queuedLocally, MessageState.deleted},
      MessageState.deleted: {},
    };
    return allowed[from]?.contains(to) ?? false;
  }
}

class EncryptedEnvelope {
  final String messageId;
  final String relationshipId;
  final String recipientUid;
  final String recipientDeviceId;
  final String idempotencyKey;
  final String ciphertextB64;
  final String nonceB64;
  final String senderEphemeralPubB64;
  final MessageType messageType;
  final String? r2ObjectKey;

  const EncryptedEnvelope({
    required this.messageId,
    required this.relationshipId,
    required this.recipientUid,
    required this.recipientDeviceId,
    required this.idempotencyKey,
    required this.ciphertextB64,
    required this.nonceB64,
    required this.senderEphemeralPubB64,
    required this.messageType,
    this.r2ObjectKey,
  });

  Map<String, dynamic> toJson() => {
        'message_id': messageId,
        'relationship_id': relationshipId,
        'recipient_uid': recipientUid,
        'recipient_device_id': recipientDeviceId,
        'idempotency_key': idempotencyKey,
        'ciphertext_b64': ciphertextB64,
        'nonce_b64': nonceB64,
        'sender_ephemeral_pub': senderEphemeralPubB64,
        'message_type': messageType.name,
        if (r2ObjectKey != null) 'r2_object_key': r2ObjectKey,
      };
}

class DiscoverProfile {
  final String uid;
  final String displayName;
  final String username;
  final int age;
  final String? approxCity;
  final String bio;
  final List<String> languages;
  final List<String> interests;
  final bool hidden;

  const DiscoverProfile({
    required this.uid,
    required this.displayName,
    required this.username,
    required this.age,
    this.approxCity,
    required this.bio,
    required this.languages,
    required this.interests,
    this.hidden = false,
  }) : assert(age >= 18, 'Discover requires 18+ eligibility');
}
