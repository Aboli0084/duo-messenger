# DUO — Technical Design Document (TDD)

## 1. Layered Architecture
1. **Client Layer (`apps/mobile`, `apps/desktop`)**: Flutter UI consuming shared Dart packages. Desktop uses an independent 3-pane layout (Navigation Rail + Module/Thread List + Active Workspace/Inspector).
2. **Domain & Messaging Core (`packages/shared_models`, `packages/messaging_core`)**: Strict state machines for `RelationshipState`, `MessageState` (`draft`, `queued_locally`, `sending`, `sent`, `delivered`, `read`, `failed`, `expired`, `deleted`), idempotency via UUIDv4, and per-device delivery tracking.
3. **Cryptographic Layer (`packages/crypto_core`)**:
   - Identity Keys: Ed25519 (signing) + X25519 (DH key agreement).
   - Session Ratchet: Double Ratchet with HKDF-SHA256 + XChaCha20-Poly1305 AEAD.
   - Multi-device: Per-device fan-out encryption (phone + desktop each maintain independent sessions).
   - Backup Encryption: Argon2id KDF from user's independent Recovery Secret -> 256-bit wrapping key -> XChaCha20-Poly1305 encrypted snapshot + SHA-256 integrity manifest.
4. **Local Data Layer (`packages/local_storage`)**: SQLite / SQLCipher with FTS5 virtual table (`local_search_index`) synchronized via triggers/repository hooks; deleted messages are purged from FTS5 immediately.
5. **Transport Layer (`packages/transport`)**:
   - **P2P First**: WebRTC `RTCPeerConnection` with ordered reliable `RTCDataChannel` for encrypted messages and chunked binary transfer.
   - **Signaling**: Short-lived TTL documents in Firestore (`signaling_sessions`) authenticated by relationship membership and replay-protected by monotonic nonces.
   - **STUN/TURN**: STUN preferred; TURN relay only when ICE fails on symmetric/restricted NAT.
6. **Multi-Provider Manager (`packages/provider_interfaces`)**:
   - Abstracts `PrimaryDataProvider`, `SecondaryMessageProvider`, `EncryptedBackupProvider`, `MediaStorageProvider`, `PushNotificationProvider`, `RealtimeTransportProvider`, `ProviderHealthMonitor`.
   - Failover sequence: P2P -> Primary Secondary (Cloudflare) -> Configured Backup Provider -> Local Persistent Queue with exponential backoff (never silent loss).
7. **Primary Backend (`backend/firebase`)**: Firebase Auth + Cloud Firestore (identities, public Discover profiles, relationships, invitations, signaling TTL, feature flags, admin roles).
8. **Secondary Backend (`backend/cloudflare`)**:
   - Cloudflare Workers (TypeScript, zero-VPS serverless API) with JWT verification, rate limiting, atomic D1 transactions, and direct-to-R2 presigned URLs for <=100 MB chunked uploads.
   - Cloudflare D1 (SQLite serverless) for opaque `encrypted_message_queue`, `message_delivery_state`, `backup_metadata`, `media_object_metadata`, `provider_allocation`, `retention_jobs`, `deletion_jobs`.
   - Cloudflare R2 for encrypted blobs (offline media, backup snapshots, temporary payloads).

## 2. Offline Messaging Flow (7-Day Max TTL)
1. Sender encrypts payload per recipient device -> assigns UUID + idempotency key.
2. If P2P unavailable, `POST /v1/queue/messages` stores ciphertext in D1 (or R2 for large payloads) and returns `201`.
3. Generic push notification sent (no plaintext preview).
4. Recipient reconnects -> `GET /v1/queue/messages` -> verifies signature & AEAD tag -> decrypts -> persists to SQLite + FTS5.
5. Recipient sends signed `POST /v1/queue/ack` -> Worker deletes queue object once all active recipient devices acknowledge (or marks per-device ack) and notifies sender.
6. Scheduled Cron Worker purges objects past `expires_at` (7 days) and marks status `expired`.
