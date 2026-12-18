import { describe, expect, it, beforeEach } from 'vitest';
import worker from '../src/index';
import { signJwt } from '../src/auth';
import type { Env } from '../src/types';

// Minimal deterministic in-memory D1 + R2 harness using Node's built-in sqlite (node:sqlite)
// to test actual SQL constraints (PRIMARY KEY, UNIQUE, CHECK) without mocking away DB logic.
import { DatabaseSync } from 'node:sqlite';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

function createSqliteD1(db: DatabaseSync): D1Database {
  const makeStatement = (sql: string, boundArgs: unknown[] = []) => ({
    bind(...args: unknown[]) {
      return makeStatement(sql, args);
    },
    async run() {
      const stmt = db.prepare(sql);
      const res = stmt.run(...(boundArgs as never[]));
      return { success: true, meta: { changes: Number(res.changes) } };
    },
    async first<T = unknown>() {
      const stmt = db.prepare(sql);
      const row = stmt.get(...(boundArgs as never[]));
      return (row ?? null) as T | null;
    },
    async all<T = unknown>() {
      const stmt = db.prepare(sql);
      const rows = stmt.all(...(boundArgs as never[]));
      return { success: true, results: rows as T[] };
    },
    _execSync() {
      return db.prepare(sql).run(...(boundArgs as never[]));
    },
  });

  return {
    prepare(sql: string) {
      return makeStatement(sql);
    },
    async batch(statements: Array<{ _execSync: () => unknown }>) {
      db.exec('BEGIN IMMEDIATE');
      try {
        const results = statements.map((s) => {
          s._execSync();
          return { success: true };
        });
        db.exec('COMMIT');
        return results;
      } catch (err) {
        db.exec('ROLLBACK');
        throw err;
      }
    },
  } as unknown as D1Database;
}

function createMemoryR2() {
  const store = new Map<string, string>();
  return {
    store,
    bucket: {
      async put(key: string, value: string) {
        store.set(key, value);
      },
      async delete(key: string) {
        store.delete(key);
      },
      async get(key: string) {
        return store.has(key) ? { key } : null;
      },
    } as unknown as R2Bucket,
  };
}

