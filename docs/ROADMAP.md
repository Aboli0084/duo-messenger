# DUO — Product & Design Roadmap (Waves 1–4)

## Wave 1 — Live 2-Device Messaging & Anti-AI Visual Overhaul (Highest Priority)
1. **Live E2EE Messaging Between Two Real Devices**:
   - Wire `MessengerScreen` to real `crypto_core` encryption + live Cloudflare Worker (`POST /v1/queue/messages`, `GET /v1/queue/messages`, `POST /v1/queue/ack`) + P2P DataChannel when both online.
2. **Anti-AI Monochrome Flagship Visual Language (Aligned with WARP / DUO Monogram)**:
   - Replace generic "AI neon coral-purple gradients everywhere" with crisp **Monochrome OLED Luxury** (`#000000` canvas, `#111113` surface, `#1C1C1F` elevated, `#FFFFFF` high-contrast primary CTA, subtle single accent color).
   - Remove verbose AI-style explanatory paragraphs and excessive pill badges.
   - Telegram/iMessage grouped message bubble corners, iOS/Telegram grouped settings, Apple Journal editorial Couple Space layout.
3. **Real Profile & Memory Photos**:
   - Pick real photos from Gallery/PC (`image_picker` / `file_selector`) for Profile Avatar, Discover Multi-Photo Cards (Story Tap left/right), and Couple Space Memories.
4. **Tactile Micro-Interactions**:
   - Springy **Swipe-to-Reply**, **Double-Tap ❤️** reaction, **Haptic Feedback**, and **Desktop Keyboard Shortcuts** (`Up Arrow` edit last message, `Ctrl+K` search, `Esc` cancel).

## Wave 2 — Live Calling, Deep Links & Rich Media
1. **Live 2-Way WebRTC Signaling (`signaling_sessions` on Firestore)** + Incoming Call ring screen + **Picture-in-Picture (PiP)** floating video.
2. **Real Deep Links (`duo://pair/...` & Android App Links)** so tapping a Personal Invite Link opens DUO directly to bilateral confirmation + **Burn-After-Use (1h)** invite links.
3. **Cloudflare R2 Activation + Client-Side Media Compression** (70–80% smaller encrypted photos/videos before upload) + **In-Chat Round Video Playback (`video_player`)** & Fullscreen Pinch-to-Zoom Media Viewer.
4. **Voice Preview Before Send** + Live Mic Amplitude Waveform + **Grouped Multi-Photo Albums** in chat.

## Wave 3 — Privacy Superpowers & Couple Space Differentiators
1. **Biometric Lock (`local_auth`)**, **Android `FLAG_SECURE` Screenshot Protection**, **View-Once Media**, and **Quick-Hide / Decoy PIN**.
2. **Silent Pulse (Live Touch)** when both partners are in chat simultaneously.
3. **Shared Minimal Sketch / Doodle Canvas**, **Quiet Status** (`Working`, `Commuting`, `Free to Call`), **Shared Chat Canvas Themes**, **Memory Map**, **Shared Playlist Links**, and **Minimal In-Chat Mini Games**.
4. **100% On-Device DUO Wrapped (Anniversary/Jalali Year Summary)** & **Smart Storage Manager**.

## Wave 4 — Native Production Polish & Distribution
1. **Zero-Preview Push Notifications + Android Inline Reply** (FCM).
2. **Android Home Screen Widget** (Countdown / Mood / Latest Note).
3. **Windows Setup `.exe` Installer + Auto-Updater** via GitHub Releases + **System Tray** + **Desktop Drag & Drop**.
4. **Low-Data Mode (Wi-Fi Only Auto-Download)** & **Encrypted Personal Export Before Unpair**.
