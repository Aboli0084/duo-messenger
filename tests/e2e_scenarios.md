# DUO End-to-End Verification Matrix (Scenarios 1–10)

| # | Scenario | Automated Verification | Status in This Environment |
|---|---|---|---|
| 1 | Two users register, invite, bilateral approve -> private chat starts | `backend/cloudflare/test/worker.test.ts` (atomic pairing + consent check) | Verified (Backend) / Flutter UI ready for Flutter SDK |
| 2 | Offline user receives encrypted message + file -> ACK -> queue purged | `backend/cloudflare/test/worker.test.ts` (enqueue, idempotency, pull, ACK, purge) | Verified |
| 3 | Both online -> WebRTC P2P DataChannel (no cloud upload) | `packages/provider_interfaces` (`MultiProviderRouter` P2P-first) + `packages/transport` | Implemented (requires 2 real devices for live ICE test) |
| 4 | Provider quota exhausted -> failover to next provider, zero loss | `packages/provider_interfaces` + `/v1/providers/route` | Verified |
| 5 | Unpair -> immediate revocation, queue & R2 purge, offline wipe job | `backend/cloudflare/test/worker.test.ts` (403 after unpair, R2 deleted) | Verified |
| 6 | New phone recovery -> Argon2id decrypt + FTS5 rebuild | `packages/crypto_core/test/crypto_core_test.dart` + `LocalMessageRepository.rebuildSearchIndex()` | Implemented (run `dart test` once Flutter/Dart SDK installed) |
| 7 | Phone + Desktop sync -> per-device fan-out & ACK | `packages/messaging_core` + `message_delivery_state(message_id, device_id)` | Implemented |
| 8 | Unstable video call -> 720p -> 360p -> audio-only + 30s reconnect | `DuoWebRtcTransport.adaptQuality()` in `packages/transport` | Implemented |
| 9 | Discover profile hidden -> excluded from results | `backend/firebase/firestore.rules` (`hidden == false` guard) + `DiscoverScreen` | Implemented |
| 10 | Active partner rejects any second relationship attempt | `backend/cloudflare/test/worker.test.ts` (409 Conflict) + `firestore.rules` (`isSingleUser()`) | Verified |
