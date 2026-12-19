<p align="center">
  <img src="assets/branding/duo_icon.png" alt="DUO Logo" width="112" height="112" />
</p>

<h1 align="center">DUO</h1>
<p align="center">
  <strong>Private 1-to-1 Couple Messenger, P2P Communication &amp; Couple Ecosystem</strong><br/>
  <sub>پیام‌رسان خصوصی ۱-به-۱، ارتباط مستقیم P2P، رمزنگاری سرتاسری و فضای اختصاصی دونفره</sub>
</p>

<p align="center">
  <a href="https://github.com/Aboli0084/duo-messenger/actions/workflows/build-duo.yml">
    <img src="https://github.com/Aboli0084/duo-messenger/actions/workflows/build-duo.yml/badge.svg" alt="CI Build" />
  </a>
  <img src="https://img.shields.io/badge/Flutter-Android%20%7C%20Windows%20%7C%20iOS%20%7C%20macOS%20%7C%20Linux-09090B?logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/E2EE-X25519%20%2B%20XChaCha20--Poly1305-FF5E7E" alt="E2EE" />
  <img src="https://img.shields.io/badge/Backend-Cloudflare%20Workers%20%2B%20D1%20%2B%20Firebase-F38020?logo=cloudflare&logoColor=white" alt="Backend" />
  <img src="https://img.shields.io/badge/Admin-Next.js%2015%20%2B%20Cloudflare%20Pages-09090B?logo=nextdotjs&logoColor=white" alt="Admin" />
</p>

<p align="center">
  <a href="#-english-overview">English</a> •
  <a href="#-معرفی-پروژه-فارسی">فارسی</a> •
  <a href="#-architecture">Architecture</a> •
  <a href="#-repository-structure">Structure</a> •
  <a href="#-documentation">Docs</a>
</p>

---

## 🌐 English Overview

**DUO** is a security-first, free-tier-first private messaging and relationship platform built around a single backend-enforced invariant:

> **One account = One active partner = One private communication space.**

Unlike public social networks or group messengers, DUO separates identity/signaling from encrypted offline delivery and stores message histories strictly on the user's own devices — with **zero plaintext access** for servers or administrators.

### Key Capabilities
| Module | Highlights |
|---|---|
| **Private Messenger** | P2P-first WebRTC DataChannel, E2EE (`X25519` + `Ed25519` + `HKDF-SHA256` + `XChaCha20-Poly1305`), Reply, Edit, Emoji Reactions, Pin, Silent Send, Disappearing Messages, Local FTS5 Search, Voice Recording (`.m4a` with `1x/1.5x/2x`), Circular Round Video (`<=60s`), Real File Transfer (`<=100 MB`), Live Location (`15m/1h/8h`) |
| **Voice & Video Calls** | 1-to-1 WebRTC (`flutter_webrtc`) with live camera/mic permissions, adaptive quality (`720p -> 360p -> Audio-Only Priority`), and 30s reconnect window |
| **Couple Space** | 8 modular interactive spaces: Shared Memories, Relationship Timeline, Moments & Countdowns, Shared Lists, Private Letters, Daily Questions (no scoring), Optional Mood Check-In, Date Planner |
| **Discover (Optional, 18+)** | Strictly single users only (blocked automatically when paired); Swipeable Browse deck, Search & Filters, Mutual Match / Direct Request with bilateral consent, Report & Block |
| **Desktop & Localization** | True 3-pane Desktop layout (Windows/macOS/Linux) with independent device keys + full Persian (RTL) & English (LTR) with Jalali & Gregorian calendars |
| **Zero-Knowledge Admin** | Next.js 15 Operations Console on Cloudflare Pages with 6-role RBAC, live Worker health latency, 70%/85%/95% free-tier quota alerts, feature flags, and immutable audit logs (never reads user messages) |

### Live Free-Tier Infrastructure
- **Secondary API (Cloudflare Workers + D1):** `https://duo-secondary-api.abolfazleking00.workers.dev/v1/health`
- **Admin Operations Console (Cloudflare Pages):** `https://duo-admin.pages.dev`
- **Primary Auth & Security Rules (Firebase Spark):** `duo-messenger-ea523` (17-collection default-deny `firestore.rules`)

