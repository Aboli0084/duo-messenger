library design_system;

import 'dart:math' as math;
import 'package:flutter/material.dart';

/// DUO Flagship Design Tokens — Minimal, private, calm, tactile.
/// Inspired by the clarity of Telegram, warmth of Instagram, and precision of Linear.
class DuoColors {
  // Obsidian Dark Palette
  static const darkCanvas = Color(0xFF0A0C10);
  static const darkSurface = Color(0xFF12151C);
  static const darkSurfaceElevated = Color(0xFF191D27);
  static const darkSurfaceMuted = Color(0xFF202633);
  static const darkBorder = Color(0xFF272E3D);
  static const darkInk = Color(0xFFF6F5F2);
  static const darkInkMuted = Color(0xFF939CAE);
  static const darkAccent = Color(0xFFE27D60);
  static const darkAccentGlow = Color(0xFF2B1C19);
  static const darkBubbleMe = Color(0xFF251E1D);
  static const darkBubblePartner = Color(0xFF161B24);

  // Warm Alabaster Light Palette
  static const lightCanvas = Color(0xFFF6F4F0);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceElevated = Color(0xFFFCFBFA);
  static const lightSurfaceMuted = Color(0xFFECE8E1);
  static const lightBorder = Color(0xFFE3DDD4);
  static const lightInk = Color(0xFF171614);
  static const lightInkMuted = Color(0xFF6E685F);
  static const lightAccent = Color(0xFFC85A3F);
  static const lightAccentGlow = Color(0xFFFAEAE5);
  static const lightBubbleMe = Color(0xFFF9ECE8);
  static const lightBubblePartner = Color(0xFFFFFFFF);

  // Semantic Accents
  static const indigo = Color(0xFF6B84D6);
  static const emerald = Color(0xFF2FB380);
  static const amber = Color(0xFFE09F3E);
  static const crimson = Color(0xFFE05252);
  static const rose = Color(0xFFD96B8A);
}

class DuoTheme {
  static const String defaultFont = 'packages/design_system/Vazirmatn';

  static ThemeData dark() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: defaultFont,
      scaffoldBackgroundColor: DuoColors.darkCanvas,
      colorScheme: const ColorScheme.dark(
        primary: DuoColors.darkAccent,
        secondary: DuoColors.indigo,
        surface: DuoColors.darkSurface,
        error: DuoColors.crimson,
        onPrimary: Color(0xFF140C09),
        onSurface: DuoColors.darkInk,
      ),
      dividerColor: DuoColors.darkBorder,
      appBarTheme: const AppBarTheme(
        backgroundColor: DuoColors.darkSurface,
        foregroundColor: DuoColors.darkInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: DuoColors.darkSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: DuoColors.darkBorder, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: DuoColors.darkSurfaceElevated,
        hintStyle: const TextStyle(color: DuoColors.darkInkMuted, fontSize: 13.5),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: DuoColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: DuoColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: DuoColors.darkAccent, width: 1.4),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: DuoColors.darkAccent,
          foregroundColor: const Color(0xFF140C09),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: DuoColors.darkInk,
          side: const BorderSide(color: DuoColors.darkBorder),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }

  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: defaultFont,
      scaffoldBackgroundColor: DuoColors.lightCanvas,
      colorScheme: const ColorScheme.light(
        primary: DuoColors.lightAccent,
        secondary: DuoColors.indigo,
        surface: DuoColors.lightSurface,
        error: DuoColors.crimson,
        onPrimary: Colors.white,
        onSurface: DuoColors.lightInk,
      ),
      dividerColor: DuoColors.lightBorder,
      appBarTheme: const AppBarTheme(
        backgroundColor: DuoColors.lightSurface,
        foregroundColor: DuoColors.lightInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: DuoColors.lightSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: DuoColors.lightBorder, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: DuoColors.lightSurfaceMuted,
        hintStyle: const TextStyle(color: DuoColors.lightInkMuted, fontSize: 13.5),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: DuoColors.lightAccent, width: 1.4),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: DuoColors.lightAccent,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: DuoColors.lightInk,
          side: const BorderSide(color: DuoColors.lightBorder),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}

