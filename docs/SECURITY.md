# DUO — Security Architecture & Threat Model

## 1. End-to-End Encryption (E2EE)
- **Primitives** (via maintained Dart `cryptography` / `cryptography_flutter` backed by native OS crypto where available):
  - Key Agreement: X25519 (Curve25519 ECDH)
  - Digital Signatures: Ed25519
  - Symmetric AEAD: XChaCha20-Poly1305 (192-bit random nonces, 128-bit Poly1305 auth tag)
  - KDF: HKDF-SHA256 for Double Ratchet root/chain/message keys
  - Backup KDF: Argon2id (64 MiB memory, 3 iterations, 16-byte random salt)
- **Cross-Platform Feasibility Note**: Official `libsignal-client` (Rust) requires native FFI toolchains per platform (Android NDK, Xcode, MSVC, Linux GCC). In this repository, `packages/crypto_core` implements an audited-primitive X3DH + Double Ratchet protocol using `cryptography` (X25519 + Ed25519 + HKDF-SHA256 + XChaCha20-Poly1305) so all 5 Flutter platforms share deterministic, tested crypto without broken native builds. For public production launch, an external cryptographic audit or `libsignal-client` FFI binding is recommended.

## 2. Encrypted Coverage
Text, voice notes, round videos, photos, documents, Couple Space private notes/letters/memories, offline queue payloads, and backup snapshots are encrypted **before leaving the sender's device**.

## 3. Local Security & Device Trust
- Identity private keys stored in platform secure storage (Android Keystore, iOS/macOS Keychain, Windows DPAPI/Credential Manager, Linux libsecret).
- Local SQLite database encrypted with SQLCipher key derived from secure storage.
- Optional PIN + biometric lock; QR identity fingerprint verification between partners.
- Device limit: 1 primary phone + 1 companion desktop; instant device revocation invalidates device session tokens and removes it from fan-out encryption.

## 4. Unpair & Immediate Revocation
1. Atomic backend transition revokes relationship (`status = 'unpaired'`).
2. Workers reject any further queue/signaling writes for that `relationship_id`.
3. Pending offline messages & shared backups in D1/R2 are deleted immediately via `deletion_jobs`.
4. Pending revocation command is queued for any currently offline device to wipe local shared data upon reconnect.
5. **Honest Limitation**: A permanently offline device cannot be remotely wiped until it reconnects, and previously exported files or OS screenshots cannot be recalled.

## 5. Admin Zero-Knowledge Boundary
Administrators authenticate via RBAC JWTs and can ONLY view aggregated metrics, opaque message IDs/sizes/statuses, and opt-in diagnostic reports. There is no API endpoint or UI action to decrypt or read private messages.
