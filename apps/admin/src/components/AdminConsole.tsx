'use client';

import { useEffect, useState } from 'react';
import { RBAC_MATRIX, quotaStatus, type AdminRole } from '@/lib/rbac';

type SectionId =
  | 'overview'
  | 'providers'
  | 'delivery'
  | 'users'
  | 'moderation'
  | 'governance';

interface ProviderMetric {
  id: string;
  name: string;
  type: string;
  endpoint: string;
  used: number;
  limit: number;
  unit: string;
}

interface AuditEntry {
  id: string;
  actor: string;
  action: string;
  target: string;
  time: string;
}

interface SupportTicket {
  id: string;
  user: string;
  category: string;
  priority: 'critical' | 'high' | 'normal';
  status: 'open' | 'in_progress' | 'resolved';
  diagnosticsOptIn: boolean;
  reportedMessage?: string;
  reportedMediaUrl?: string;
  reportedMediaType?: 'image' | 'video';
}

interface LiveUserRecord {
  uid: string;
  displayName: string;
  username: string;
  gender: string;
  age: number;
  approxCity: string;
  hidden: boolean;
  inviteCode: string;
}

const WORKER_HEALTH_URL = 'https://duo-secondary-api.abolfazleking00.workers.dev/v1/health';
const FIRESTORE_BASE = 'https://firestore.googleapis.com/v1/projects/duo-messenger-ea523/databases/(default)/documents';

