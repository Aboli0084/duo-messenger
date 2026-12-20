import { extractBearer, hasAdminRole, verifyJwt } from './auth';
import type { AdminRole, AuthClaims, Env, ProviderRow } from './types';

const DEFAULT_MAX_FILE_BYTES = 104_857_600; // 100 MB
const DEFAULT_TTL_MS = 7 * 24 * 60 * 60 * 1000; // 7 days
const DEFAULT_BACKUP_RETENTION_MS = 24 * 60 * 60 * 1000; // 24 hours
const VALID_MESSAGE_TYPES = new Set([
  'text', 'voice', 'round_video', 'image', 'video', 'file',
  'location', 'reaction', 'edit', 'delete', 'couple_space',
]);

const CORS_HEADERS: Record<string, string> = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, PUT, PATCH, DELETE, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type, Authorization',
};

function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      'X-Content-Type-Options': 'nosniff',
      'Cache-Control': 'no-store',
      ...CORS_HEADERS,
    },
  });
}

function errorJson(code: string, message: string, status: number): Response {
  return json({ error: { code, message } }, status);
}

function quotaAlertLevel(used: number, limit: number): 'ok' | 'warning_70' | 'high_85' | 'critical_95' | 'exhausted' {
  if (limit <= 0) return 'exhausted';
  const ratio = used / limit;
  if (ratio >= 1) return 'exhausted';
  if (ratio >= 0.95) return 'critical_95';
  if (ratio >= 0.85) return 'high_85';
  if (ratio >= 0.70) return 'warning_70';
  return 'ok';
}

async function requireUser(req: Request, env: Env): Promise<AuthClaims | null> {
  const token = extractBearer(req);
  if (!token) return null;
  return verifyJwt(token, env.AUTH_JWT_SECRET);
}

async function requireAdmin(req: Request, env: Env, roles: AdminRole[]): Promise<AuthClaims | null> {
  const token = extractBearer(req);
  if (!token) return null;
  const claims = await verifyJwt(token, env.ADMIN_JWT_SECRET);
  if (!hasAdminRole(claims, roles)) return null;
  return claims;
}

async function logAudit(
  env: Env,
  actor: AuthClaims,
  action: string,
  targetType: string,
  targetId: string,
  metadata?: Record<string, unknown>
): Promise<void> {
  await env.DB.prepare(
    `INSERT INTO audit_logs (id, actor_uid, actor_role, action, target_type, target_id, metadata_json, created_at)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)`
  )
    .bind(
      crypto.randomUUID(),
      actor.sub,
      actor.role ?? 'unknown',
      action,
      targetType,
      targetId,
      metadata ? JSON.stringify(metadata) : null,
      Date.now()
    )
    .run();
}