---

<div dir="rtl">

## 🇮🇷 معرفی پروژه (فارسی)

**DUO (دوئو)** یک پیام‌رسان خصوصی، امن و ماژولار برای دو نفر است که بر پایه یک اصل سخت‌گیرانه سمت سرور ساخته شده است:

> **یک حساب کاربری = یک پارتنر فعال = یک فضای ارتباطی خصوصی و رمزنگاری‌شده**

برخلاف پیام‌رسان‌های عمومی، تاریخچه گفتگوها در DUO فقط روی دستگاه خود کاربر ذخیره می‌شود، هیچ متنی به‌صورت خوانا (Plaintext) به سرور ارسال نمی‌گردد و حتی ادمین‌ها نیز هیچ دسترسی به محتوای پیام‌ها یا کلیدهای خصوصی ندارند.

### قابلیت‌های پیاده‌سازی‌شده
- **پیام‌رسان خصوصی و رمزنگاری سرتاسری (E2EE):** ارسال مستقیم P2P با WebRTC و صف آفلاین رمزنگاری‌شده با انقضای ۷ روزه؛ شامل پاسخ (Reply)، ویرایش، واکنش ایموجی، سنجاق پیام، ارسال بی‌صدا، پیام‌های ناپدیدشونده، جستجوی محلی FTS5، ضبط و پخش واقعی پیام صوتی (با سرعت `1x / 1.5x / 2x`)، ویدیوی دایره‌ای (تا ۶۰ ثانیه)، ارسال فایل واقعی تا ۱۰۰ مگابایت و اشتراک موقعیت زنده (`۱۵ دقیقه / ۱ ساعت / ۸ ساعت`).
- **تماس صوتی و تصویری امن (WebRTC):** دسترسی واقعی به دوربین و میکروفون، کیفیت تطبیقی (`720p -> 360p -> اولویت صدا`) و کنترل کامل قطع صدا و تغییر دوربین.
- **فضای دونفره (Couple Space):** ۸ ماژول مستقل و ماندگار شامل آلبوم خاطرات، خط زمانی رابطه، شمارش معکوس لحظه‌ها، لیست‌های مشترک (خرید، کارها، سفر، فیلم، کتاب، اهداف)، نامه‌های خصوصی، سوال روزانه (بدون امتیازدهی)، ثبت حال‌وهوای اختیاری و برنامه‌ریز قرار.
- **آشنایی هوشمند (Discover — اختیاری و ۱۸+):** صرفاً برای کاربران بدون پارتنر فعال؛ شامل مرور کارتی (Swipeable)، جستجو و فیلتر سنی، تطابق دوطرفه با رضایت هر دو طرف و ابزارهای ایمنی (گزارش و مسدودسازی).
- **بومی‌سازی کامل فارسی و دسکتاپ ۳-پنلی:** پشتیبانی کامل از فارسی (RTL) و انگلیسی (LTR)، تقویم شمسی (جلالی) و میلادی، فونت باندل‌شده `Vazirmatn` و نسخه دسکتاپ ویندوز با چیدمان ۳-پنلی مستقل.
- **پنل مدیریت وب بدون دسترسی به محتوا (Zero-Knowledge Admin):** مستقر روی Cloudflare Pages برای پایش سلامت سرور، هشدار سهمیه‌های ۷۰٪/۸۵٪/۹۵٪، مدیریت تیکت‌های پشتیبانی، پرچم‌های ویژگی، حالت تعمیرات و ثبت لاگ ممیزی.

</div>

---

## 🏗 Architecture

```mermaid
flowchart LR
    Client["Flutter Clients\nAndroid • iOS • Windows • macOS • Linux"]
    Local["Local Encrypted Storage\nSQLite + FTS5 + E2EE Keys"]
    P2P["Direct WebRTC P2P\nDataChannel + Audio/Video Calls"]
    FB["Primary Backend (Firebase)\nAuth • Firestore • 17-Collection Rules"]
    CF["Secondary Backend (Cloudflare)\nWorkers API • D1 Queue • R2 Blobs"]
    Admin["Next.js Admin Console\nCloudflare Pages • RBAC • Zero Plaintext"]

    Client <--> Local
    Client <--> P2P
    Client <--> FB
    Client <--> CF
    Admin --> CF
```