/// Refined gradient monogram avatar with live presence / P2P indicator ring.
class DuoAvatar extends StatelessWidget {
  final String name;
  final double size;
  final List<Color> gradient;
  final bool showOnlineDot;
  final bool isOnline;

  const DuoAvatar({
    super.key,
    required this.name,
    this.size = 44,
    this.gradient = const [Color(0xFFE27D60), Color(0xFFB55046)],
    this.showOnlineDot = false,
    this.isOnline = true,
  });

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? 'D' : name.trim().characters.first.toUpperCase();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradient,
            ),
            boxShadow: [
              BoxShadow(
                color: gradient.first.withValues(alpha: 0.22),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            initial,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: size * 0.4,
            ),
          ),
        ),
        if (showOnlineDot)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: size * 0.28,
              height: size * 0.28,
              decoration: BoxDecoration(
                color: isOnline ? DuoColors.emerald : DuoColors.amber,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).colorScheme.surface,
                  width: 2,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Minimal tactile transport pill (Direct P2P / Encrypted Queue / Offline).
class DuoTransportPill extends StatelessWidget {
  final String label;
  final bool isP2P;
  final bool isOffline;
  final VoidCallback? onTap;

  const DuoTransportPill({
    super.key,
    required this.label,
    this.isP2P = false,
    this.isOffline = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dot = isP2P ? DuoColors.emerald : (isOffline ? DuoColors.amber : DuoColors.indigo);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isDark ? DuoColors.darkSurfaceElevated : DuoColors.lightSurfaceMuted,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: dot.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: dot,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: dot.withValues(alpha: 0.6), blurRadius: 6)],
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isDark ? DuoColors.darkInk : DuoColors.lightInk,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Subtle, refined Telegram-inspired geometric dot-lattice backdrop for chat canvas.
class DuoChatPatternPainter extends CustomPainter {
  final bool isDark;
  DuoChatPatternPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withValues(alpha: isDark ? 0.028 : 0.032)
      ..style = PaintingStyle.fill;
    const step = 34.0;
    for (double y = 12; y < size.height; y += step) {
      for (double x = 12; x < size.width; x += step) {
        final offsetX = ((y ~/ step).isOdd) ? step / 2 : 0.0;
        canvas.drawCircle(Offset(x + offsetX, y), 1.35, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant DuoChatPatternPainter oldDelegate) => oldDelegate.isDark != isDark;
}

/// Deterministic crisp visual QR Matrix widget for E2EE Safety Numbers & Desktop/Partner Pairing.
class DuoQrMatrix extends StatelessWidget {
  final String data;
  final double size;

  const DuoQrMatrix({super.key, required this.data, this.size = 180});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: CustomPaint(painter: _QrPainter(data)),
    );
  }
}

class _QrPainter extends CustomPainter {
  final String data;
  _QrPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    const grid = 21;
    final cell = size.width / grid;
    final paint = Paint()..color = const Color(0xFF12151C);
    final seed = data.codeUnits.fold<int>(17, (a, b) => (a * 31 + b) & 0x7fffffff);
    final rng = math.Random(seed);

    bool isFinder(int r, int c) {
      final topLeft = r < 7 && c < 7;
      final topRight = r < 7 && c >= grid - 7;
      final bottomLeft = r >= grid - 7 && c < 7;
      return topLeft || topRight || bottomLeft;
    }

    void drawFinder(int r0, int c0) {
      for (int r = 0; r < 7; r++) {
        for (int c = 0; c < 7; c++) {
          final border = r == 0 || r == 6 || c == 0 || c == 6;
          final core = r >= 2 && r <= 4 && c >= 2 && c <= 4;
          if (border || core) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTWH((c0 + c) * cell, (r0 + r) * cell, cell * 0.92, cell * 0.92),
                const Radius.circular(1.5),
              ),
              paint,
            );
          }
        }
      }
    }

    drawFinder(0, 0);
    drawFinder(0, grid - 7);
    drawFinder(grid - 7, 0);

    for (int r = 0; r < grid; r++) {
      for (int c = 0; c < grid; c++) {
        if (isFinder(r, c)) continue;
        if (rng.nextBool()) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(c * cell, r * cell, cell * 0.88, cell * 0.88),
              const Radius.circular(1.5),
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter oldDelegate) => oldDelegate.data != data;
}
