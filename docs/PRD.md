# DUO — Product Requirements Document (PRD)

## 1. Product Vision & Invariant
DUO is a private 1-to-1 communication and relationship ecosystem governed by one strict rule:
**One account = One active partner = One private communication space.**

## 2. Core Modules
1. **Messenger (Mandatory Core)**: Private P2P-first E2EE text, voice (<=5 min), round video (<=60s), media/files (<=100 MB chunked), local FTS5 search, disappearing messages, message scheduling, silent send, replies/edits/reactions/pins, one-time & live location (15m/1h/8h), and 1-to-1 WebRTC voice/video calls (720p adaptive -> 360p -> audio-only fallback).
2. **Couple Space (Optional Modular Suite)**: Shared Memories, Relationship Timeline, Moments/Countdowns, Shared Space (notes, shopping, tasks, travel, movies, books, goals, wishlists), Private Letters (scheduled/locked), Daily Questions (no scoring/judgment), optional Mood Check-In, Date Planner, and planned modular extensions (Playlist Links, Memory Map, Digital Time Capsule, Private Vault, Mini Games).
3. **Discover (Optional, Single Users Only)**: 18+ DOB-checked, email-verified users with **no active partner**. Supports Browse (swipe Like/Pass) and Search (username, age range, approximate city, language, interests). Connections require **Mutual Match** or **Direct Request** + bilateral final confirmation.
4. **Admin Console (Separate Next.js Web App)**: Aggregated health, user/relationship metadata, opaque delivery queue monitoring, multi-provider quota alerts (70%/85%/95%), support tickets (opt-in diagnostics), moderation queue, RBAC (Owner, Admin, Technical Operator, Support, Moderator, Analyst), audit logs, feature flags, and maintenance mode. Zero plaintext message access.

## 3. Relationship Lifecycle Rules (Backend Enforced)
- Active partner count is strictly `0` or `1`.
- Invitations use cryptographically random tokens, expire in 7 days, and require bilateral consent.
- Unpair is unilateral and immediate: revokes active relationship, blocks new messages, invalidates relationship encryption keys, deletes queued offline payloads & shared backups, marks local shared data for erasure, and re-enables Discover eligibility.
- Reconnection requires a fresh invitation and fresh consent.

## 4. Device Limits
- Maximum **1 primary phone** + **1 independent companion desktop** (Windows/macOS/Linux) paired via QR + primary phone confirmation, with independent cryptographic device keys and revocation.

## 5. Non-Goals
- No public groups, channels, broadcast lists, or social feeds.
- No paid VPS or silent paid-tier upgrades.
- No plaintext message storage or server-side message search.
