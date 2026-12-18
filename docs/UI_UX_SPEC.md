# DUO — UI/UX & Design System Specification

## 1. Visual Identity
- **Tone**: Private, calm, refined, warm-minimalist, trustworthy (never cartoonish or overly romantic).
- **Color Tokens**:
  - Light Canvas: `#FAF9F7`, Surface: `#FFFFFF`, Subtle Border: `#E8E4DE`, Primary Ink: `#1C1917`, Muted Ink: `#78716C`
  - Dark Canvas: `#0D1117`, Surface: `#161B22`, Subtle Border: `#262C36`, Primary Ink: `#F5F5F4`, Muted Ink: `#9CA3AF`
  - Accent Primary (Warm Terracotta/Rosewood): `#C86D51` (Light) / `#E08669` (Dark)
  - Accent Secondary (Calm Slate Indigo): `#4F628E`
  - Semantic: Success `#2E7D5B`, Warning `#C4841D`, Danger `#C53B3B`
- **Typography**: Vazirmatn (Persian/Arabic RTL) + Inter (English LTR), scalable `textScaleFactor`, tabular digits for timestamps and countdowns.

## 2. Localization & Calendar
- Full RTL (Persian) and LTR (English) mirroring.
- Dual calendar engine: Jalali (Shamsi) and Gregorian with localized Persian/Latin numerals and relative date separators.

## 3. Navigation Architecture
- **Mobile Bottom Navigation**: 1) Chat, 2) Couple Space, 3) Memories, 4) Settings. (Single eligible users see Discover tab/entry until paired.)
- **Desktop 3-Pane Layout**: Left Navigation Rail (72px) + Secondary Context/Module List (300px) + Primary Workspace (Fluid) + Optional Right Inspector (Media/Details/Couple Info).
- **Clear Media Distinction**: Distinct controls and visual badges for (1) Voice Message (waveform pill), (2) Round Video Message (circular clipped video player <=60s), (3) Normal Video File (rectangular card with duration/size), and (4) Video Call (full-screen / PiP WebRTC overlay).