---

## 📁 Repository Structure

```text
duo-messenger/
├── apps/
│   ├── mobile/                 # Flutter Android & iOS client
│   ├── desktop/                # Flutter 3-pane Windows, macOS & Linux client
│   └── admin/                  # Next.js 15 TypeScript Admin Console (Cloudflare Pages)
├── packages/
│   ├── duo_app_ui/             # Shared flagship UI, persistent store, Firebase Auth & hardware services
│   ├── design_system/          # OLED Dark & Light themes, Vazirmatn fonts, Glass UI & brand logo
│   ├── crypto_core/            # X25519, Ed25519, HKDF-SHA256, XChaCha20-Poly1305 & Argon2id backups
│   ├── local_storage/          # Encrypted SQLite schema + FTS5 local search index
│   ├── messaging_core/         # P2P-first orchestrator, idempotency, delivery ACK & backoff
│   ├── provider_interfaces/    # Multi-provider failover router & quota health abstractions
│   ├── transport/              # WebRTC DataChannel, STUN/TURN & adaptive call quality controller
│   ├── localization/           # FA/EN translations, RTL/LTR & Jalali/Gregorian calendar engine
│   └── shared_models/          # Core domain models & strict message/relationship state machines
├── backend/
│   ├── firebase/               # firestore.rules (17 collections), firestore.indexes.json, firebase.json
│   └── cloudflare/             # Workers REST API (/v1), D1 SQL migrations & Vitest suite
├── assets/branding/            # Official DUO Android mipmaps, Windows .ico & high-res icons
├── docs/                       # Full engineering & legal specification suite
├── scripts/                    # Verification, icon generation & Android release patcher scripts
└── .github/workflows/          # Automated CI: Backend tests, Admin build, Android APK & Windows EXE
```

---

## 🚀 Quick Start & Verification

```bash
# 1. Cloudflare Workers Backend — Typecheck & SQLite Integration Tests
cd backend/cloudflare
npm install && npm run typecheck && npm test

# 2. Next.js Admin Console — Typecheck & Static Production Build
cd apps/admin
npm install && npm run typecheck && npm run build

# 3. Flutter Clients (Android / Windows — requires Flutter 3.24+)
cd apps/mobile   # or apps/desktop
flutter pub get && flutter run
```

Pre-built **Android (`app-release.apk`)** and **Windows (`duo_desktop.exe`)** binaries are automatically compiled on every push in [GitHub Actions](https://github.com/Aboli0084/duo-messenger/actions).

---

## 📚 Documentation

- [PRD.md](docs/PRD.md) — Product Requirements & Relationship Rules
- [TDD.md](docs/TDD.md) — Technical Design & Multi-Provider Architecture
- [SECURITY.md](docs/SECURITY.md) — E2EE Threat Model, Key Lifecycle & Admin Boundary
- [DATABASE_SCHEMA.md](docs/DATABASE_SCHEMA.md) — Firestore, Cloudflare D1, R2 & Local SQLite Schemas
- [API_SPEC.md](docs/API_SPEC.md) — Versioned `/v1` Cloudflare Workers REST API
- [UI_UX_SPEC.md](docs/UI_UX_SPEC.md) — Visual Identity, Localization & Navigation
- [DEPLOYMENT.md](docs/DEPLOYMENT.md) — Free-Tier Deployment & Operator Guide
- [TEST_PLAN.md](docs/TEST_PLAN.md) — Automated Tests & 10 E2E Acceptance Scenarios
- [PRIVACY.md](docs/PRIVACY.md) — Data Retention, Unpair Policy & Discover Safety
- [DECISIONS.md](docs/DECISIONS.md) — Architecture Decision Records (ADRs) & Known Limitations
