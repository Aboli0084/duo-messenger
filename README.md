# DUO — Private Couple Messenger, P2P Communication & Couple Ecosystem

**DUO** is a private, security-first, free-first 1-to-1 messenger and couple platform built around the invariant:
> **One account = One active partner = One private communication space.**

## Architecture Overview
- **Mobile & Desktop Clients (`apps/mobile`, `apps/desktop`)**: Flutter (Android, iOS, Windows, macOS, Linux) sharing modular Dart packages under `packages/`.
- **Admin Dashboard (`apps/admin`)**: Next.js 15 + TypeScript + Tailwind CSS with strict RBAC (zero access to plaintext user messages).
- **Primary Backend (`backend/firebase`)**: Firebase Authentication, Cloud Firestore (identities, relationships, Discover, WebRTC signaling with TTL), and FCM/APNs push notifications.
- **Secondary Messaging & Storage (`backend/cloudflare`)**: Cloudflare Workers (versioned REST API, multi-provider router, atomic relationship guard, signed R2 uploads), Cloudflare D1 (minimal opaque delivery queue & backup metadata), and Cloudflare R2 (encrypted offline media & backup snapshots).
- **Local Data & E2EE (`packages/crypto_core`, `packages/local_storage`)**: X25519 + HKDF-SHA256 + XChaCha20-Poly1305 Double-Ratchet session engine, Argon2id backup KDF, SQLite/SQLCipher local storage with FTS5 search.
- **P2P Transport (`packages/transport`)**: WebRTC DataChannel (P2P-first for messages & files) + Audio/Video calls with STUN/TURN fallback and adaptive bitrate.

## Repository Layout
```
DUO/
├── apps/
│   ├── mobile/          # Flutter Android/iOS client
│   ├── desktop/         # Flutter Windows/macOS/Linux multi-pane client
│   └── admin/           # Next.js TypeScript Admin Dashboard
├── packages/
│   ├── shared_models/       # Domain models, state machines, serialization
│   ├── crypto_core/         # E2EE (X25519/Ed25519/Double Ratchet/Argon2id)
│   ├── local_storage/       # SQLite/SQLCipher + FTS5 local search & drafts
│   ├── transport/           # WebRTC DataChannel, Signaling, Calls, STUN/TURN
│   ├── provider_interfaces/ # Multi-provider abstractions & failover router
│   ├── messaging_core/      # Offline queue, idempotency, receipts, sync
│   ├── localization/        # FA/EN i18n, RTL/LTR, Jalali/Gregorian calendar
│   └── design_system/       # Premium calm theme (Light/Dark), typography, UI kit
├── backend/
│   ├── firebase/        # firestore.rules, firestore.indexes.json, firebase.json
│   └── cloudflare/      # Workers API, D1 SQL migrations, R2 presigned uploads
├── docs/                # PRD, TDD, UI_UX_SPEC, SECURITY, DATABASE_SCHEMA, API_SPEC, DEPLOYMENT, TEST_PLAN, PRIVACY, DECISIONS
├── scripts/             # Build, test, and migration helper scripts
└── .env.example
```

## Quick Start
1. Copy `.env.example` to `.env` and fill in your Firebase & Cloudflare credentials (never commit `.env`).
2. **Backend (Cloudflare Workers + D1)**:
   ```bash
   cd backend/cloudflare
   npm install
   npm test
   npx wrangler d1 migrations apply duo-db --local
   npx wrangler dev
   ```
3. **Admin Dashboard (Next.js)**:
   ```bash
   cd apps/admin
   npm install
   npm run build
   npm run dev
   ```
4. **Flutter Clients (requires Flutter SDK 3.24+)**:
   ```bash
   cd apps/mobile   # or apps/desktop
   flutter pub get
   flutter test
   flutter run
   ```
