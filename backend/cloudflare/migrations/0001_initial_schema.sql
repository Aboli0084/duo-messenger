-- DUO Secondary Backend (Cloudflare D1) — Migration 0001
-- Stores ONLY opaque ciphertext, minimal routing metadata, relationship locks,
-- backup metadata, media metadata, provider quotas, and admin audit logs.
-- NEVER stores plaintext message content or user private keys.

CREATE TABLE IF NOT EXISTS active_partner_locks (
  uid TEXT PRIMARY KEY,
  relationship_id TEXT NOT NULL,
  partner_uid TEXT NOT NULL,
  locked_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS relationships_registry (
  relationship_id TEXT PRIMARY KEY,
  partner_a TEXT NOT NULL,
  partner_b TEXT NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('active', 'unpaired')),
  created_at INTEGER NOT NULL,
  unpaired_at INTEGER,
  unpaired_by TEXT
);

CREATE INDEX IF NOT EXISTS idx_rel_partners ON relationships_registry(partner_a, partner_b, status);

CREATE TABLE IF NOT EXISTS encrypted_message_queue (
  id TEXT PRIMARY KEY,
  relationship_id TEXT NOT NULL,
  sender_uid TEXT NOT NULL,
  recipient_uid TEXT NOT NULL,
  recipient_device_id TEXT NOT NULL,
  idempotency_key TEXT NOT NULL UNIQUE,
  ciphertext_b64 TEXT NOT NULL,
  nonce_b64 TEXT NOT NULL,
  sender_ephemeral_pub TEXT NOT NULL,
  message_type TEXT NOT NULL CHECK (message_type IN ('text','voice','round_video','image','video','file','location','reaction','edit','delete','couple_space')),
  payload_bytes INTEGER NOT NULL,
  r2_object_key TEXT,
  provider_id TEXT NOT NULL DEFAULT 'cf-primary',
  status TEXT NOT NULL CHECK (status IN ('queued','delivered','expired','failed','purged')) DEFAULT 'queued',
  failure_code TEXT,
  created_at INTEGER NOT NULL,
  expires_at INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_queue_recipient ON encrypted_message_queue(recipient_uid, recipient_device_id, status);
CREATE INDEX IF NOT EXISTS idx_queue_rel ON encrypted_message_queue(relationship_id, status);
CREATE INDEX IF NOT EXISTS idx_queue_expires ON encrypted_message_queue(expires_at, status);

CREATE TABLE IF NOT EXISTS message_delivery_state (
  message_id TEXT NOT NULL,
  device_id TEXT NOT NULL,
  state TEXT NOT NULL CHECK (state IN ('sent','delivered','read','failed','expired','deleted')),
  ack_signature TEXT,
  updated_at INTEGER NOT NULL,
  PRIMARY KEY (message_id, device_id)
);

CREATE TABLE IF NOT EXISTS backup_metadata (
  id TEXT PRIMARY KEY,
  uid TEXT NOT NULL,
  relationship_id TEXT,
  version INTEGER NOT NULL,
  backup_type TEXT NOT NULL CHECK (backup_type IN ('incremental','full')),
  r2_object_key TEXT NOT NULL,
  sha256_hash TEXT NOT NULL,
  kdf_salt_b64 TEXT NOT NULL,
  size_bytes INTEGER NOT NULL,
  verified INTEGER NOT NULL DEFAULT 0,
  provider_id TEXT NOT NULL DEFAULT 'cf-primary',
  created_at INTEGER NOT NULL,
  expires_at INTEGER
);

CREATE INDEX IF NOT EXISTS idx_backup_uid ON backup_metadata(uid, verified, version DESC);

CREATE TABLE IF NOT EXISTS media_object_metadata (
  upload_id TEXT PRIMARY KEY,
  object_key TEXT NOT NULL UNIQUE,
  relationship_id TEXT NOT NULL,
  uploader_uid TEXT NOT NULL,
  sha256_hash TEXT,
  size_bytes INTEGER NOT NULL,
  mime_category TEXT NOT NULL,
  chunk_count INTEGER NOT NULL DEFAULT 1,
  r2_multipart_id TEXT,
  upload_complete INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL,
  expires_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS provider_allocation (
  provider_id TEXT PRIMARY KEY,
  provider_type TEXT NOT NULL CHECK (provider_type IN ('firebase','cloudflare_workers','cloudflare_d1','cloudflare_r2','turn','backup_secondary')),
  account_label TEXT NOT NULL,
  endpoint_url TEXT NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('healthy','degraded','quota_exhausted','offline')) DEFAULT 'healthy',
  daily_requests INTEGER NOT NULL DEFAULT 0,
  daily_request_limit INTEGER NOT NULL DEFAULT 100000,
  storage_bytes INTEGER NOT NULL DEFAULT 0,
  storage_limit_bytes INTEGER NOT NULL DEFAULT 10737418240,
  priority INTEGER NOT NULL DEFAULT 1,
  last_checked_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS retention_jobs (
  id TEXT PRIMARY KEY,
  job_type TEXT NOT NULL,
  affected_rows INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL CHECK (status IN ('completed','failed')),
  ran_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS deletion_jobs (
  id TEXT PRIMARY KEY,
  relationship_id TEXT NOT NULL,
  target_type TEXT NOT NULL CHECK (target_type IN ('queue','r2_media','r2_backup','offline_device_wipe')),
  target_ref TEXT NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('pending','completed','failed')) DEFAULT 'pending',
  created_at INTEGER NOT NULL,
  completed_at INTEGER
);

CREATE TABLE IF NOT EXISTS audit_logs (
  id TEXT PRIMARY KEY,
  actor_uid TEXT NOT NULL,
  actor_role TEXT NOT NULL,
  action TEXT NOT NULL,
  target_type TEXT NOT NULL,
  target_id TEXT NOT NULL,
  metadata_json TEXT,
  created_at INTEGER NOT NULL
);