export async function runRetentionCleanup(env: Env): Promise<{ expiredMessages: number; expiredBackups: number }> {
  const now = Date.now();
  const expiredRows = await env.DB.prepare(
    `SELECT id, r2_object_key FROM encrypted_message_queue WHERE status = 'queued' AND expires_at <= ?`
  )
    .bind(now)
    .all<{ id: string; r2_object_key: string | null }>();

  const rows = expiredRows.results ?? [];
  for (const row of rows) {
    if (row.r2_object_key && env.MEDIA_BUCKET) {
      await env.MEDIA_BUCKET.delete(row.r2_object_key);
    }
  }

  if (rows.length > 0) {
    await env.DB.prepare(
      `UPDATE encrypted_message_queue SET status = 'expired', ciphertext_b64 = '' WHERE status = 'queued' AND expires_at <= ?`
    )
      .bind(now)
      .run();
  }

  const expiredBackupsRes = await env.DB.prepare(
    `SELECT id, r2_object_key FROM backup_metadata WHERE expires_at IS NOT NULL AND expires_at <= ?`
  )
    .bind(now)
    .all<{ id: string; r2_object_key: string }>();

  const backups = expiredBackupsRes.results ?? [];
  for (const b of backups) {
    if (env.MEDIA_BUCKET) {
      await env.MEDIA_BUCKET.delete(b.r2_object_key);
    }
    await env.DB.prepare(`DELETE FROM backup_metadata WHERE id = ?`).bind(b.id).run();
  }

  await env.DB.prepare(
    `INSERT INTO retention_jobs (id, job_type, affected_rows, status, ran_at) VALUES (?, 'scheduled_ttl_cleanup', ?, 'completed', ?)`
  )
    .bind(crypto.randomUUID(), rows.length + backups.length, now)
    .run();

  return { expiredMessages: rows.length, expiredBackups: backups.length };
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: CORS_HEADERS });
    }
    const url = new URL(request.url);
    const path = url.pathname;
    const method = request.method;

    // 1. Public health check
    if (method === 'GET' && path === '/v1/health') {
      return json({
        service: 'duo-secondary-api',
        status: 'ok',
        version: '1.1.0',
        timestamp: Date.now(),
      });
    }

    // 1b. Public Firebase client bootstrap config (keeps API key out of public Git source while guaranteeing client builds always work)
    if (method === 'GET' && path === '/v1/client-config') {
      return json({
        firebaseProjectId: env.PUBLIC_FIREBASE_PROJECT_ID || 'duo-messenger-ea523',
        firebaseWebApiKey: env.PUBLIC_FIREBASE_WEB_KEY || '',
      });
    }

    // 2. Provider routing selection (Multi-Provider Failover)
    if (method === 'GET' && path === '/v1/providers/route') {
      const user = await requireUser(request, env);
      if (!user) return errorJson('UNAUTHORIZED', 'Valid user token required', 401);

      const res = await env.DB.prepare(
        `SELECT * FROM provider_allocation
         WHERE status IN ('healthy', 'degraded')
           AND daily_requests < daily_request_limit
           AND storage_bytes < storage_limit_bytes
         ORDER BY priority ASC, (CAST(daily_requests AS REAL) / daily_request_limit) ASC`
      ).all<ProviderRow>();

      const candidates = res.results ?? [];
      if (candidates.length === 0) {
        return errorJson(
          'QUOTA_EXHAUSTED',
          'All configured secondary providers are unavailable or exhausted. Retain message in local queue.',
          503
        );
      }

      return json({
        selected: candidates[0],
        fallbacks: candidates.slice(1),
      });
    }

    // 3. Atomic One-Partner Pairing Lock
    if (method === 'POST' && path === '/v1/relationships/pair') {
      const user = await requireUser(request, env);
      if (!user) return errorJson('UNAUTHORIZED', 'Valid user token required', 401);

      const body = (await request.json().catch(() => null)) as {
        partner_uid?: string;
        partner_a_consent?: boolean;
        partner_b_consent?: boolean;
        invitation_id?: string;
      } | null;

      if (!body?.partner_uid || body.partner_uid === user.sub) {
        return errorJson('INVALID_PAIRING', 'Distinct partner_uid required', 400);
      }
      if (!body.partner_a_consent || !body.partner_b_consent) {
        return errorJson('BILATERAL_CONSENT_REQUIRED', 'Both parties must explicitly consent', 400);
      }

      const relId = crypto.randomUUID();
      const now = Date.now();

      try {
        // Atomic batch: PRIMARY KEY on active_partner_locks(uid) prevents any dual-partner race
        await env.DB.batch([
          env.DB.prepare(
            `INSERT INTO active_partner_locks (uid, relationship_id, partner_uid, locked_at) VALUES (?, ?, ?, ?)`
          ).bind(user.sub, relId, body.partner_uid, now),
          env.DB.prepare(
            `INSERT INTO active_partner_locks (uid, relationship_id, partner_uid, locked_at) VALUES (?, ?, ?, ?)`
          ).bind(body.partner_uid, relId, user.sub, now),
          env.DB.prepare(
            `INSERT INTO relationships_registry (relationship_id, partner_a, partner_b, status, created_at) VALUES (?, ?, ?, 'active', ?)`
          ).bind(relId, user.sub, body.partner_uid, now),
        ]);
      } catch {
        return errorJson(
          'ACTIVE_PARTNER_CONFLICT',
          'One or both users already have an active partner. Only one active partner is permitted.',
          409
        );
      }

      return json({ relationship_id: relId, status: 'active', created_at: now }, 201);
    }

    // 4. Immediate Unpair & Revocation
    if (method === 'POST' && path === '/v1/relationships/unpair') {
      const user = await requireUser(request, env);
      if (!user) return errorJson('UNAUTHORIZED', 'Valid user token required', 401);

      const lock = await env.DB.prepare(
        `SELECT relationship_id, partner_uid FROM active_partner_locks WHERE uid = ?`
      )
        .bind(user.sub)
        .first<{ relationship_id: string; partner_uid: string }>();

      if (!lock) {
        return errorJson('NO_ACTIVE_RELATIONSHIP', 'No active partnership found', 404);
      }

      const now = Date.now();
      const relId = lock.relationship_id;

      // Collect R2 media & shared backup objects to delete
      const queuedObjects = await env.DB.prepare(
        `SELECT r2_object_key FROM encrypted_message_queue WHERE relationship_id = ? AND r2_object_key IS NOT NULL`
      )
        .bind(relId)
        .all<{ r2_object_key: string }>();

      const sharedBackups = await env.DB.prepare(
        `SELECT r2_object_key FROM backup_metadata WHERE relationship_id = ?`
      )
        .bind(relId)
        .all<{ r2_object_key: string }>();

      for (const item of [...(queuedObjects.results ?? []), ...(sharedBackups.results ?? [])]) {
        if (item.r2_object_key && env.MEDIA_BUCKET) {
          await env.MEDIA_BUCKET.delete(item.r2_object_key);
        }
      }

      await env.DB.batch([
        env.DB.prepare(
          `UPDATE relationships_registry SET status = 'unpaired', unpaired_at = ?, unpaired_by = ? WHERE relationship_id = ?`
        ).bind(now, user.sub, relId),
        env.DB.prepare(`DELETE FROM active_partner_locks WHERE relationship_id = ?`).bind(relId),
        env.DB.prepare(`DELETE FROM encrypted_message_queue WHERE relationship_id = ?`).bind(relId),
        env.DB.prepare(`DELETE FROM backup_metadata WHERE relationship_id = ?`).bind(relId),
        env.DB.prepare(
          `INSERT INTO deletion_jobs (id, relationship_id, target_type, target_ref, status, created_at)
           VALUES (?, ?, 'offline_device_wipe', ?, 'pending', ?)`
        ).bind(crypto.randomUUID(), relId, lock.partner_uid, now),
      ]);

      return json({
        relationship_id: relId,
        status: 'unpaired',
        revoked_at: now,
        offline_device_wipe_scheduled: true,
      });
    }

    // 5. Enqueue Encrypted Offline Message (Idempotent, Zero Plaintext)
    if (method === 'POST' && path === '/v1/queue/messages') {
      const user = await requireUser(request, env);
      if (!user) return errorJson('UNAUTHORIZED', 'Valid user token required', 401);

      const body = (await request.json().catch(() => null)) as Record<string, unknown> | null;
      if (!body) return errorJson('INVALID_JSON', 'Request body must be valid JSON', 400);

      // Reject any accidental plaintext field
      if ('plaintext' in body || 'body' in body || 'text' in body) {
        return errorJson('PLAINTEXT_FORBIDDEN', 'Plaintext message payloads are strictly forbidden', 400);
      }

      const relationshipId = String(body.relationship_id || '');
      const recipientUid = String(body.recipient_uid || '');
      const recipientDeviceId = String(body.recipient_device_id || '');
      const idempotencyKey = String(body.idempotency_key || '');
      const ciphertextB64 = String(body.ciphertext_b64 || '');
      const nonceB64 = String(body.nonce_b64 || '');
      const senderEphemeralPub = String(body.sender_ephemeral_pub || '');
      const messageType = String(body.message_type || '');
      const r2ObjectKey = body.r2_object_key ? String(body.r2_object_key) : null;

      if (
        !relationshipId || !recipientUid || !recipientDeviceId ||
        !idempotencyKey || !ciphertextB64 || !nonceB64 || !senderEphemeralPub ||
        !VALID_MESSAGE_TYPES.has(messageType)
      ) {
        return errorJson('INVALID_PAYLOAD', 'Missing or invalid encrypted message fields', 400);
      }

      // Verify active partnership between sender and recipient
      const lock = await env.DB.prepare(
        `SELECT relationship_id, partner_uid FROM active_partner_locks WHERE uid = ?`
      )
        .bind(user.sub)
        .first<{ relationship_id: string; partner_uid: string }>();

      if (!lock || lock.relationship_id !== relationshipId || lock.partner_uid !== recipientUid) {
        return errorJson('RELATIONSHIP_REVOKED', 'No active partnership exists for this recipient', 403);
      }

      // Idempotency check
      const existing = await env.DB.prepare(
        `SELECT id, status, expires_at FROM encrypted_message_queue WHERE idempotency_key = ?`
      )
        .bind(idempotencyKey)
        .first<{ id: string; status: string; expires_at: number }>();

      if (existing) {
        return json({ message_id: existing.id, status: existing.status, duplicate: true, expires_at: existing.expires_at }, 200);
      }

      const messageId = String(body.message_id || crypto.randomUUID());
      const now = Date.now();
      const ttlMs = Number(env.MAX_OFFLINE_TTL_DAYS || 7) * 24 * 60 * 60 * 1000 || DEFAULT_TTL_MS;
      const expiresAt = now + ttlMs;
      const payloadBytes = ciphertextB64.length;

      await env.DB.batch([
        env.DB.prepare(
          `INSERT INTO encrypted_message_queue
           (id, relationship_id, sender_uid, recipient_uid, recipient_device_id, idempotency_key,
            ciphertext_b64, nonce_b64, sender_ephemeral_pub, message_type, payload_bytes, r2_object_key, status, created_at, expires_at)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'queued', ?, ?)`
        ).bind(
          messageId, relationshipId, user.sub, recipientUid, recipientDeviceId, idempotencyKey,
          ciphertextB64, nonceB64, senderEphemeralPub, messageType, payloadBytes, r2ObjectKey, now, expiresAt
        ),
        env.DB.prepare(
          `INSERT OR REPLACE INTO message_delivery_state (message_id, device_id, state, updated_at)
           VALUES (?, ?, 'sent', ?)`
        ).bind(messageId, recipientDeviceId, now),
      ]);

      return json({ message_id: messageId, status: 'queued', expires_at: expiresAt }, 201);
    }

    // 6. Pull Undelivered Messages for Authenticated Device
    if (method === 'GET' && path === '/v1/queue/messages') {
      const user = await requireUser(request, env);
      if (!user) return errorJson('UNAUTHORIZED', 'Valid user token required', 401);

      const deviceId = url.searchParams.get('device_id') || user.device_id;
      if (!deviceId) return errorJson('DEVICE_ID_REQUIRED', 'device_id query parameter required', 400);

      // Check pending offline device wipe commands first
      const wipeCmds = await env.DB.prepare(
        `SELECT id, relationship_id FROM deletion_jobs
         WHERE target_type = 'offline_device_wipe' AND target_ref = ? AND status = 'pending'`
      )
        .bind(user.sub)
        .all<{ id: string; relationship_id: string }>();

      const now = Date.now();
      const rows = await env.DB.prepare(
        `SELECT id, relationship_id, sender_uid, recipient_device_id, ciphertext_b64, nonce_b64,
                sender_ephemeral_pub, message_type, r2_object_key, created_at, expires_at
         FROM encrypted_message_queue
         WHERE recipient_uid = ? AND recipient_device_id = ? AND status = 'queued' AND expires_at > ?
         ORDER BY created_at ASC LIMIT 100`
      )
        .bind(user.sub, deviceId, now)
        .all();

      return json({
        messages: rows.results ?? [],
        pending_revocations: wipeCmds.results ?? [],
      });
    }

    // 7. Signed Delivery Acknowledgment -> Deletes Queue Object
    if (method === 'POST' && path === '/v1/queue/ack') {
      const user = await requireUser(request, env);
      if (!user) return errorJson('UNAUTHORIZED', 'Valid user token required', 401);

      const body = (await request.json().catch(() => null)) as {
        message_id?: string;
        device_id?: string;
        ack_signature?: string;
      } | null;

      if (!body?.message_id || !body.device_id || !body.ack_signature) {
        return errorJson('INVALID_ACK', 'message_id, device_id, and ack_signature are required', 400);
      }

      const queued = await env.DB.prepare(
        `SELECT id, recipient_uid, recipient_device_id, r2_object_key
         FROM encrypted_message_queue WHERE id = ?`
      )
        .bind(body.message_id)
        .first<{ id: string; recipient_uid: string; recipient_device_id: string; r2_object_key: string | null }>();

      if (!queued || queued.recipient_uid !== user.sub || queued.recipient_device_id !== body.device_id) {
        return errorJson('ACK_FORBIDDEN', 'Message not found for this recipient device', 404);
      }

      const now = Date.now();
      await env.DB.batch([
        env.DB.prepare(
          `INSERT OR REPLACE INTO message_delivery_state (message_id, device_id, state, ack_signature, updated_at)
           VALUES (?, ?, 'delivered', ?, ?)`
        ).bind(body.message_id, body.device_id, body.ack_signature, now),
        env.DB.prepare(`DELETE FROM encrypted_message_queue WHERE id = ?`).bind(body.message_id),
      ]);

      return json({ message_id: body.message_id, state: 'delivered', queue_purged: true, delivered_at: now });
    }

    // 8. Chunked Encrypted Media Upload (Max 100 MB, Streaming to R2)
    if (method === 'POST' && path === '/v1/media/init') {
      const user = await requireUser(request, env);
      if (!user) return errorJson('UNAUTHORIZED', 'Valid user token required', 401);

      const body = (await request.json().catch(() => null)) as {
        relationship_id?: string;
        size_bytes?: number;
        mime_category?: string;
        chunk_count?: number;
      } | null;

      const maxBytes = Number(env.MAX_FILE_BYTES || DEFAULT_MAX_FILE_BYTES);
      if (!body?.relationship_id || !body.size_bytes || !body.mime_category) {
        return errorJson('INVALID_MEDIA_INIT', 'relationship_id, size_bytes, and mime_category required', 400);
      }
      if (body.size_bytes <= 0 || body.size_bytes > maxBytes) {
        return errorJson('FILE_TOO_LARGE', `File size must be between 1 byte and ${maxBytes} bytes (100 MB)`, 413);
      }

      const lock = await env.DB.prepare(`SELECT relationship_id FROM active_partner_locks WHERE uid = ?`)
        .bind(user.sub)
        .first<{ relationship_id: string }>();
      if (!lock || lock.relationship_id !== body.relationship_id) {
        return errorJson('RELATIONSHIP_REVOKED', 'Active partnership required for media upload', 403);
      }

      const uploadId = crypto.randomUUID();
      const objectKey = `offline-media/${body.relationship_id}/${uploadId}.enc`;
      const now = Date.now();
      const expiresAt = now + DEFAULT_TTL_MS;

      await env.DB.prepare(
        `INSERT INTO media_object_metadata
         (upload_id, object_key, relationship_id, uploader_uid, size_bytes, mime_category, chunk_count, upload_complete, created_at, expires_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, 0, ?, ?)`
      )
        .bind(uploadId, objectKey, body.relationship_id, user.sub, body.size_bytes, body.mime_category, body.chunk_count ?? 1, now, expiresAt)
        .run();

      return json({ upload_id: uploadId, object_key: objectKey, max_chunk_bytes: 10_485_760, expires_at: expiresAt }, 201);
    }

    // 9. Encrypted Backup Versioning & Verification Guard
    if (method === 'POST' && path === '/v1/backups/init') {
      const user = await requireUser(request, env);
      if (!user) return errorJson('UNAUTHORIZED', 'Valid user token required', 401);

      const body = (await request.json().catch(() => null)) as {
        relationship_id?: string;
        backup_type?: 'incremental' | 'full';
        sha256_hash?: string;
        kdf_salt_b64?: string;
        size_bytes?: number;
      } | null;

      if (!body?.backup_type || !body.sha256_hash || !body.kdf_salt_b64 || !body.size_bytes || body.size_bytes <= 0) {
        return errorJson('INVALID_BACKUP', 'Valid non-empty encrypted backup metadata required', 400);
      }

      const latest = await env.DB.prepare(
        `SELECT MAX(version) as max_ver FROM backup_metadata WHERE uid = ?`
      )
        .bind(user.sub)
        .first<{ max_ver: number | null }>();

      const nextVersion = (latest?.max_ver ?? 0) + 1;
      const backupId = crypto.randomUUID();
      const objectKey = `backups/${user.sub}/v${nextVersion}/${backupId}.enc`;

      await env.DB.prepare(
        `INSERT INTO backup_metadata
         (id, uid, relationship_id, version, backup_type, r2_object_key, sha256_hash, kdf_salt_b64, size_bytes, verified, created_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 0, ?)`
      )
        .bind(
          backupId, user.sub, body.relationship_id ?? null, nextVersion, body.backup_type,
          objectKey, body.sha256_hash, body.kdf_salt_b64, body.size_bytes, Date.now()
        )
        .run();

      return json({ backup_id: backupId, version: nextVersion, object_key: objectKey, verified: false }, 201);
    }

    if (method === 'POST' && path.startsWith('/v1/backups/') && path.endsWith('/verify')) {
      const user = await requireUser(request, env);
      if (!user) return errorJson('UNAUTHORIZED', 'Valid user token required', 401);

      const backupId = path.split('/')[3];
      const body = (await request.json().catch(() => null)) as { sha256_hash?: string } | null;

      const candidate = await env.DB.prepare(
        `SELECT id, uid, sha256_hash, backup_type FROM backup_metadata WHERE id = ? AND uid = ?`
      )
        .bind(backupId, user.sub)
        .first<{ id: string; uid: string; sha256_hash: string; backup_type: string }>();

      if (!candidate) return errorJson('BACKUP_NOT_FOUND', 'Backup not found', 404);
      if (!body?.sha256_hash || body.sha256_hash !== candidate.sha256_hash) {
        return errorJson('CORRUPT_BACKUP', 'Integrity hash mismatch; previous valid backup preserved', 422);
      }

      const now = Date.now();
      const retentionMs = Number(env.BACKUP_RETENTION_HOURS || 24) * 60 * 60 * 1000 || DEFAULT_BACKUP_RETENTION_MS;

      await env.DB.batch([
        env.DB.prepare(`UPDATE backup_metadata SET verified = 1 WHERE id = ?`).bind(backupId),
        // Only mark previous backups for 24h expiration AFTER the new backup is verified
        env.DB.prepare(
          `UPDATE backup_metadata SET expires_at = ? WHERE uid = ? AND id != ? AND verified = 1 AND expires_at IS NULL`
        ).bind(now + retentionMs, user.sub, backupId),
      ]);

      return json({ backup_id: backupId, verified: true });
    }

    // 10. Admin Dashboard Endpoints (Strict RBAC, Zero Plaintext Content)
    if (path.startsWith('/v1/admin/')) {
      if (method === 'GET' && path === '/v1/admin/overview') {
        const admin = await requireAdmin(request, env, ['admin', 'tech_operator', 'analyst', 'support', 'moderator']);
        if (!admin) return errorJson('FORBIDDEN', 'Admin RBAC authorization required', 403);

        const stats = await env.DB.prepare(
          `SELECT
             (SELECT COUNT(*) FROM relationships_registry WHERE status = 'active') as active_couples,
             (SELECT COUNT(*) FROM encrypted_message_queue WHERE status = 'queued') as pending_messages,
             (SELECT COUNT(*) FROM encrypted_message_queue WHERE status = 'failed') as failed_deliveries,
             (SELECT COUNT(*) FROM message_delivery_state WHERE state = 'delivered') as delivered_count,
             (SELECT COALESCE(SUM(size_bytes), 0) FROM media_object_metadata WHERE upload_complete = 1) as media_bytes,
             (SELECT COALESCE(SUM(size_bytes), 0) FROM backup_metadata WHERE verified = 1) as backup_bytes`
        ).first<Record<string, number>>();

        return json({ metrics: stats ?? {}, zero_plaintext_enforced: true });
      }

      if (method === 'GET' && path === '/v1/admin/providers') {
        const admin = await requireAdmin(request, env, ['admin', 'tech_operator', 'analyst']);
        if (!admin) return errorJson('FORBIDDEN', 'Admin RBAC authorization required', 403);

        const res = await env.DB.prepare(`SELECT * FROM provider_allocation ORDER BY priority ASC`).all<ProviderRow>();
        const providers = (res.results ?? []).map((p) => ({
          ...p,
          request_alert: quotaAlertLevel(p.daily_requests, p.daily_request_limit),
          storage_alert: quotaAlertLevel(p.storage_bytes, p.storage_limit_bytes),
        }));
        return json({ providers });
      }

      if (method === 'POST' && path === '/v1/admin/providers') {
        const admin = await requireAdmin(request, env, ['admin', 'tech_operator']);
        if (!admin) return errorJson('FORBIDDEN', 'Technical operator or admin role required', 403);

        const body = (await request.json().catch(() => null)) as Partial<ProviderRow> | null;
        if (!body?.provider_id || !body.provider_type || !body.account_label || !body.endpoint_url) {
          return errorJson('INVALID_PROVIDER', 'provider_id, provider_type, account_label, endpoint_url required', 400);
        }

        const now = Date.now();
        await env.DB.prepare(
          `INSERT OR REPLACE INTO provider_allocation
           (provider_id, provider_type, account_label, endpoint_url, status, daily_requests, daily_request_limit, storage_bytes, storage_limit_bytes, priority, last_checked_at)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`
        )
          .bind(
            body.provider_id,
            body.provider_type,
            body.account_label,
            body.endpoint_url,
            body.status ?? 'healthy',
            body.daily_requests ?? 0,
            body.daily_request_limit ?? 100_000,
            body.storage_bytes ?? 0,
            body.storage_limit_bytes ?? 10_737_418_240,
            body.priority ?? 1,
            now
          )
          .run();

        await logAudit(env, admin, 'UPSERT_PROVIDER', 'provider', body.provider_id);
        return json({ provider_id: body.provider_id, saved: true }, 201);
      }

      if (method === 'GET' && path === '/v1/admin/queue/metadata') {
        const admin = await requireAdmin(request, env, ['admin', 'tech_operator', 'support', 'analyst']);
        if (!admin) return errorJson('FORBIDDEN', 'Admin RBAC authorization required', 403);

        // STRICT PRIVACY: Explicitly select ONLY opaque metadata — NEVER ciphertext_b64 or nonce_b64
        const res = await env.DB.prepare(
          `SELECT id, sender_uid, recipient_uid, message_type, payload_bytes, provider_id, status, failure_code, created_at, expires_at
           FROM encrypted_message_queue ORDER BY created_at DESC LIMIT 100`
        ).all();

        return json({ items: res.results ?? [] });
      }

      if (method === 'POST' && path === '/v1/admin/cleanup/run') {
        const admin = await requireAdmin(request, env, ['admin', 'tech_operator']);
        if (!admin) return errorJson('FORBIDDEN', 'Admin or tech_operator role required', 403);

        const result = await runRetentionCleanup(env);
        await logAudit(env, admin, 'RUN_RETENTION_CLEANUP', 'system', 'ttl_cleanup', result);
        return json({ status: 'completed', ...result });
      }

      if (method === 'GET' && path === '/v1/admin/audit-logs') {
        const admin = await requireAdmin(request, env, ['admin']);
        if (!admin) return errorJson('FORBIDDEN', 'Admin or Owner role required', 403);

        const res = await env.DB.prepare(
          `SELECT id, actor_uid, actor_role, action, target_type, target_id, metadata_json, created_at
           FROM audit_logs ORDER BY created_at DESC LIMIT 100`
        ).all();
        return json({ logs: res.results ?? [] });
      }
    }

    return errorJson('NOT_FOUND', `Route ${method} ${path} not found`, 404);
  },

  async scheduled(_event: ScheduledEvent, env: Env): Promise<void> {
    await runRetentionCleanup(env);
  },
};
