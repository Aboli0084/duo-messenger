library design_system;

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';

/// DUO v4.0 Anti-AI Monochrome Luxury Palette — Aligned with WARP & DUO Monogram.
/// Pure OLED Black (#000000) + Graphite Surfaces + Stark White (#FFFFFF) primary controls.
/// Zero generic neon gradients.
class DuoColors {
  // OLED Monochrome Dark
  static const darkCanvas = Color(0xFF000000);
  static const darkSurface = Color(0xFF0E0E11);
  static const darkSurfaceElevated = Color(0xFF17171C);
  static const darkSurfaceMuted = Color(0xFF202026);
  static const darkBorder = Color(0x14FFFFFF); // 8% hairline
  static const darkInk = Color(0xFFFFFFFF);
  static const darkInkMuted = Color(0xFF8E8E93);
  static const darkAccent = Color(0xFFFFFFFF); // Crisp monochrome primary
  static const darkAccentBlue = Color(0xFF2F80ED); // Restrained Telegram-grade blue for outgoing bubbles
  static const darkBubbleMe = Color(0xFF1F242D);
  static const darkBubblePartner = Color(0xFF141418);

  // Pure Editorial Light
  static const lightCanvas = Color(0xFFFFFFFF);
  static const lightSurface = Color(0xFFF6F6F8);
  static const lightSurfaceElevated = Color(0xFFFFFFFF);
  static const lightSurfaceMuted = Color(0xFFECECF0);
  static const lightBorder = Color(0x14000000);
  static const lightInk = Color(0xFF09090B);
  static const lightInkMuted = Color(0xFF6E6E73);
  static const lightAccent = Color(0xFF09090B);
  static const lightBubbleMe = Color(0xFF09090B);
  static const lightBubblePartner = Color(0xFFF2F2F7);

  // Semantic (used strictly for status meaning, never decoration)
  static const indigo = Color(0xFF5E7CE2);
  static const emerald = Color(0xFF30D158);
  static const amber = Color(0xFFFFB340);
  static const crimson = Color(0xFFFF453A);
  static const rose = Color(0xFFFF4D6D);

  // Clean subtle gradients retained only for semantic badges/compat
  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFFFFF), Color(0xFFE5E5EA)],
  );

  static const LinearGradient outgoingBubbleGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
  );
}

class DuoTheme {
  static const String defaultFont = 'packages/design_system/Vazirmatn';

  static ThemeData dark() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: defaultFont,
      scaffoldBackgroundColor: DuoColors.darkCanvas,
      splashFactory: InkSparkle.splashFactory,
      colorScheme: const ColorScheme.dark(
        primary: Colors.white,
        secondary: DuoColors.darkAccentBlue,
        surface: DuoColors.darkSurface,
        error: DuoColors.crimson,
        onPrimary: Color(0xFF000000),
        onSurface: DuoColors.darkInk,
        outline: DuoColors.darkBorder,
        outlineVariant: DuoColors.darkBorder,
      ),
      dividerColor: DuoColors.darkBorder,
      dividerTheme: const DividerThemeData(
        color: DuoColors.darkBorder,
        thickness: 0.7,
        space: 1,
      ),
      tabBarTheme: const TabBarThemeData(
        dividerColor: DuoColors.darkBorder,
        indicatorColor: Colors.white,
        labelColor: Colors.white,
        unselectedLabelColor: DuoColors.darkInkMuted,
        labelStyle: TextStyle(fontFamily: defaultFont, fontWeight: FontWeight.w700, fontSize: 13.5),
        unselectedLabelStyle: TextStyle(fontFamily: defaultFont, fontWeight: FontWeight.w500, fontSize: 13.5),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: DuoColors.darkCanvas,
        foregroundColor: DuoColors.darkInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: DuoColors.darkSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: DuoColors.darkBorder, width: 0.8),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: DuoColors.darkSurfaceElevated,
        hintStyle: const TextStyle(color: DuoColors.darkInkMuted, fontSize: 13.5),
        labelStyle: const TextStyle(color: DuoColors.darkInkMuted, fontSize: 13),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: DuoColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: DuoColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.white, width: 1.1),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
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
      splashFactory: InkSparkle.splashFactory,
      colorScheme: const ColorScheme.light(
        primary: Color(0xFF09090B),
        secondary: DuoColors.darkAccentBlue,
        surface: DuoColors.lightSurface,
        error: DuoColors.crimson,
        onPrimary: Colors.white,
        onSurface: DuoColors.lightInk,
        outline: DuoColors.lightBorder,
        outlineVariant: DuoColors.lightBorder,
      ),
      dividerColor: DuoColors.lightBorder,
      dividerTheme: const DividerThemeData(
        color: DuoColors.lightBorder,
        thickness: 0.7,
        space: 1,
      ),
      tabBarTheme: const TabBarThemeData(
        dividerColor: DuoColors.lightBorder,
        indicatorColor: Color(0xFF09090B),
        labelColor: Color(0xFF09090B),
        unselectedLabelColor: DuoColors.lightInkMuted,
        labelStyle: TextStyle(fontFamily: defaultFont, fontWeight: FontWeight.w700, fontSize: 13.5),
        unselectedLabelStyle: TextStyle(fontFamily: defaultFont, fontWeight: FontWeight.w500, fontSize: 13.5),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: DuoColors.lightCanvas,
        foregroundColor: DuoColors.lightInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: DuoColors.lightSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: DuoColors.lightBorder, width: 0.8),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: DuoColors.lightSurfaceMuted,
        hintStyle: const TextStyle(color: DuoColors.lightInkMuted, fontSize: 13.5),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF09090B), width: 1.1),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF09090B),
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

