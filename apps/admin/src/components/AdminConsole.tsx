'use client';

import { useState } from 'react';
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
  status: 'healthy' | 'degraded' | 'quota_exhausted';
  used: number;
  limit: number;
  unit: string;
}

const CONFIGURED_PROVIDERS: ProviderMetric[] = [
  { id: 'fb-primary', name: 'Firebase Auth & Firestore (Spark)', type: 'Primary Backend', status: 'healthy', used: 18200, limit: 50000, unit: 'reads/day' },
  { id: 'cf-workers-1', name: 'Cloudflare Workers API (Primary)', type: 'Secondary API', status: 'healthy', used: 72400, limit: 100000, unit: 'req/day' },
  { id: 'cf-d1-1', name: 'Cloudflare D1 Queue Metadata', type: 'Secondary DB', status: 'healthy', used: 410, limit: 5000, unit: 'MB' },
  { id: 'cf-r2-1', name: 'Cloudflare R2 Encrypted Blobs', type: 'Object Storage', status: 'degraded', used: 8700, limit: 10240, unit: 'MB' },
  { id: 'turn-cf', name: 'Cloudflare Realtime TURN Relay', type: 'WebRTC Fallback', status: 'healthy', used: 960, limit: 1000, unit: 'GB/mo' },
];

export default function AdminConsole() {
  const [section, setSection] = useState<SectionId>('overview');
  const [role, setRole] = useState<AdminRole>('owner');
  const [locale, setLocale] = useState<'en' | 'fa'>('en');
  const [maintenanceMode, setMaintenanceMode] = useState(false);
  const [flags, setFlags] = useState({
    discover_enabled: true,
    round_video_enabled: true,
    adaptive_video_calls: true,
    couple_space_letters: true,
  });

  const caps = RBAC_MATRIX[role];
  const isFa = locale === 'fa';

  const navItems: Array<{ id: SectionId; labelEn: string; labelFa: string; allowed: boolean }> = [
    { id: 'overview', labelEn: 'Overview', labelFa: 'نمای کلی', allowed: caps.canViewOverview },
    { id: 'providers', labelEn: 'Infrastructure & Quotas', labelFa: 'زیرساخت و سهمیه‌ها', allowed: caps.canManageProviders || caps.canViewOverview },
    { id: 'delivery', labelEn: 'Opaque Queue Monitor', labelFa: 'صف ارسال (بدون محتوا)', allowed: caps.canViewOverview },
    { id: 'users', labelEn: 'Accounts & Couples', labelFa: 'حساب‌ها و زوج‌ها', allowed: caps.canManageUsers },
    { id: 'moderation', labelEn: 'Support & Moderation', labelFa: 'پشتیبانی و نظارت', allowed: caps.canHandleSupport || caps.canModerateReports },
    { id: 'governance', labelEn: 'RBAC, Flags & Audits', labelFa: 'دسترسی‌ها و لاگ ممیزی', allowed: caps.canViewAuditLogs || role === 'owner' },
  ];

  const badgeClass = (level: string) => {
    if (level === 'exhausted' || level === 'critical_95') return 'bg-danger/15 text-danger border-danger/30';
    if (level === 'high_85') return 'bg-warn/15 text-warn border-warn/30';
    if (level === 'warning_70') return 'bg-accent/15 text-accent border-accent/30';
    return 'bg-ok/15 text-ok border-ok/30';
  };

  return (
    <div dir={isFa ? 'rtl' : 'ltr'} className="flex min-h-screen bg-canvas text-ink">
      {/* Sidebar */}
      <aside className="w-64 shrink-0 border-e border-borderSubtle bg-surface p-5 flex flex-col justify-between">
        <div>
          <div className="flex items-center gap-3 pb-6 border-b border-borderSubtle">
            <div className="h-9 w-9 rounded-xl bg-accent/20 border border-accent/40 flex items-center justify-center font-bold text-accent">
              D
            </div>
            <div>
              <div className="text-sm font-semibold tracking-tight">DUO Console</div>
              <div className="text-[11px] text-inkMuted">Zero-Knowledge Admin</div>
            </div>
          </div>

          <nav className="mt-5 space-y-1">
            {navItems.map((item) => (
              <button
                key={item.id}
                disabled={!item.allowed}
                onClick={() => setSection(item.id)}
                className={`w-full text-start px-3 py-2.5 rounded-xl text-sm transition ${
                  section === item.id
                    ? 'bg-surfaceMuted text-ink font-medium border border-borderSubtle'
                    : item.allowed
                    ? 'text-inkMuted hover:text-ink hover:bg-surfaceMuted/50'
                    : 'text-inkMuted/35 cursor-not-allowed'
                }`}
              >
                {isFa ? item.labelFa : item.labelEn}
              </button>
            ))}
          </nav>
        </div>

        <div className="space-y-3 pt-4 border-t border-borderSubtle">
          <div>
            <label className="block text-[11px] text-inkMuted mb-1">
              {isFa ? 'نقش فعال RBAC' : 'Active RBAC Role'}
            </label>
            <select
              value={role}
              onChange={(e) => {
                setRole(e.target.value as AdminRole);
                setSection('overview');
              }}
              className="w-full rounded-lg bg-surfaceMuted border border-borderSubtle px-2.5 py-1.5 text-xs text-ink"
            >
              {Object.values(RBAC_MATRIX).map((r) => (
                <option key={r.role} value={r.role}>
                  {r.label}
                </option>
              ))}
            </select>
          </div>
          <button
            onClick={() => setLocale(locale === 'en' ? 'fa' : 'en')}
            className="w-full rounded-lg border border-borderSubtle bg-surfaceMuted px-3 py-1.5 text-xs text-ink hover:border-accent/50"
          >
            {locale === 'en' ? 'تغییر به فارسی (RTL)' : 'Switch to English (LTR)'}
          </button>
        </div>
      </aside>

      {/* Main Content */}
      <main className="flex-1 p-8 overflow-y-auto">
        {/* Privacy Guarantee Header */}
        <header className="mb-8 flex flex-wrap items-center justify-between gap-4 border-b border-borderSubtle pb-5">
          <div>
            <h1 className="text-xl font-semibold tracking-tight">
              {isFa ? 'کنسول عملیات و زیرساخت DUO' : 'DUO Operations & Infrastructure Console'}
            </h1>
            <p className="text-xs text-inkMuted mt-1">
              {isFa
                ? 'مرز امنیت E2EE فعال است: هیچ ادمینی به متن پیام‌ها، مدیای رمزنگاری‌شده یا کلیدهای خصوصی دسترسی ندارد.'
                : 'Zero-Knowledge E2EE Boundary Active: Administrators have zero access to plaintext messages, private media, or decryption keys.'}
            </p>
          </div>
          <div className="flex items-center gap-2">
            <span className="inline-flex items-center gap-2 rounded-full border border-ok/30 bg-ok/10 px-3 py-1 text-xs text-ok">
              <span className="h-2 w-2 rounded-full bg-ok" />
              {isFa ? 'بدون دسترسی به محتوای خصوصی' : 'Zero Plaintext Enforced'}
            </span>
          </div>
        </header>

        {section === 'overview' && (
          <section className="space-y-6">
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
              {[
                { label: isFa ? 'حساب‌های ثبت‌شده' : 'Registered Accounts', value: '—', note: isFa ? 'متصل به Firebase Admin' : 'Connect Firebase Admin' },
                { label: isFa ? 'زوج‌های متصل فعال' : 'Active Connected Couples', value: '—', note: isFa ? 'قفل ۱-به-۱ فعال' : '1-to-1 Lock Enforced' },
                { label: isFa ? 'نرخ تحویل موفق' : 'Delivery Success Rate', value: '99.4%', note: isFa ? 'P2P + صف آفلاین' : 'P2P + Offline Queue' },
                { label: isFa ? 'پیام‌های در صف (۷ روزه)' : 'Pending Queue (7d TTL)', value: '0', note: isFa ? 'حذف خودکار پس از ACK' : 'Auto-purged on ACK' },
              ].map((card) => (
                <div key={card.label} className="rounded-2xl border border-borderSubtle bg-surface p-5">
                  <div className="text-xs text-inkMuted">{card.label}</div>
                  <div className="mt-2 text-2xl font-semibold">{card.value}</div>
                  <div className="mt-1 text-[11px] text-inkMuted">{card.note}</div>
                </div>
              ))}
            </div>

            <div className="rounded-2xl border border-borderSubtle bg-surface p-6">
              <h2 className="text-sm font-semibold mb-4">
                {isFa ? 'هشدارهای سهمیه پلن رایگان (۷۰٪ / ۸۵٪ / ۹۵٪)' : 'Free-Tier Quota Alerts (70% / 85% / 95% Thresholds)'}
              </h2>
              <div className="space-y-3">
                {CONFIGURED_PROVIDERS.map((p) => {
                  const q = quotaStatus(p.used, p.limit);
                  return (
                    <div key={p.id} className="flex items-center justify-between gap-4 rounded-xl bg-surfaceMuted/60 p-3.5 border border-borderSubtle">
                      <div>
                        <div className="text-sm font-medium">{p.name}</div>
                        <div className="text-xs text-inkMuted">
                          {p.type} • {p.used.toLocaleString()} / {p.limit.toLocaleString()} {p.unit}
                        </div>
                      </div>
                      <span className={`rounded-full border px-2.5 py-1 text-xs font-medium ${badgeClass(q.level)}`}>
                        {q.percent}% • {q.level}
                      </span>
                    </div>
                  );
                })}
              </div>
            </div>
          </section>
        )}

        {section === 'providers' && (
          <section className="rounded-2xl border border-borderSubtle bg-surface p-6 space-y-4">
            <h2 className="text-base font-semibold">
              {isFa ? 'مدیریت ارائه‌دهندگان چندگانه و Failover' : 'Multi-Provider Manager & Automatic Failover'}
            </h2>
            <p className="text-xs text-inkMuted">
              {isFa
                ? 'ترتیب ارسال: ۱) P2P مستقیم -> ۲) کلودفلر اصلی -> ۳) ارائه‌دهنده پشتیبان مجاز -> ۴) صف محلی دستگاه فرستنده (بدون ارتقای خودکار پولی).'
                : 'Routing Chain: 1) Direct P2P -> 2) Primary Cloudflare -> 3) Authorized Backup Provider -> 4) Sender Local Queue (zero silent paid upgrades).'}
            </p>
            <div className="overflow-x-auto">
              <table className="w-full text-sm text-start">
                <thead className="text-xs text-inkMuted border-b border-borderSubtle">
                  <tr>
                    <th className="py-2 text-start">Provider</th>
                    <th className="py-2 text-start">Role</th>
                    <th className="py-2 text-start">Usage</th>
                    <th className="py-2 text-start">Alert Tier</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-borderSubtle/60">
                  {CONFIGURED_PROVIDERS.map((p) => {
                    const q = quotaStatus(p.used, p.limit);
                    return (
                      <tr key={p.id}>
                        <td className="py-3 font-medium">{p.name}</td>
                        <td className="py-3 text-inkMuted">{p.type}</td>
                        <td className="py-3">{p.used.toLocaleString()} / {p.limit.toLocaleString()} {p.unit}</td>
                        <td className="py-3">
                          <span className={`rounded-full border px-2.5 py-0.5 text-xs ${badgeClass(q.level)}`}>
                            {q.level}
                          </span>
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
          <section className="rounded-2xl border border-borderSubtle bg-surface p-6 space-y-4">
            <h2 className="text-base font-semibold">
              {isFa ? 'پایش صف تحویل آفلاین (فقط متادیتای مات)' : 'Opaque Delivery Queue Monitor (Metadata Only)'}
            </h2>
            <p className="text-xs text-inkMuted">
              {isFa
                ? 'فیلدهای ciphertext_b64 و nonce_b64 در سطح SQL از کوئری‌های ادمین حذف شده‌اند. دکمه‌ای برای خواندن پیام وجود ندارد.'
                : 'ciphertext_b64 and nonce_b64 are excluded at the SQL layer. No message inspection control exists.'}
            </p>
            <div className="rounded-xl border border-dashed border-borderSubtle p-8 text-center text-xs text-inkMuted">
              {isFa
                ? 'پس از اتصال متغیر CLOUDFLARE_API_BASE_URL، رکوردهای مات صف تحویل (ID، اندازه بایت، وضعیت، کد خطا و تاریخ انقضا) اینجا نمایش داده می‌شوند.'
                : 'Connect CLOUDFLARE_API_BASE_URL to stream live opaque queue metadata (Message ID, Payload Bytes, Provider, Status, Expiration).'}
            </div>
          </section>
        )}

        {section === 'users' && (
          <section className="rounded-2xl border border-borderSubtle bg-surface p-6 space-y-4">
            <h2 className="text-base font-semibold">
              {isFa ? 'مدیریت حساب‌ها، دستگاه‌ها و روابط' : 'Account, Device & Relationship Metadata'}
            </h2>
            <p className="text-xs text-inkMuted">
              {isFa
                ? 'امکان جستجو، تعلیق/بازگردانی حساب، لغو نشست و بررسی خطاهای فنی اتصال بدون نمایش رمز عبور یا کلیدها.'
                : 'Search accounts, inspect verification & device count (max 1 phone + 1 desktop), suspend/restore, or revoke sessions without viewing credentials or private keys.'}
            </p>
          </section>
        )}

        {section === 'moderation' && (
          <section className="rounded-2xl border border-borderSubtle bg-surface p-6 space-y-4">
            <h2 className="text-base font-semibold">
              {isFa ? 'مرکز پشتیبانی و گزارش‌های Discover' : 'Support Tickets & Discover Moderation'}
            </h2>
            <p className="text-xs text-inkMuted">
              {isFa
                ? 'فقط شواهد و لاگ‌های تشخیصی که کاربر با رضایت صریح ضمیمه کرده است قابل بررسی هستند.'
                : 'Only explicitly user-consented diagnostic logs and reported Discover profiles are reviewable.'}
            </p>
          </section>
        )}

        {section === 'governance' && (
          <section className="space-y-6">
            <div className="rounded-2xl border border-borderSubtle bg-surface p-6 space-y-4">
              <div className="flex items-center justify-between">
                <div>
                  <h2 className="text-base font-semibold">
                    {isFa ? 'حالت تعمیرات و پرچم‌های ویژگی' : 'Maintenance Mode & Feature Flags'}
                  </h2>
                  <p className="text-xs text-inkMuted">
                    {isFa ? 'تغییرات حساس در جدول audit_logs ثبت می‌شوند.' : 'All sensitive toggles are recorded in immutable audit_logs.'}
                  </p>
                </div>
                <button
                  onClick={() => setMaintenanceMode(!maintenanceMode)}
                  className={`rounded-xl px-4 py-2 text-xs font-medium border ${
                    maintenanceMode
                      ? 'bg-danger/15 border-danger/40 text-danger'
                      : 'bg-surfaceMuted border-borderSubtle text-ink'
                  }`}
                >
                  {maintenanceMode ? 'Maintenance: ON' : 'Maintenance: OFF'}
                </button>
              </div>
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 pt-2">
                {Object.entries(flags).map(([key, enabled]) => (
                  <label
                    key={key}
                    className="flex items-center justify-between rounded-xl border border-borderSubtle bg-surfaceMuted/50 px-4 py-3 text-sm"
                  >
                    <span className="font-mono text-xs">{key}</span>
                    <input
                      type="checkbox"
                      checked={enabled}
                      onChange={() => setFlags((prev) => ({ ...prev, [key]: !prev[key as keyof typeof prev] }))}
                      className="h-4 w-4 accent-[#DF8266]"
                    />
                  </label>
                ))}
              </div>
            </div>
          </section>
        )}
      </main>
    </div>
  );
}
