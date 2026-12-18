# DUO — Versioned REST API Specification (`/v1`)

Base URL: `https://<worker-subdomain>.workers.dev/v1`  
Authentication: `Authorization: Bearer <firebase-id-token-or-device-jwt>`  
Admin routes: `Authorization: Bearer <admin-rbac-jwt>` + role verification.

## 1. Health & Provider Status
- `GET /v1/health` — Public health check + version + maintenance status.
- `GET /v1/providers/route` — Returns healthiest eligible secondary provider endpoint and upload capability.

## 2. Relationship Atomic Guard
- `POST /v1/relationships/pair` — Atomically validates both users have `activePartner == null`, verifies bilateral consent + valid invitation/match, creates active relationship. Returns `409 Conflict` on simultaneous pairing race.
- `POST /v1/relationships/unpair` — Immediately revokes relationship, deletes pending D1 queue rows, schedules R2 object deletion, emits offline device wipe command.

## 3. Offline Encrypted Message Queue
- `POST /v1/queue/messages` — Enqueue ciphertext payload (`idempotency_key` prevents duplicates). Rejects plaintext or unauthenticated relationships.
- `GET /v1/queue/messages?device_id=<id>` — Fetch undelivered encrypted messages for the authenticated device.
- `POST /v1/queue/ack` — Submit signed device delivery acknowledgment; deletes queue item once delivered to target device(s).

## 4. Encrypted Media (<= 100 MB Direct/Chunked R2)
- `POST /v1/media/init` — Validates size <= 104,857,600 bytes (100 MB), returns upload session + chunk endpoints / signed R2 upload targets.
- `PUT /v1/media/chunk/:uploadId/:partNumber` — Uploads encrypted chunk (<= 10 MB per part, Worker streams directly to R2 multipart without buffering 100 MB).
- `POST /v1/media/complete/:uploadId` — Completes R2 multipart upload and verifies SHA-256 manifest.
- `GET /v1/media/:objectKey` — Streams encrypted blob to authorized relationship member.

## 5. Encrypted Backups
- `POST /v1/backups/init` — Registers new incremental/full backup metadata (`kdf_salt_b64`, `sha256_hash`).
- `POST /v1/backups/:id/verify` — Marks backup verified; only then allows expiring superseded backups (>24h).
- `GET /v1/backups/latest` — Lists latest verified full checkpoint + incremental chain.

## 6. Admin Operations (RBAC Protected — Zero Plaintext)
- `GET /v1/admin/overview` — Aggregated counts, delivery rate, storage usage, provider health.
- `GET /v1/admin/providers` & `POST /v1/admin/providers` — Monitor/configure providers & 70%/85%/95% quota alerts.
- `GET /v1/admin/queue/metadata` — Opaque message IDs, sizes, statuses, failure codes (never ciphertext/plaintext).
- `GET /v1/admin/audit-logs` — Immutable administrative action log.
- `POST /v1/admin/cleanup/run` — Trigger expired queue/backup retention job.