/// Subtle Frosted Glass container (zero muddy opacity).
class DuoGlass extends StatelessWidget {
  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;
  final double blur;

  const DuoGlass({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.padding,
    this.blur = 18,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF121216).withValues(alpha: 0.85)
                : Colors.white.withValues(alpha: 0.9),
            borderRadius: borderRadius,
            border: Border.all(
              color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.07),
              width: 0.8,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Sleek iOS/Threads-style Pill Segmented Control.
class DuoPillSwitch extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const DuoPillSwitch({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(3.5),
      decoration: BoxDecoration(
        color: isDark ? DuoColors.darkSurfaceElevated : DuoColors.lightSurfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? DuoColors.darkBorder : DuoColors.lightBorder, width: 0.8),
      ),
      child: Row(
        children: List.generate(labels.length, (i) {
          final active = i == selectedIndex;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: active ? (isDark ? Colors.white : const Color(0xFF09090B)) : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Text(
                  labels[i],
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: active
                        ? (isDark ? Colors.black : Colors.white)
                        : (isDark ? DuoColors.darkInkMuted : DuoColors.lightInkMuted),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Crisp High-Contrast Monochrome CTA Button (Apple / WARP / Vercel aesthetic — zero AI neon gradient).
class DuoGradientButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool loading;

  const DuoGradientButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disabled = onPressed == null || loading;
    final bg = isDark ? Colors.white : const Color(0xFF09090B);
    final fg = isDark ? Colors.black : Colors.white;

    return Opacity(
      opacity: disabled ? 0.38 : 1,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: disabled ? null : onPressed,
          borderRadius: BorderRadius.circular(14),
          child: Ink(
            height: 48,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: loading
                  ? SizedBox(
                      width: 19,
                      height: 19,
                      child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, color: fg, size: 18),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          label,
                          style: TextStyle(
                            color: fg,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Official DUO Geometric Monogram (Option 2 — pure white on black, WARP sibling).
class DuoLogo extends StatelessWidget {
  final double size;
  const DuoLogo({super.key, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.24),
      child: Image.asset(
        'assets/branding/duo_logo.png',
        package: 'design_system',
        width: size,
        height: size,
        fit: BoxFit.cover,
      ),
    );
  }
}

/// Clean Avatar supporting REAL local photo files (FileImage) with crisp monochrome initial fallback.
class DuoAvatar extends StatelessWidget {
  final String name;
  final String? imagePath;
  final double size;
  final List<Color> gradient;
  final bool showOnlineDot;
  final bool isOnline;

  const DuoAvatar({
    super.key,
    required this.name,
    this.imagePath,
    this.size = 44,
    this.gradient = const [Color(0xFF232329), Color(0xFF16161B)],
    this.showOnlineDot = false,
    this.isOnline = true,
  });

  @override
  Widget build(BuildContext context) {
    final hasFile = imagePath != null && imagePath!.isNotEmpty && File(imagePath!).existsSync();
    final initial = name.trim().isEmpty ? 'D' : name.trim().characters.first.toUpperCase();

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: hasFile ? null : LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: gradient),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14), width: 1),
            image: hasFile ? DecorationImage(image: FileImage(File(imagePath!)), fit: BoxFit.cover) : null,
          ),
          alignment: Alignment.center,
          child: hasFile
              ? null
              : Text(
                  initial,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: size * 0.38,
                  ),
                ),
        ),
        if (showOnlineDot)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: size * 0.26,
              height: size * 0.26,
              decoration: BoxDecoration(
                color: isOnline ? DuoColors.emerald : DuoColors.amber,
                shape: BoxShape.circle,
                border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 2),
              ),
            ),
          ),
      ],
    );
  }
}

/// Minimal tactile transport indicator.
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
    final dot = isP2P ? DuoColors.emerald : (isOffline ? DuoColors.amber : DuoColors.darkAccentBlue);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6.5, height: 6.5, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: Theme.of(context).brightness == Brightness.dark
                  ? DuoColors.darkInkMuted
                  : DuoColors.lightInkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Ultra-subtle minimal dot grid for chat canvas.
class DuoChatPatternPainter extends CustomPainter {
  final bool isDark;
  DuoChatPatternPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withValues(alpha: isDark ? 0.02 : 0.025)
      ..style = PaintingStyle.fill;
    const step = 40.0;
    for (double y = 16; y < size.height; y += step) {
      for (double x = 16; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.0, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant DuoChatPatternPainter oldDelegate) => oldDelegate.isDark != isDark;
}

/// Crisp QR Matrix widget.
class DuoQrMatrix extends StatelessWidget {
  final String data;
  final double size;

  const DuoQrMatrix({super.key, required this.data, this.size = 160});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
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
    final paint = Paint()..color = const Color(0xFF000000);
    final seed = data.codeUnits.fold<int>(17, (a, b) => (a * 31 + b) & 0x7fffffff);
    final rng = math.Random(seed);

    bool isFinder(int r, int c) =>
        (r < 7 && c < 7) || (r < 7 && c >= grid - 7) || (r >= grid - 7 && c < 7);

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
              Rect.fromLTWH(c * cell, r * cell, cell * 0.86, cell * 0.86),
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