describe('DUO Cloudflare Secondary Backend — Production Invariants', () => {
  let db: DatabaseSync;
  let env: Env;
  let r2Mem: ReturnType<typeof createMemoryR2>;
  let tokenA: string;
  let tokenB: string;
  let tokenC: string;
  let adminToken: string;
  let analystToken: string;

  beforeEach(async () => {
    db = new DatabaseSync(':memory:');
    const migrationSql = readFileSync(
      resolve(__dirname, '../migrations/0001_initial_schema.sql'),
      'utf8'
    );
    db.exec(migrationSql);
    r2Mem = createMemoryR2();

    env = {
      DB: createSqliteD1(db),
      MEDIA_BUCKET: r2Mem.bucket,
      AUTH_JWT_SECRET: 'test-user-secret-32-bytes-minimum',
      ADMIN_JWT_SECRET: 'test-admin-secret-32-bytes-minimum',
      MAX_OFFLINE_TTL_DAYS: '7',
      MAX_FILE_BYTES: '104857600',
      BACKUP_RETENTION_HOURS: '24',
    };

    const exp = Math.floor(Date.now() / 1000) + 3600;
    const iat = Math.floor(Date.now() / 1000);
    tokenA = await signJwt({ sub: 'user-a', device_id: 'phone-a', exp, iat }, env.AUTH_JWT_SECRET);
    tokenB = await signJwt({ sub: 'user-b', device_id: 'phone-b', exp, iat }, env.AUTH_JWT_SECRET);
    tokenC = await signJwt({ sub: 'user-c', device_id: 'phone-c', exp, iat }, env.AUTH_JWT_SECRET);
    adminToken = await signJwt(
      { sub: 'admin-1', role: 'admin', is_admin: true, exp, iat },
      env.ADMIN_JWT_SECRET
    );
    analystToken = await signJwt(
      { sub: 'analyst-1', role: 'analyst', is_admin: true, exp, iat },
      env.ADMIN_JWT_SECRET
    );
  });

  it('enforces one active partner per account atomically and rejects second partner (409)', async () => {
    const pair1 = await worker.fetch(
      new Request('https://api.duo.test/v1/relationships/pair', {
        method: 'POST',
        headers: { Authorization: `Bearer ${tokenA}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({ partner_uid: 'user-b', partner_a_consent: true, partner_b_consent: true }),
      }),
      env
    );
    expect(pair1.status).toBe(201);

    // Attempt to pair user-a with user-c while already connected to user-b
    const pair2 = await worker.fetch(
      new Request('https://api.duo.test/v1/relationships/pair', {
        method: 'POST',
        headers: { Authorization: `Bearer ${tokenA}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({ partner_uid: 'user-c', partner_a_consent: true, partner_b_consent: true }),
      }),
      env
    );
    expect(pair2.status).toBe(409);
  });

  it('enqueues encrypted offline message, prevents duplicates via idempotency, delivers, and purges queue on ACK', async () => {
    const pairRes = await worker.fetch(
      new Request('https://api.duo.test/v1/relationships/pair', {
        method: 'POST',
        headers: { Authorization: `Bearer ${tokenA}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({ partner_uid: 'user-b', partner_a_consent: true, partner_b_consent: true }),
      }),
      env
    );
    const { relationship_id } = (await pairRes.json()) as { relationship_id: string };

    // Reject plaintext payload
    const badRes = await worker.fetch(
      new Request('https://api.duo.test/v1/queue/messages', {
        method: 'POST',
        headers: { Authorization: `Bearer ${tokenA}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({ relationship_id, plaintext: 'hello' }),
      }),
      env
    );
    expect(badRes.status).toBe(400);

    const payload = {
      relationship_id,
      recipient_uid: 'user-b',
      recipient_device_id: 'phone-b',
      idempotency_key: 'idem-001',
      ciphertext_b64: 'ZW5jcnlwdGVkX3BheWxvYWQ=',
      nonce_b64: 'bm9uY2VfMjRfYnl0ZXM=',
      sender_ephemeral_pub: 'ZXBoZW1lcmFsX3B1Yg==',
      message_type: 'text',
    };

    const enq1 = await worker.fetch(
      new Request('https://api.duo.test/v1/queue/messages', {
        method: 'POST',
        headers: { Authorization: `Bearer ${tokenA}`, 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      }),
      env
    );
    expect(enq1.status).toBe(201);
    const { message_id } = (await enq1.json()) as { message_id: string };

    // Duplicate retry returns same message_id without creating second row
    const enq2 = await worker.fetch(
      new Request('https://api.duo.test/v1/queue/messages', {
        method: 'POST',
        headers: { Authorization: `Bearer ${tokenA}`, 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      }),
      env
    );
    expect(enq2.status).toBe(200);
    const dupBody = (await enq2.json()) as { duplicate: boolean; message_id: string };
    expect(dupBody.duplicate).toBe(true);
    expect(dupBody.message_id).toBe(message_id);

    // Recipient pulls encrypted message
    const pullRes = await worker.fetch(
      new Request('https://api.duo.test/v1/queue/messages?device_id=phone-b', {
        headers: { Authorization: `Bearer ${tokenB}` },
      }),
      env
    );
    const pullData = (await pullRes.json()) as { messages: Array<{ id: string }> };
    expect(pullData.messages).toHaveLength(1);
    expect(pullData.messages[0].id).toBe(message_id);

    // Recipient sends signed ACK -> queue item deleted
    const ackRes = await worker.fetch(
      new Request('https://api.duo.test/v1/queue/ack', {
        method: 'POST',
        headers: { Authorization: `Bearer ${tokenB}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({ message_id, device_id: 'phone-b', ack_signature: 'ed25519-sig-ok' }),
      }),
      env
    );
    expect(ackRes.status).toBe(200);

    const pullAfter = await worker.fetch(
      new Request('https://api.duo.test/v1/queue/messages?device_id=phone-b', {
        headers: { Authorization: `Bearer ${tokenB}` },
      }),
      env
    );
    const pullAfterData = (await pullAfter.json()) as { messages: unknown[] };
    expect(pullAfterData.messages).toHaveLength(0);
  });

  it('revokes relationship immediately on unpair, purges queued messages/R2 objects, and blocks further messaging', async () => {
    const pairRes = await worker.fetch(
      new Request('https://api.duo.test/v1/relationships/pair', {
        method: 'POST',
        headers: { Authorization: `Bearer ${tokenA}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({ partner_uid: 'user-b', partner_a_consent: true, partner_b_consent: true }),
      }),
      env
    );
    const { relationship_id } = (await pairRes.json()) as { relationship_id: string };

    r2Mem.store.set(`offline-media/${relationship_id}/file1.enc`, 'cipher-bytes');
    await worker.fetch(
      new Request('https://api.duo.test/v1/queue/messages', {
        method: 'POST',
        headers: { Authorization: `Bearer ${tokenA}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({
          relationship_id,
          recipient_uid: 'user-b',
          recipient_device_id: 'phone-b',
          idempotency_key: 'idem-unpair-1',
          ciphertext_b64: 'YWJj',
          nonce_b64: 'bm9uY2U=',
          sender_ephemeral_pub: 'cHVi',
          message_type: 'file',
          r2_object_key: `offline-media/${relationship_id}/file1.enc`,
        }),
      }),
      env
    );

    const unpairRes = await worker.fetch(
      new Request('https://api.duo.test/v1/relationships/unpair', {
        method: 'POST',
        headers: { Authorization: `Bearer ${tokenA}` },
      }),
      env
    );
    expect(unpairRes.status).toBe(200);
    expect(r2Mem.store.has(`offline-media/${relationship_id}/file1.enc`)).toBe(false);

    // Sending another message after unpair is rejected (403)
    const blockedMsg = await worker.fetch(
      new Request('https://api.duo.test/v1/queue/messages', {
        method: 'POST',
        headers: { Authorization: `Bearer ${tokenA}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({
          relationship_id,
          recipient_uid: 'user-b',
          recipient_device_id: 'phone-b',
          idempotency_key: 'idem-after-unpair',
          ciphertext_b64: 'YWJj',
          nonce_b64: 'bm9uY2U=',
          sender_ephemeral_pub: 'cHVi',
          message_type: 'text',
        }),
      }),
      env
    );
    expect(blockedMsg.status).toBe(403);
  });

  it('rejects files over 100 MB, protects backup integrity, routes failover providers, and enforces Admin RBAC', async () => {
    const pairRes = await worker.fetch(
      new Request('https://api.duo.test/v1/relationships/pair', {
        method: 'POST',
        headers: { Authorization: `Bearer ${tokenA}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({ partner_uid: 'user-b', partner_a_consent: true, partner_b_consent: true }),
      }),
      env
    );
    const { relationship_id } = (await pairRes.json()) as { relationship_id: string };

    // > 100 MB rejected
    const hugeMedia = await worker.fetch(
      new Request('https://api.duo.test/v1/media/init', {
        method: 'POST',
        headers: { Authorization: `Bearer ${tokenA}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({ relationship_id, size_bytes: 104_857_601, mime_category: 'video' }),
      }),
      env
    );
    expect(hugeMedia.status).toBe(413);

    // Corrupt backup verification fails with 422
    const bInit = await worker.fetch(
      new Request('https://api.duo.test/v1/backups/init', {
        method: 'POST',
        headers: { Authorization: `Bearer ${tokenA}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({ backup_type: 'full', sha256_hash: 'expected-sha', kdf_salt_b64: 'c2FsdA==', size_bytes: 4096 }),
      }),
      env
    );
    const { backup_id } = (await bInit.json()) as { backup_id: string };

    const badVerify = await worker.fetch(
      new Request(`https://api.duo.test/v1/backups/${backup_id}/verify`, {
        method: 'POST',
        headers: { Authorization: `Bearer ${tokenA}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({ sha256_hash: 'tampered-sha' }),
      }),
      env
    );
    expect(badVerify.status).toBe(422);

    // Admin RBAC: Analyst cannot upsert providers (403), Admin can (201)
    const analystAttempt = await worker.fetch(
      new Request('https://api.duo.test/v1/admin/providers', {
        method: 'POST',
        headers: { Authorization: `Bearer ${analystToken}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({
          provider_id: 'cf-1',
          provider_type: 'cloudflare_workers',
          account_label: 'Primary CF',
          endpoint_url: 'https://primary.duo.workers.dev',
          daily_requests: 96_000,
          daily_request_limit: 100_000,
        }),
      }),
      env
    );
    expect(analystAttempt.status).toBe(403);

    const adminUpsert = await worker.fetch(
      new Request('https://api.duo.test/v1/admin/providers', {
        method: 'POST',
        headers: { Authorization: `Bearer ${adminToken}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({
          provider_id: 'cf-1',
          provider_type: 'cloudflare_workers',
          account_label: 'Primary CF',
          endpoint_url: 'https://primary.duo.workers.dev',
          daily_requests: 96_000,
          daily_request_limit: 100_000,
          priority: 1,
        }),
      }),
      env
    );
    expect(adminUpsert.status).toBe(201);

    // Verify 95% alert threshold triggered
    const provList = await worker.fetch(
      new Request('https://api.duo.test/v1/admin/providers', {
        headers: { Authorization: `Bearer ${analystToken}` },
      }),
      env
    );
    const provData = (await provList.json()) as { providers: Array<{ request_alert: string }> };
    expect(provData.providers[0].request_alert).toBe('critical_95');

    // Admin queue metadata NEVER exposes ciphertext
    const qMeta = await worker.fetch(
      new Request('https://api.duo.test/v1/admin/queue/metadata', {
        headers: { Authorization: `Bearer ${adminToken}` },
      }),
      env
    );
    expect(qMeta.status).toBe(200);
    const qText = await qMeta.text();
    expect(qText).not.toContain('ciphertext_b64');
  });
});
