# DUO — Architecture Decision Records (ADRs) & Known Limitations

## ADR-001: Cloudflare Workers as Trusted API Layer alongside Firebase Spark
- **Decision**: Keep Firebase Auth + Firestore on the Spark free tier, and route trusted atomic operations (pairing lock, offline queue, R2 multipart media, admin API) through Cloudflare Workers + D1.
- **Reason**: Firebase Cloud Functions require the paid Blaze plan. Workers provide a generous free tier with global edge execution and native D1/R2 bindings.

## ADR-002: Cross-Platform E2EE Implementation (`packages/crypto_core`)
- **Decision**: Implement X3DH + Double Ratchet using maintained `cryptography` primitives (X25519, Ed25519, HKDF-SHA256, XChaCha20-Poly1305) and Argon2id for backups.
- **Limitation**: Binding Rust `libsignal-client` via FFI requires native toolchains across 5 OSes (Android NDK, Xcode, MSVC, Linux). Before public GA, `crypto_core` should undergo an independent cryptographic audit or swap its internal engine to `libsignal-client` behind the existing `CryptoEngine` interface.

## ADR-003: WebRTC TURN & Free-Tier Limits
- **Limitation**: Direct P2P works on most Wi-Fi/cone-NAT networks via free STUN, but symmetric/carrier NATs require TURN relay. Free TURN quotas are limited; operators must monitor TURN usage via the Admin Dashboard and degrade gracefully to offline encrypted queue when TURN is unavailable.

## ADR-004: Build Environment Audit (Phase 00)
- **Observed Environment**: Windows host with Node.js v26.15.0, Git, and Python 3.15. **Flutter/Dart SDK and Rust/Cargo are not installed** on this build machine.
- **Impact**: Cloudflare Workers + D1 backend tests and Next.js Admin Dashboard builds/tests are executed and verified directly here. Flutter/Dart packages and apps (`apps/mobile`, `apps/desktop`, `packages/*`) are implemented in full idiomatic Dart/Flutter with unit tests, and require running `flutter pub get && flutter test` on a machine with Flutter SDK 3.24+ installed. iOS/macOS releases additionally require a macOS host with Xcode and an Apple Developer account for APNs/PushKit.
