library design_system;

import 'package:flutter/material.dart';
import 'package:shared_models/shared_models.dart';

/// DUO Color Tokens — Calm, private, refined warm-minimalist palette.
class DuoColors {
  // Light Palette (Warm alabaster + terracotta + slate)
  static const lightCanvas = Color(0xFFFAF9F7);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceMuted = Color(0xFFF3F0EB);
  static const lightBorder = Color(0xFFE7E2DA);
  static const lightInk = Color(0xFF1C1917);
  static const lightInkMuted = Color(0xFF6B655E);
  static const lightAccent = Color(0xFFC2644A);
  static const lightAccentSoft = Color(0xFFF8E8E2);

  // Dark Palette (Obsidian charcoal + muted rosewood + slate)
  static const darkCanvas = Color(0xFF0D1117);
  static const darkSurface = Color(0xFF151B23);
  static const darkSurfaceMuted = Color(0xFF1C232D);
  static const darkBorder = Color(0xFF28303D);
  static const darkInk = Color(0xFFF5F4F0);
  static const darkInkMuted = Color(0xFF9BA3B0);
  static const darkAccent = Color(0xFFDF8266);
  static const darkAccentSoft = Color(0xFF2D1E1B);

  // Semantic
  static const slateSecondary = Color(0xFF4F628E);
  static const success = Color(0xFF2E7D5B);
  static const warning = Color(0xFFC4841D);
  static const danger = Color(0xFFC53B3B);
}

class DuoTheme {
  static ThemeData light({String fontFamily = 'Vazirmatn'}) {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: DuoColors.lightCanvas,
      colorScheme: const ColorScheme.light(
        primary: DuoColors.lightAccent,
        secondary: DuoColors.slateSecondary,
        surface: DuoColors.lightSurface,
        error: DuoColors.danger,
        onPrimary: Colors.white,
        onSurface: DuoColors.lightInk,
      ),
      dividerColor: DuoColors.lightBorder,
      cardTheme: CardThemeData(
        color: DuoColors.lightSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: DuoColors.lightBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: DuoColors.lightSurfaceMuted,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  static ThemeData dark({String fontFamily = 'Vazirmatn'}) {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: DuoColors.darkCanvas,
      colorScheme: const ColorScheme.dark(
        primary: DuoColors.darkAccent,
        secondary: DuoColors.slateSecondary,
        surface: DuoColors.darkSurface,
        error: DuoColors.danger,
        onPrimary: Color(0xFF140C0A),
        onSurface: DuoColors.darkInk,
      ),
      dividerColor: DuoColors.darkBorder,
      cardTheme: CardThemeData(
        color: DuoColors.darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: DuoColors.darkBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: DuoColors.darkSurfaceMuted,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

/// Subtle pill showing connection security & transport mode (P2P / Offline Queue / Offline).
class DuoTransportPill extends StatelessWidget {
  final String label;
  final bool isP2P;
  final bool isOffline;

  const DuoTransportPill({
    super.key,
    required this.label,
    this.isP2P = false,
    this.isOffline = false,
  });

  @override
  Widget build(BuildContext context) {
    final dotColor = isP2P
        ? DuoColors.success
        : (isOffline ? DuoColors.warning : DuoColors.slateSecondary);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? DuoColors.darkSurfaceMuted : DuoColors.lightSurfaceMuted,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isDark ? DuoColors.darkBorder : DuoColors.lightBorder,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.1,
                ),
          ),
        ],
      ),
    );
  }
}

/// Distinct visual bubble supporting Text, Voice Waveform, Circular Round Video (<=60s), and Files.
class DuoMessageBubble extends StatelessWidget {
  final DuoMessage message;
  final bool isMe;

  const DuoMessageBubble({
    super.key,
    required this.message,
    required this.isMe,
  });

  IconData _statusIcon(MessageState s) {
    switch (s) {
      case MessageState.queuedLocally:
      case MessageState.sending:
        return Icons.schedule_rounded;
      case MessageState.sent:
        return Icons.check_rounded;
      case MessageState.delivered:
        return Icons.done_all_rounded;
      case MessageState.read:
        return Icons.done_all_rounded;
      case MessageState.failed:
      case MessageState.expired:
        return Icons.error_outline_rounded;
      default:
        return Icons.lock_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isMe
        ? (isDark ? DuoColors.darkAccentSoft : DuoColors.lightAccentSoft)
        : (isDark ? DuoColors.darkSurface : DuoColors.lightSurface);
    final border = isDark ? DuoColors.darkBorder : DuoColors.lightBorder;

    if (message.type == MessageType.roundVideo) {
      // Distinct Telegram-style Circular Video Message (<=60s)
      return Align(
        alignment: isMe ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          width: 196,
          height: 196,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: DuoColors.darkSurfaceMuted,
            border: Border.all(
              color: isDark ? DuoColors.darkAccent : DuoColors.lightAccent,
              width: 2.5,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Icon(Icons.play_circle_outline_rounded, size: 48, color: Colors.white),
              Positioned(
                bottom: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '0:${(message.durationSeconds ?? 15).toString().padLeft(2, '0')}',
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Align(
      alignment: isMe ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 340),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (message.type == MessageType.voice)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.play_arrow_rounded,
                      color: isDark ? DuoColors.darkAccent : DuoColors.lightAccent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${(message.durationSeconds ?? 0) ~/ 60}:${((message.durationSeconds ?? 0) % 60).toString().padLeft(2, '0')}',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              )
            else
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  message.plaintextBody ?? '',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.45),
                ),
              ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${message.createdAt.hour.toString().padLeft(2, '0')}:${message.createdAt.minute.toString().padLeft(2, '0')}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: isDark ? DuoColors.darkInkMuted : DuoColors.lightInkMuted,
                      ),
                ),
                if (isMe) ...[
                  const SizedBox(width: 4),
                  Icon(
                    _statusIcon(message.state),
                    size: 14,
                    color: message.state == MessageState.read
                        ? DuoColors.success
                        : (isDark ? DuoColors.darkInkMuted : DuoColors.lightInkMuted),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
