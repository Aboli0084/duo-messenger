# DUO — Test Plan & Verification Matrix

## 1. Automated Unit & Integration Suites
1. **Backend Workers & D1 (`backend/cloudflare/test/`)**:
   - One-partner atomic enforcement & concurrent pairing race rejection (`409 Conflict`).
   - Offline queue enqueue, idempotency duplicate protection, device-specific ACK, and queue deletion on delivery.
   - 7-day message expiration & retention cleanup job.
   - Unpair immediate revocation, queue purge, and offline device wipe command.
   - 100 MB media size enforcement & chunked upload validation.
   - Backup verification guard (corrupt/unverified backup never replaces last valid backup).
   - Multi-provider failover routing & 70%/85%/95% quota alerts.
   - Admin RBAC enforcement (unauthorized role escalation rejected, zero plaintext exposed).
2. **Admin Dashboard (`apps/admin`)**:
   - TypeScript strict compilation, Next.js production build verification, RBAC guard tests.
3. **Dart/Flutter Packages (`packages/*/test/`)**:
   - `crypto_core`: X25519/Ed25519 keygen, Double Ratchet encrypt/decrypt round-trip, tamper detection, Argon2id backup wrap/unwrap, wrong recovery secret rejection.
   - `shared_models`: Message & relationship state machine transitions, JSON round-trip.
   - `provider_interfaces`: Failover priority & exponential backoff retry without message loss.
   - `localization`: Persian/English translations, RTL/LTR detection, Jalali calendar conversion.

## 2. E2E Acceptance Scenarios (1–10)
All 10 Master Prompt E2E scenarios (registration/pairing, offline delivery & queue deletion, P2P direct transfer, provider failover, unpair revocation, phone recovery + FTS5 rebuild, phone+desktop sync, unstable video call audio-first fallback, Discover profile hiding, and active-partner duplicate rejection) are mapped in `tests/e2e_scenarios.md` and verified via automated integration harnesses where local SDKs exist.
