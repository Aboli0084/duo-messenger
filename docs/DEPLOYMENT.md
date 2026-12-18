# DUO — Deployment & Operator Guide

## 1. Prerequisites (Free-First Infrastructure)
1. **Firebase Project** (Spark free tier): Enable Authentication (Email/Password), Cloud Firestore, and Cloud Messaging (FCM).
2. **Cloudflare Account** (Free tier): Enable Workers, D1, and R2 (note: R2 requires a payment method on file even on the free tier).
3. **STUN/TURN**: Google/Cloudflare public STUN + Cloudflare Realtime TURN (free tier allowance) or independently configured TURN credentials.
4. **Vercel / Cloudflare Pages** (Free tier): For hosting `apps/admin` (Next.js).

## 2. Deploy Primary Backend (Firebase)
```bash
cd backend/firebase
npx firebase-tools login
npx firebase-tools use <your-project-id>
npx firebase-tools deploy --only firestore:rules,firestore:indexes
```

## 3. Deploy Secondary Backend (Cloudflare Workers + D1 + R2)
```bash
cd backend/cloudflare
npm install
npx wrangler d1 create duo-db
npx wrangler r2 bucket create duo-encrypted-blobs
# Update database_id in wrangler.toml
npx wrangler d1 migrations apply duo-db --remote
npx wrangler secret put ADMIN_JWT_SECRET
npx wrangler secret put FIREBASE_PROJECT_ID
npx wrangler deploy
```

## 4. Deploy Admin Dashboard (Next.js)
```bash
cd apps/admin
npm install
npm run build
# Deploy to Vercel or Cloudflare Pages with .env variables configured
```

## 5. Build Flutter Clients
Requires Flutter SDK >= 3.24 installed on target build OS:
- **Android**: `cd apps/mobile && flutter build appbundle --release`
- **iOS** (macOS + Xcode + Apple Developer account required): `flutter build ipa --release`
- **Windows**: `cd apps/desktop && flutter build windows --release`
- **macOS** (macOS host): `flutter build macos --release`
- **Linux** (Linux host): `flutter build linux --release`