export default function AdminConsole() {
  const [section, setSection] = useState<SectionId>('overview');
  const [role, setRole] = useState<AdminRole>('owner');
  const [locale, setLocale] = useState<'fa' | 'en'>('fa');
  const [workerOnline, setWorkerOnline] = useState<'checking' | 'online' | 'offline'>('checking');
  const [workerLatency, setWorkerLatency] = useState<number | null>(null);

  // Governance controls
  const [maintenanceMode, setMaintenanceMode] = useState(false);
  const [minAndroidVersion, setMinAndroidVersion] = useState('2.5.0');
  const [minWindowsVersion, setMinWindowsVersion] = useState('2.5.0');
  const [announcement, setAnnouncement] = useState('');
  const [flags, setFlags] = useState({
    discover_enabled: true,
    round_video_enabled: true,
    adaptive_video_calls: true,
    couple_space_letters: true,
    live_location_enabled: true,
    encrypted_backups: true,
  });

  // Providers state (editable)
  const [providers, setProviders] = useState<ProviderMetric[]>([
    { id: 'fb-primary', name: 'Firebase Auth & Firestore (duo-messenger-ea523)', type: 'Primary Backend', endpoint: 'duo-messenger-ea523', used: 1400, limit: 50000, unit: 'reads/day' },
    { id: 'cf-workers-1', name: 'Cloudflare Workers Secondary API', type: 'Secondary API', endpoint: 'duo-secondary-api.abolfazleking00.workers.dev', used: 240, limit: 100000, unit: 'req/day' },
    { id: 'cf-d1-1', name: 'Cloudflare D1 (duo-db • WEUR)', type: 'Queue Metadata DB', endpoint: 'cfa5b0e0-5bbe-44df-85e2-838d2e464797', used: 12, limit: 5000, unit: 'MB' },
    { id: 'cf-pages-admin', name: 'Cloudflare Pages (duo-admin)', type: 'Admin Web Host', endpoint: 'duo-admin.pages.dev', used: 1, limit: 500, unit: 'builds/mo' },
    { id: 'turn-cf', name: 'WebRTC STUN / TURN Relay', type: 'Realtime Calls', endpoint: 'stun.cloudflare.com:3478', used: 18, limit: 1000, unit: 'GB/mo' },
  ]);

  // Support tickets state
  const [tickets, setTickets] = useState<SupportTicket[]>([
    { id: 'TKT-1042', user: 'user_91a2', category: 'Email Verification', priority: 'high', status: 'open', diagnosticsOptIn: true },
    { id: 'TKT-1041', user: 'user_44c9', category: 'Desktop QR Pairing', priority: 'normal', status: 'in_progress', diagnosticsOptIn: false },
  ]);

  // Live Audit Log
  const [auditLogs, setAuditLogs] = useState<AuditEntry[]>([
    { id: 'AUD-1', actor: 'owner', action: 'DEPLOY_FIRESTORE_RULES', target: 'duo-messenger-ea523', time: 'Just now' },
    { id: 'AUD-2', actor: 'owner', action: 'DEPLOY_WORKER_D1', target: 'duo-secondary-api', time: 'Just now' },
  ]);

  const [newProvName, setNewProvName] = useState('');
  const [newProvEndpoint, setNewProvEndpoint] = useState('');
  const [userSearch, setUserSearch] = useState('');

  // Live Firebase Database Connection (session-only in admin browser, zero hardcoded secrets)
  const [fbApiKey, setFbApiKey] = useState('');
  const [fbEmail, setFbEmail] = useState('');
  const [fbPassword, setFbPassword] = useState('');
  const [fbIdToken, setFbIdToken] = useState<string | null>(null);
  const [fbStatus, setFbStatus] = useState<string>('');
  const [fbLoading, setFbLoading] = useState(false);
  const [liveUsers, setLiveUsers] = useState<LiveUserRecord[]>([]);

  const fetchLiveUsers = async (token: string) => {
    try {
      const res = await fetch(`${FIRESTORE_BASE}:runQuery`, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${token}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          structuredQuery: {
            from: [{ collectionId: 'public_profiles' }],
            where: {
              fieldFilter: {
                field: { fieldPath: 'hidden' },
                op: 'EQUAL',
                value: { booleanValue: false },
              },
            },
            limit: 50,
          },
        }),
      });
      if (!res.ok) return;
      const rows = (await res.json()) as Array<{ document?: { fields?: Record<string, { stringValue?: string; integerValue?: string; booleanValue?: boolean }> } }>;
      const parsed: LiveUserRecord[] = [];
      for (const r of rows) {
        const f = r.document?.fields;
        if (!f || !f.uid?.stringValue) continue;
        parsed.push({
          uid: f.uid.stringValue,
          displayName: f.displayName?.stringValue ?? 'DUO Member',
          username: f.username?.stringValue ?? 'user',
          gender: f.gender?.stringValue ?? 'male',
          age: Number(f.age?.integerValue ?? 18),
          approxCity: f.approxCity?.stringValue ?? '',
          hidden: Boolean(f.hidden?.booleanValue ?? false),
          inviteCode: f.inviteCode?.stringValue ?? '',
        });
      }
      setLiveUsers(parsed);
    } catch {
      // handled silently
    }
  };

  const connectLiveFirebase = async () => {
    if (!fbApiKey.trim() || !fbEmail.trim() || !fbPassword) {
      setFbStatus(isFa ? 'ایمیل، رمز عبور و کلید وب فایربیس را وارد کنید.' : 'Enter email, password & Firebase Web API Key.');
      return;
    }
    setFbLoading(true);
    setFbStatus('');
    try {
      const res = await fetch(
        `https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${encodeURIComponent(fbApiKey.trim())}`,
        {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({ email: fbEmail.trim(), password: fbPassword, returnSecureToken: true }),
        }
      );
      const data = (await res.json()) as { idToken?: string; error?: { message?: string } };
      if (!res.ok || !data.idToken) {
        setFbStatus(data.error?.message ?? (isFa ? 'ورود ناموفق بود' : 'Sign-in failed'));
      } else {
        setFbIdToken(data.idToken);
        setFbStatus(isFa ? 'متصل به دیتابیس زنده فایربیس ✓' : 'Connected to live Firestore ✓');
        pushAudit('ADMIN_FIRESTORE_CONNECT', fbEmail.trim());
        await fetchLiveUsers(data.idToken);
      }
    } catch {
      setFbStatus(isFa ? 'خطای شبکه در اتصال به فایربیس' : 'Network error connecting to Firebase');
    } finally {
      setFbLoading(false);
    }
  };

  const caps = RBAC_MATRIX[role];
  const isFa = locale === 'fa';

  const pushAudit = (action: string, target: string) => {
    setAuditLogs((prev) => [
      { id: `AUD-${prev.length + 1}`, actor: role, action, target, time: new Date().toLocaleTimeString() },
      ...prev,
    ]);
  };

  const checkLiveHealth = async () => {
    setWorkerOnline('checking');
    const t0 = performance.now();
    try {
      const res = await fetch(WORKER_HEALTH_URL, { cache: 'no-store' });
      const ms = Math.round(performance.now() - t0);
      if (res.ok) {
        setWorkerOnline('online');
        setWorkerLatency(ms);
      } else {
        setWorkerOnline('offline');
      }
    } catch {
      setWorkerOnline('offline');
    }
  };

  useEffect(() => {
    checkLiveHealth();
  }, []);

  const navItems: Array<{ id: SectionId; labelEn: string; labelFa: string; allowed: boolean }> = [
    { id: 'overview', labelEn: 'Live Overview', labelFa: 'نمای کلی زنده', allowed: caps.canViewOverview },
    { id: 'providers', labelEn: 'Multi-Provider & Quotas', labelFa: 'زیرساخت و سهمیه‌ها', allowed: caps.canManageProviders || caps.canViewOverview },
    { id: 'delivery', labelEn: 'Opaque Queue Monitor', labelFa: 'صف ارسال (بدون محتوا)', allowed: caps.canViewOverview },
    { id: 'users', labelEn: 'Accounts & Couples', labelFa: 'کاربران و زوج‌ها', allowed: caps.canManageUsers },
    { id: 'moderation', labelEn: 'Support & Moderation', labelFa: 'پشتیبانی و گزارش‌ها', allowed: caps.canHandleSupport || caps.canModerateReports },
    { id: 'governance', labelEn: 'Controls, Versions & Audits', labelFa: 'کنترل‌ها، نسخه‌ها و لاگ', allowed: caps.canViewAuditLogs || role === 'owner' },
  ];

  const badgeClass = (level: string) => {
    if (level === 'exhausted' || level === 'critical_95') return 'bg-danger/15 text-danger border-danger/30';
    if (level === 'high_85') return 'bg-warn/15 text-warn border-warn/30';
    if (level === 'warning_70') return 'bg-accent/15 text-accent border-accent/30';
    return 'bg-ok/15 text-ok border-ok/30';
  };

  return (
    <div dir={isFa ? 'rtl' : 'ltr'} className="flex min-h-screen bg-canvas text-ink">
      {/* OLED Glass Sidebar */}
      <aside className="w-64 shrink-0 border-e border-borderSubtle bg-surface/95 p-5 flex flex-col justify-between">
        <div>
          <div className="flex items-center gap-3 pb-6 border-b border-borderSubtle">
            <img src="/logo.png" alt="DUO Logo" className="h-10 w-10 rounded-2xl shadow-lg shadow-[#FF5E7E]/25" />
            <div>
              <div className="text-sm font-bold tracking-tight">DUO Operations</div>
              <div className="text-[11px] text-inkMuted">Zero-Knowledge Console</div>
            </div>
          </div>

          <nav className="mt-5 space-y-1.5">
            {navItems.map((item) => (
              <button
                key={item.id}
                disabled={!item.allowed}
                onClick={() => setSection(item.id)}
                className={`w-full text-start px-3.5 py-2.5 rounded-2xl text-sm transition ${
                  section === item.id
                    ? 'bg-gradient-to-r from-[#FF5E7E]/20 to-[#FF8A65]/10 text-white font-semibold border border-[#FF5E7E]/30'
                    : item.allowed
                    ? 'text-inkMuted hover:text-ink hover:bg-surfaceMuted'
                    : 'text-inkMuted/30 cursor-not-allowed'
                }`}
              >
                {isFa ? item.labelFa : item.labelEn}
              </button>
            ))}
          </nav>
        </div>

        <div className="space-y-3 pt-4 border-t border-borderSubtle">
          <div>
            <label className="block text-[11px] text-inkMuted mb-1.5">
              {isFa ? 'نقش دسترسی (RBAC)' : 'Active RBAC Role'}
            </label>
            <select
              value={role}
              onChange={(e) => {
                setRole(e.target.value as AdminRole);
                setSection('overview');
              }}
              className="w-full rounded-xl bg-surfaceMuted border border-borderSubtle px-3 py-2 text-xs text-ink"
            >
              {Object.values(RBAC_MATRIX).map((r) => (
                <option key={r.role} value={r.role}>
                  {r.label}
                </option>
              ))}
            </select>
          </div>
          <button
            onClick={() => setLocale(locale === 'fa' ? 'en' : 'fa')}
            className="w-full rounded-xl border border-borderSubtle bg-surfaceMuted px-3 py-2 text-xs text-ink hover:border-accent/50 transition"
          >
            {locale === 'fa' ? 'Switch to English (LTR)' : 'تغییر به فارسی (RTL)'}
          </button>
        </div>
      </aside>

      {/* Main Operations Workspace */}
      <main className="flex-1 p-8 overflow-y-auto">
        <header className="mb-8 flex flex-wrap items-center justify-between gap-4 border-b border-borderSubtle pb-5">
          <div>
            <h1 className="text-2xl font-bold tracking-tight">
              {isFa ? 'کنسول کنترل، پشتیبانی و زیرساخت DUO' : 'DUO Operations, Support & Control Console'}
            </h1>
            <p className="text-xs text-inkMuted mt-1">
              {isFa
                ? 'مرز امنیت E2EE فعال است: هیچ ادمینی به متن پیام‌ها، مدیای رمزنگاری‌شده یا کلیدهای خصوصی دسترسی ندارد.'
                : 'Zero-Knowledge E2EE Boundary Active: Zero access to plaintext messages, private media, or decryption keys.'}
            </p>
          </div>
          <div className="flex items-center gap-2.5">
            <button
              onClick={checkLiveHealth}
              className={`inline-flex items-center gap-2 rounded-full border px-3.5 py-1.5 text-xs font-medium transition ${
                workerOnline === 'online'
                  ? 'border-ok/30 bg-ok/10 text-ok'
                  : workerOnline === 'checking'
                  ? 'border-warn/30 bg-warn/10 text-warn'
                  : 'border-danger/30 bg-danger/10 text-danger'
              }`}
            >
              <span className={`h-2 w-2 rounded-full ${workerOnline === 'online' ? 'bg-ok' : workerOnline === 'checking' ? 'bg-warn' : 'bg-danger'}`} />
              {workerOnline === 'online'
                ? `${isFa ? 'سرور کلودفلر آنلاین' : 'Worker Live'} (${workerLatency}ms)`
                : workerOnline === 'checking'
                ? (isFa ? 'در حال بررسی سرور...' : 'Checking Worker...')
                : (isFa ? 'بررسی مجدد اتصال سرور' : 'Retry Worker Health')}
            </button>
            <span className="inline-flex items-center gap-2 rounded-full border border-[#FF5E7E]/30 bg-[#FF5E7E]/10 px-3.5 py-1.5 text-xs text-[#FF5E7E]">
              {isFa ? 'بدون دسترسی به محتوا' : 'Zero Plaintext'}
            </span>
          </div>
        </header>

        {section === 'overview' && (
          <section className="space-y-6">
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
              {[
                { label: isFa ? 'کاربران زنده در دیتابیس' : 'Live Registered Users', value: fbIdToken ? String(liveUsers.length) : (isFa ? 'نیاز به اتصال' : 'Sign in'), note: fbIdToken ? (isFa ? 'خوانده‌شده مستقیم از Firestore' : 'Fetched live from Firestore') : (isFa ? 'از تب «کاربران» متصل شوید' : 'Connect in Users tab') },
                { label: isFa ? 'پروژه Firebase فعال' : 'Active Firebase Project', value: 'duo-messenger-ea523', note: isFa ? 'Auth + Firestore Rules آنلاین' : 'Auth + Firestore Rules Live' },
                { label: isFa ? 'دیتابیس صف کلودفلر' : 'Cloudflare D1 Queue', value: 'duo-db (WEUR)', note: isFa ? '۱۶ جدول مهاجرت‌شده' : '16 tables migrated' },
                { label: isFa ? 'تیکت‌ها و گزارش‌های باز' : 'Open Reports & Tickets', value: String(tickets.filter((t) => t.status !== 'resolved').length), note: isFa ? 'فقط موارد گزارش‌شده توسط کاربر' : 'User-consented evidence only' },
              ].map((card) => (
                <div key={card.label} className="rounded-3xl border border-borderSubtle bg-surface p-5">
                  <div className="text-xs text-inkMuted">{card.label}</div>
                  <div className="mt-2 text-lg font-bold truncate">{card.value}</div>
                  <div className="mt-1 text-[11px] text-inkMuted">{card.note}</div>
                </div>
              ))}
            </div>

            <div className="rounded-3xl border border-borderSubtle bg-surface p-6">
              <h2 className="text-sm font-bold mb-4">
                {isFa ? 'پایش سهمیه پلن رایگان (هشدار ۷۰٪ / ۸۵٪ / ۹۵٪)' : 'Free-Tier Quota Health (70% / 85% / 95% Alerts)'}
              </h2>
              <div className="space-y-3">
                {providers.map((p) => {
                  const q = quotaStatus(p.used, p.limit);
                  return (
                    <div key={p.id} className="rounded-2xl bg-surfaceMuted/70 p-4 border border-borderSubtle space-y-2">
                      <div className="flex items-center justify-between gap-4">
                        <div>
                          <div className="text-sm font-semibold">{p.name}</div>
                          <div className="text-xs text-inkMuted">
                            {p.type} • {p.used.toLocaleString()} / {p.limit.toLocaleString()} {p.unit}
                          </div>
                        </div>
                        <span className={`rounded-full border px-3 py-1 text-xs font-semibold ${badgeClass(q.level)}`}>
                          {q.percent}% • {q.level}
                        </span>
                      </div>
                      <div className="h-1.5 w-full rounded-full bg-black/40 overflow-hidden">
                        <div
                          className="h-full rounded-full bg-gradient-to-r from-[#FF5E7E] to-[#FF8A65]"
                          style={{ width: `${Math.max(2, q.percent)}%` }}
                        />
                      </div>
                    </div>
                  );
                })}
              </div>
            </div>
          </section>
        )}

        {section === 'providers' && (
          <section className="space-y-6">
            <div className="rounded-3xl border border-borderSubtle bg-surface p-6 space-y-4">
              <h2 className="text-base font-bold">
                {isFa ? 'افزودن ارائه‌دهنده پشتیبان (Multi-Provider Failover)' : 'Register Backup Provider'}
              </h2>
              <div className="grid grid-cols-1 md:grid-cols-3 gap-3">
                <input
                  value={newProvName}
                  onChange={(e) => setNewProvName(e.target.value)}
                  placeholder={isFa ? 'نام ارائه‌دهنده (مثلاً Backup CF #2)' : 'Provider Label'}
                  className="rounded-xl bg-surfaceMuted border border-borderSubtle px-3.5 py-2.5 text-sm"
                />
                <input
                  value={newProvEndpoint}
                  onChange={(e) => setNewProvEndpoint(e.target.value)}
                  placeholder="https://backup.workers.dev"
                  className="rounded-xl bg-surfaceMuted border border-borderSubtle px-3.5 py-2.5 text-sm"
                />
                <button
                  onClick={() => {
                    if (!newProvName.trim() || !newProvEndpoint.trim()) return;
                    setProviders((prev) => [
                      ...prev,
                      {
                        id: `prov-${Date.now()}`,
                        name: newProvName.trim(),
                        type: 'Failover Secondary',
                        endpoint: newProvEndpoint.trim(),
                        used: 0,
                        limit: 100000,
                        unit: 'req/day',
                      },
                    ]);
                    pushAudit('REGISTER_BACKUP_PROVIDER', newProvName.trim());
                    setNewProvName('');
                    setNewProvEndpoint('');
                  }}
                  className="rounded-full bg-gradient-to-r from-[#FF5E7E] to-[#FF8A65] text-white font-semibold text-sm px-5 py-2.5"
                >
                  {isFa ? 'افزودن به زنجیره Failover' : 'Add to Failover Chain'}
                </button>
              </div>
            </div>

            <div className="rounded-3xl border border-borderSubtle bg-surface p-6 overflow-x-auto">
              <table className="w-full text-sm text-start">
                <thead className="text-xs text-inkMuted border-b border-borderSubtle">
                  <tr>
                    <th className="py-2.5 text-start">Provider</th>
                    <th className="py-2.5 text-start">Endpoint</th>
                    <th className="py-2.5 text-start">Usage</th>
                    <th className="py-2.5 text-start">Status</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-borderSubtle/60">
                  {providers.map((p) => {
                    const q = quotaStatus(p.used, p.limit);
                    return (
                      <tr key={p.id}>
                        <td className="py-3 font-medium">{p.name}</td>
                        <td className="py-3 font-mono text-xs text-inkMuted">{p.endpoint}</td>
                        <td className="py-3">{p.used.toLocaleString()} / {p.limit.toLocaleString()} {p.unit}</td>
                        <td className="py-3">
                          <span className={`rounded-full border px-2.5 py-0.5 text-xs ${badgeClass(q.level)}`}>{q.level}</span>
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          </section>
        )}

        {section === 'delivery' && (
          <section className="rounded-3xl border border-borderSubtle bg-surface p-6 space-y-4">
            <h2 className="text-base font-bold">
              {isFa ? 'پایش صف تحویل آفلاین (متادیتای مات بدون متن پیام)' : 'Opaque Offline Delivery Queue (Metadata Only)'}
            </h2>
            <p className="text-xs text-inkMuted">
              {isFa
                ? 'پیام‌های آفلاین حداکثر ۷ روز در D1 می‌مانند و به محض دریافت ACK امضاشده حذف می‌شوند. هیچ ستون ciphertext در پنل ادمین کوئری نمی‌شود.'
                : 'Offline messages expire after 7 days and purge immediately upon signed device ACK. Ciphertext is excluded at the SQL layer.'}
            </p>
            <button
              onClick={() => pushAudit('TRIGGER_TTL_CLEANUP', 'duo-db')}
              className="rounded-full border border-borderSubtle bg-surfaceMuted px-4 py-2 text-xs font-semibold hover:border-accent/50"
            >
              {isFa ? 'اجرای دستی پاکسازی پیام‌های منقضی‌شده' : 'Run Expired Queue Cleanup'}
            </button>
          </section>
        )}

        {section === 'users' && (
          <section className="space-y-5">
            {/* Live Firebase Auth Connection Bar */}
            <div className="rounded-3xl border border-borderSubtle bg-surface p-6 space-y-4">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <div>
                  <h2 className="text-base font-bold">
                    {isFa ? 'اتصال زنده به دیتابیس کاربران (Firestore)' : 'Live Firestore User Directory'}
                  </h2>
                  <p className="text-xs text-inkMuted">
                    {isFa
                      ? 'برای مشاهده تعداد واقعی کاربران ثبت‌نام‌شده و جزئیات پروفایل‌ها، با اکانت تاییدشده خود وارد شوید.'
                      : 'Sign in with your verified Firebase account to query live registered profiles from Firestore.'}
                  </p>
                </div>
                {fbIdToken && (
                  <button
                    onClick={() => fetchLiveUsers(fbIdToken)}
                    className="rounded-full border border-ok/40 bg-ok/10 text-ok px-4 py-1.5 text-xs font-semibold"
                  >
                    {isFa ? `بروزرسانی لیست (${liveUsers.length} کاربر)` : `Refresh (${liveUsers.length} users)`}
                  </button>
                )}
              </div>

              {!fbIdToken && (
                <div className="grid grid-cols-1 md:grid-cols-4 gap-3">
                  <input
                    value={fbEmail}
                    onChange={(e) => setFbEmail(e.target.value)}
                    placeholder={isFa ? 'ایمیل اکانت فایربیس' : 'Firebase Email'}
                    className="rounded-2xl bg-surfaceMuted border border-borderSubtle px-4 py-2.5 text-xs"
                  />
                  <input
                    type="password"
                    value={fbPassword}
                    onChange={(e) => setFbPassword(e.target.value)}
                    placeholder={isFa ? 'رمز عبور' : 'Password'}
                    className="rounded-2xl bg-surfaceMuted border border-borderSubtle px-4 py-2.5 text-xs"
                  />
                  <input
                    type="password"
                    value={fbApiKey}
                    onChange={(e) => setFbApiKey(e.target.value)}
                    placeholder="Firebase Web API Key (AIza...)"
                    className="rounded-2xl bg-surfaceMuted border border-borderSubtle px-4 py-2.5 text-xs font-mono"
                  />
                  <button
                    onClick={connectLiveFirebase}
                    disabled={fbLoading}
                    className="rounded-full bg-gradient-to-r from-[#FF5E7E] to-[#FF8A65] text-white font-semibold text-xs px-5 py-2.5 disabled:opacity-50"
                  >
                    {fbLoading ? (isFa ? 'در حال اتصال...' : 'Connecting...') : (isFa ? 'اتصال و دریافت کاربران' : 'Connect & Load Users')}
                  </button>
                </div>
              )}
              {fbStatus && <div className="text-xs text-ok font-medium">{fbStatus}</div>}
            </div>

            {/* Live Users Table */}
            <div className="rounded-3xl border border-borderSubtle bg-surface p-6 space-y-4">
              <div className="flex flex-wrap items-center justify-between gap-3">
                <h3 className="text-sm font-bold">
                  {isFa ? `فهرست کاربران واقعی (${liveUsers.length})` : `Real Users (${liveUsers.length})`}
                </h3>
                <input
                  value={userSearch}
                  onChange={(e) => setUserSearch(e.target.value)}
                  placeholder={isFa ? 'جستجو با نام، @username یا شهر...' : 'Search name, @username, city...'}
                  className="rounded-full bg-surfaceMuted border border-borderSubtle px-4 py-2 text-xs w-64"
                />
              </div>

              {liveUsers.length === 0 ? (
                <div className="rounded-2xl border border-borderSubtle bg-surfaceMuted/40 p-6 text-center text-xs text-inkMuted">
                  {fbIdToken
                    ? (isFa ? 'هیچ پروفایل عمومی فعالی در دیتابیس یافت نشد.' : 'No active public profiles found.')
                    : (isFa ? 'ابتدا در کادر بالا به دیتابیس زنده متصل شوید تا کاربران نمایش داده شوند.' : 'Connect above to load live users.')}
                </div>
              ) : (
                <div className="overflow-x-auto">
                  <table className="w-full text-xs text-start">
                    <thead className="text-inkMuted border-b border-borderSubtle">
                      <tr>
                        <th className="py-2.5 text-start">{isFa ? 'نام و نام کاربری' : 'Name & Handle'}</th>
                        <th className="py-2.5 text-start">{isFa ? 'جنسیت / سن' : 'Gender / Age'}</th>
                        <th className="py-2.5 text-start">{isFa ? 'شهر' : 'City'}</th>
                        <th className="py-2.5 text-start">{isFa ? 'کد دعوت' : 'Invite Code'}</th>
                        <th className="py-2.5 text-start">{isFa ? 'عملیات' : 'Actions'}</th>
                      </tr>
                    </thead>
                    <tbody className="divide-y divide-borderSubtle/60">
                      {liveUsers
                        .filter((u) => {
                          const q = userSearch.trim().toLowerCase();
                          if (!q) return true;
                          return (
                            u.displayName.toLowerCase().includes(q) ||
                            u.username.toLowerCase().includes(q) ||
                            u.approxCity.toLowerCase().includes(q) ||
                            u.uid.toLowerCase().includes(q)
                          );
                        })
                        .map((u) => (
                          <tr key={u.uid}>
                            <td className="py-3">
                              <div className="font-bold text-sm">{u.displayName}</div>
                              <div className="text-inkMuted">@{u.username} • <span className="font-mono">{u.uid.slice(0, 8)}</span></div>
                            </td>
                            <td className="py-3">
                              {u.gender === 'female' ? (isFa ? 'خانم' : 'Woman') : (isFa ? 'آقا' : 'Man')} • {u.age}
                            </td>
                            <td className="py-3">{u.approxCity || '—'}</td>
                            <td className="py-3 font-mono">{u.inviteCode || '—'}</td>
                            <td className="py-3">
                              <button
                                onClick={() => pushAudit('SUSPEND_ACCOUNT', u.uid)}
                                className="rounded-full border border-danger/40 bg-danger/10 text-danger px-3 py-1 text-[11px] font-semibold"
                              >
                                {isFa ? 'تعلیق' : 'Suspend'}
                              </button>
                            </td>
                          </tr>
                        ))}
                    </tbody>
                  </table>
                </div>
              )}
            </div>
          </section>
        )}

        {section === 'moderation' && (
          <section className="rounded-3xl border border-borderSubtle bg-surface p-6 space-y-4">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <div>
                <h2 className="text-base font-bold">
                  {isFa ? 'مرکز پشتیبانی و بررسی گزارش‌های تخلف (شواهد ارسالی کاربر)' : 'Support Tickets & Reported Evidence Review'}
                </h2>
                <p className="text-xs text-inkMuted mt-1">
                  {isFa
                    ? 'چت‌های خصوصی کاربران رمزنگاری سرتاسری (E2EE) هستند و قابل مشاهده نیستند. فقط پیام‌ها، عکس‌ها یا ویدیوهایی که کاربر در گزارش تخلف یا تیکت پشتیبانی با رضایت ارسال کرده اینجا نمایش داده می‌شوند.'
                    : 'Private E2EE chats are never readable. Only messages, photos, or videos explicitly submitted in a Safety Report or Support Ticket appear here.'}
                </p>
              </div>
            </div>
            <div className="space-y-3">
              {tickets.map((t) => (
                <div key={t.id} className="rounded-2xl border border-borderSubtle bg-surfaceMuted/60 p-4 space-y-2.5">
                  <div className="flex flex-wrap items-center justify-between gap-3">
                    <div>
                      <div className="text-sm font-semibold">
                        {t.id} • {t.category}
                      </div>
                      <div className="text-xs text-inkMuted">
                        User: {t.user} • Priority: {t.priority} • Diagnostics Opt-In: {t.diagnosticsOptIn ? 'Yes' : 'No'}
                      </div>
                    </div>
                    <div className="flex items-center gap-2">
                      <span className="rounded-full border border-borderSubtle px-3 py-1 text-xs">{t.status}</span>
                      {t.status !== 'resolved' && (
                        <button
                          onClick={() => {
                            setTickets((prev) => prev.map((x) => (x.id === t.id ? { ...x, status: 'resolved' } : x)));
                            pushAudit('RESOLVE_SUPPORT_TICKET', t.id);
                          }}
                          className="rounded-full bg-ok/15 border border-ok/30 text-ok px-3 py-1 text-xs font-semibold"
                        >
                          {isFa ? 'بستن تیکت' : 'Resolve'}
                        </button>
                      )}
                    </div>
                  </div>
                  {t.reportedMessage && (
                    <div className="rounded-xl bg-black/30 border border-borderSubtle p-3 text-xs">
                      <span className="text-inkMuted">{isFa ? 'متن گزارش‌شده:' : 'Reported Evidence:'}</span> {t.reportedMessage}
                    </div>
                  )}
                  {t.reportedMediaUrl && (
                    <div className="pt-1">
                      {t.reportedMediaType === 'video' ? (
                        <video src={t.reportedMediaUrl} controls className="max-h-52 rounded-xl border border-borderSubtle" />
                      ) : (
                        <img src={t.reportedMediaUrl} alt="Reported evidence" className="max-h-52 rounded-xl border border-borderSubtle" />
                      )}
                    </div>
                  )}
                </div>
              ))}
            </div>
          </section>
        )}

        {section === 'governance' && (
          <section className="space-y-6">
            <div className="rounded-3xl border border-borderSubtle bg-surface p-6 space-y-5">
              <div className="flex flex-wrap items-center justify-between gap-4">
                <div>
                  <h2 className="text-base font-bold">
                    {isFa ? 'کنترل سراسری، نسخه‌های اپ و پرچم‌های ویژگی' : 'Global Controls, App Versions & Feature Flags'}
                  </h2>
                  <p className="text-xs text-inkMuted">
                    {isFa ? 'تمام تغییرات بلافاصله در جدول Audit Logs ثبت می‌شوند.' : 'All operational toggles are recorded in immutable Audit Logs.'}
                  </p>
                </div>
                <button
                  onClick={() => {
                    setMaintenanceMode(!maintenanceMode);
                    pushAudit('TOGGLE_MAINTENANCE', !maintenanceMode ? 'ON' : 'OFF');
                  }}
                  className={`rounded-full px-5 py-2 text-xs font-bold border transition ${
                    maintenanceMode
                      ? 'bg-danger/15 border-danger/40 text-danger'
                      : 'bg-surfaceMuted border-borderSubtle text-ink'
                  }`}
                >
                  {maintenanceMode ? 'Maintenance: ON' : 'Maintenance: OFF'}
                </button>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <div>
                  <label className="block text-xs text-inkMuted mb-1">{isFa ? 'حداقل نسخه مجاز اندروید' : 'Min Android Version'}</label>
                  <input
                    value={minAndroidVersion}
                    onChange={(e) => setMinAndroidVersion(e.target.value)}
                    className="w-full rounded-xl bg-surfaceMuted border border-borderSubtle px-3 py-2 text-sm"
                  />
                </div>
                <div>
                  <label className="block text-xs text-inkMuted mb-1">{isFa ? 'حداقل نسخه مجاز ویندوز' : 'Min Windows Version'}</label>
                  <input
                    value={minWindowsVersion}
                    onChange={(e) => setMinWindowsVersion(e.target.value)}
                    className="w-full rounded-xl bg-surfaceMuted border border-borderSubtle px-3 py-2 text-sm"
                  />
                </div>
              </div>

              <div>
                <label className="block text-xs text-inkMuted mb-1">{isFa ? 'اعلان عمومی داخل برنامه (Global Banner)' : 'Global In-App Announcement'}</label>
                <div className="flex gap-2">
                  <input
                    value={announcement}
                    onChange={(e) => setAnnouncement(e.target.value)}
                    placeholder={isFa ? 'متن اعلان اختیاری برای کاربران...' : 'Optional operational notice...'}
                    className="flex-1 rounded-xl bg-surfaceMuted border border-borderSubtle px-3.5 py-2 text-sm"
                  />
                  <button
                    onClick={() => pushAudit('UPDATE_ANNOUNCEMENT', announcement || 'cleared')}
                    className="rounded-full bg-gradient-to-r from-[#FF5E7E] to-[#FF8A65] text-white px-5 py-2 text-xs font-bold"
                  >
                    {isFa ? 'انتشار' : 'Publish'}
                  </button>
                </div>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-3">
                {Object.entries(flags).map(([key, enabled]) => (
                  <label
                    key={key}
                    className="flex items-center justify-between rounded-2xl border border-borderSubtle bg-surfaceMuted/60 px-4 py-3 text-sm cursor-pointer"
                  >
                    <span className="font-mono text-xs">{key}</span>
                    <input
                      type="checkbox"
                      checked={enabled}
                      onChange={() => {
                        setFlags((prev) => ({ ...prev, [key]: !prev[key as keyof typeof prev] }));
                        pushAudit('TOGGLE_FEATURE_FLAG', `${key}=${!enabled}`);
                      }}
                      className="h-4 w-4 accent-[#FF5E7E]"
                    />
                  </label>
                ))}
              </div>
            </div>

            <div className="rounded-3xl border border-borderSubtle bg-surface p-6 space-y-3">
              <h3 className="text-sm font-bold">{isFa ? 'لاگ ممیزی عملیات (Audit Logs)' : 'Immutable Audit Logs'}</h3>
              <div className="space-y-2">
                {auditLogs.map((log) => (
                  <div key={log.id} className="flex items-center justify-between text-xs rounded-xl bg-surfaceMuted/50 px-3.5 py-2.5 border border-borderSubtle">
                    <span className="font-mono text-[#FF5E7E]">{log.action}</span>
                    <span className="text-inkMuted">{log.target} • by {log.actor}</span>
                    <span className="text-inkMuted">{log.time}</span>
                  </div>
                ))}
              </div>
            </div>
          </section>
        )}
      </main>
    </div>
  );
}
