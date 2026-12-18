# DUO — Database Schema (Primary Firebase, Secondary D1/R2, Local SQLite)

## 1. Primary Backend — Cloud Firestore Collections
| Collection | Purpose | Retention |
|---|---|---|
| `users/{uid}` | Private account metadata, DOB (for 18+ check), activeRelationshipId, status, deviceIds | Until account deletion |
| `public_profiles/{uid}` | Discover-only public fields (displayName, username, age, approxCity, languages, interests, hidden). Zero email/phone/exact location. | While Discover enabled |
| `devices/{deviceId}` | uid, platform (android/ios/windows/macos/linux), role (primary_phone/desktop), ed25519PublicKey, x25519PreKeyBundle, revokedAt | Until revoked/deleted |
| `relationships/{relId}` | partnerA, partnerB, status (active/unpaired), createdAt, unpairedAt, unpairedBy | Metadata retained per audit policy; shared payloads purged on unpair |
| `invitations/{invId}` | inviterUid, inviteeUid, tokenHash, status (pending/accepted/confirmed/rejected/expired), expiresAt (7d) | 7 days TTL |
| `discovery_preferences/{uid}` | minAge, maxAge, languages, interests, approxCity, discoverEnabled | User controlled |
| `likes/{likeId}` | fromUid, toUid, createdAt | Until match/unpair |
| `matches/{matchId}` | userA, userB, approvedByA, approvedByB, status | 7 days if unconfirmed |
| `connection_requests/{reqId}` | fromUid, toUid, status, expiresAt (7d) | 7 days |
| `blocks/{blockId}` | blockerUid, blockedUid, createdAt | Until unblocked |
| `reports/{reportId}` | reporterUid, targetUid, category, userConsentedEvidence, status | Per moderation policy |
| `signaling_sessions/{sessionId}` | relationshipId, offer/answer SDP, ICE candidates, nonce, expiresAt (5 min) | Auto-deleted <= 5 min |
| `app_settings/{key}` | Public config, min supported versions, maintenance mode | Persistent |
| `admin_roles/{uid}` | role (owner/admin/tech_operator/support/moderator/analyst), mfaRequired | Persistent |
| `feature_flags/{flag}` | enabled, rolloutPercent, updatedBy | Persistent |
| `security_events/{eventId}` | uid, eventType, ipHash, severity, createdAt | 90 days |
| `support_ticket_metadata/{ticketId}` | uid, category, priority, diagnosticsOptIn, status, assignedTo | 1 year |

## 2. Secondary Backend — Cloudflare D1 (SQLite)
Defined in `backend/cloudflare/migrations/0001_initial_schema.sql`:
- `encrypted_message_queue` (id, relationship_id, sender_uid, recipient_uid, recipient_device_id, idempotency_key UNIQUE, ciphertext_b64, nonce_b64, sender_ephemeral_pub, message_type, payload_bytes, r2_object_key, status, created_at, expires_at [7d])
- `message_delivery_state` (message_id, device_id, state, ack_signature, updated_at)
- `backup_metadata` (id, uid, relationship_id, version, backup_type [incremental/full], r2_object_key, sha256_hash, kdf_salt_b64, size_bytes, verified, created_at, expires_at)
- `media_object_metadata` (object_key, relationship_id, uploader_uid, sha256_hash, size_bytes, mime_category, chunk_count, upload_complete, created_at, expires_at)
- `provider_allocation` (provider_id, provider_type, account_label, status, daily_requests, daily_request_limit, storage_bytes, storage_limit_bytes, health_score, last_checked_at)
- `retention_jobs` & `deletion_jobs` (id, job_type, target_id, status, attempts, created_at, completed_at)
- `audit_logs` (id, actor_uid, actor_role, action, target_type, target_id, created_at)

## 3. Secondary Object Storage — Cloudflare R2 Prefixes
- `offline-media/{relationshipId}/{objectId}.enc` (max 100 MB, 7d TTL)
- `backups/{uid}/{version}/{backupId}.enc` (24h full checkpoint, previous kept 24h)
- `temp-payloads/{relationshipId}/{id}.enc` (short-lived)

## 4. Local Encrypted SQLite (`packages/local_storage`)
Tables: `local_messages`, `local_conversations`, `local_media_index`, `local_drafts`, `local_search_index` (FTS5), `local_device_state`, `local_sync_state`, `local_shared_data`, `local_pending_operations`.
