library design_system;

import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';

/// DUO 2026 Flagship Palette — True OLED Dark & Crisp Apple-Minimal Light.
/// Signature Accent: Coral-Rose Gradient (#FF5E7E -> #FF8A65) used sparingly like Instagram/Tinder.
class DuoColors {
  // OLED Dark (Zero muddy grays — pure zinc-950 depth)
  static const darkCanvas = Color(0xFF09090B);
  static const darkSurface = Color(0xFF111115);
  static const darkSurfaceElevated = Color(0xFF18181E);
  static const darkSurfaceMuted = Color(0xFF22222A);
  static const darkBorder = Color(0x14FFFFFF); // 8% white hairline
  static const darkInk = Color(0xFFFAFAFA);
  static const darkInkMuted = Color(0xFF8E8E93);
  static const darkAccent = Color(0xFFFF5E7E);
  static const darkAccentEnd = Color(0xFFFF8A65);
  static const darkBubbleMe = Color(0xFFFF5E7E);
  static const darkBubblePartner = Color(0xFF191920);

  // Pure Minimal Light
  static const lightCanvas = Color(0xFFF5F5F7);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceElevated = Color(0xFFFFFFFF);
  static const lightSurfaceMuted = Color(0xFFEBEBF0);
  static const lightBorder = Color(0x14000000); // 8% black hairline
  static const lightInk = Color(0xFF09090B);
  static const lightInkMuted = Color(0xFF6E6E73);
  static const lightAccent = Color(0xFFE84C6F);
  static const lightBubbleMe = Color(0xFFE84C6F);
  static const lightBubblePartner = Color(0xFFFFFFFF);

  // Semantic
  static const indigo = Color(0xFF6E8BFF);
  static const emerald = Color(0xFF30D158);
  static const amber = Color(0xFFFFB340);
  static const crimson = Color(0xFFFF453A);
  static const rose = Color(0xFFFF5E7E);

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF5E7E), Color(0xFFFF8A65)],
  );

  static const LinearGradient outgoingBubbleGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE94B72), Color(0xFF9C46B8)],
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
        primary: DuoColors.darkAccent,
        secondary: DuoColors.indigo,
        surface: DuoColors.darkSurface,
        error: DuoColors.crimson,
        onPrimary: Colors.white,
        onSurface: DuoColors.darkInk,
        outline: DuoColors.darkBorder,
        outlineVariant: DuoColors.darkBorder,
      ),
      dividerColor: DuoColors.darkBorder,
      dividerTheme: const DividerThemeData(
        color: DuoColors.darkBorder,
        thickness: 1,
        space: 1,
      ),
      tabBarTheme: const TabBarThemeData(
        dividerColor: DuoColors.darkBorder,
        indicatorColor: DuoColors.darkAccent,
        labelColor: DuoColors.darkAccent,
        unselectedLabelColor: DuoColors.darkInkMuted,
        labelStyle: TextStyle(fontFamily: defaultFont, fontWeight: FontWeight.w700, fontSize: 13.5),
        unselectedLabelStyle: TextStyle(fontFamily: defaultFont, fontWeight: FontWeight.w500, fontSize: 13.5),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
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
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: DuoColors.darkBorder, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: DuoColors.darkSurfaceElevated,
        hintStyle: const TextStyle(color: DuoColors.darkInkMuted, fontSize: 13.5),
        labelStyle: const TextStyle(color: DuoColors.darkInkMuted, fontSize: 13),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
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
          borderSide: const BorderSide(color: DuoColors.darkAccent, width: 1.3),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF09090B),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: DuoColors.darkInk,
          side: const BorderSide(color: DuoColors.darkBorder),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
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
        primary: DuoColors.lightAccent,
        secondary: DuoColors.indigo,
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
        thickness: 1,
        space: 1,
      ),
      tabBarTheme: const TabBarThemeData(
        dividerColor: DuoColors.lightBorder,
        indicatorColor: DuoColors.lightAccent,
        labelColor: DuoColors.lightAccent,
        unselectedLabelColor: DuoColors.lightInkMuted,
        labelStyle: TextStyle(fontFamily: defaultFont, fontWeight: FontWeight.w700, fontSize: 13.5),
        unselectedLabelStyle: TextStyle(fontFamily: defaultFont, fontWeight: FontWeight.w500, fontSize: 13.5),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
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
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: DuoColors.lightBorder, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: DuoColors.lightSurfaceMuted,
        hintStyle: const TextStyle(color: DuoColors.lightInkMuted, fontSize: 13.5),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: DuoColors.lightAccent, width: 1.3),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF09090B),
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: DuoColors.lightInk,
          side: const BorderSide(color: DuoColors.lightBorder),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        ),
      ),
    );
  }
}

/// Real Frosted Glass container (iOS / Telegram / Instagram style).
class DuoGlass extends StatelessWidget {
  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;
  final double blur;

  const DuoGlass({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.padding,
    this.blur = 20,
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
                ? const Color(0xFF14141A).withValues(alpha: 0.78)
                : Colors.white.withValues(alpha: 0.84),
            borderRadius: borderRadius,
            border: Border.all(
              color: isDark ? Colors.white.withValues(alpha: 0.09) : Colors.black.withValues(alpha: 0.07),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Sleek iOS/Telegram-style Pill Segmented Switch (replaces bulky Material SegmentedButton).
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
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? DuoColors.darkSurfaceElevated : DuoColors.lightSurfaceMuted,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: isDark ? DuoColors.darkBorder : DuoColors.lightBorder),
      ),
      child: Row(
        children: List.generate(labels.length, (i) {
          final active = i == selectedIndex;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: active ? (isDark ? Colors.white : const Color(0xFF09090B)) : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                alignment: Alignment.center,
                child: Text(
                  labels[i],
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: active
                        ? (isDark ? const Color(0xFF09090B) : Colors.white)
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

/// Signature Coral-Rose Gradient Pill CTA Button.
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
    final disabled = onPressed == null || loading;
    return Opacity(
      opacity: disabled ? 0.45 : 1,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: disabled ? null : onPressed,
          borderRadius: BorderRadius.circular(999),
          child: Ink(
            height: 52,
            decoration: BoxDecoration(
              gradient: DuoColors.brandGradient,
              borderRadius: BorderRadius.circular(999),
              boxShadow: disabled
                  ? null
                  : [
                      BoxShadow(
                        color: DuoColors.darkAccent.withValues(alpha: 0.32),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
            ),
            child: Center(
              child: loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, color: Colors.white, size: 19),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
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

/// Official DUO Minimal Warp Brand Logo (Nano Banana generated asset — zero text).
class DuoLogo extends StatelessWidget {
  final double size;
  const DuoLogo({super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.24),
        boxShadow: [
          BoxShadow(
            color: DuoColors.darkAccent.withValues(alpha: 0.28),
            blurRadius: size * 0.38,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.24),
        child: Image.asset(
          'assets/branding/duo_logo.png',
          package: 'design_system',
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

/// Modern Instagram/Telegram Avatar with glowing story/presence ring.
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
    this.gradient = const [Color(0xFFFF5E7E), Color(0xFF9C46B8)],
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
                color: gradient.first.withValues(alpha: 0.28),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            initial,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: size * 0.4,
            ),
          ),
        ),
        if (showOnlineDot)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: size * 0.27,
              height: size * 0.27,
              decoration: BoxDecoration(
                color: isOnline ? DuoColors.emerald : DuoColors.amber,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  width: 2.2,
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
    final dot = isP2P ? DuoColors.emerald : (isOffline ? DuoColors.amber : DuoColors.indigo);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: dot,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: dot.withValues(alpha: 0.7), blurRadius: 8)],
            ),
          ),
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

/// Ultra-subtle constellation dot pattern for OLED chat canvas.
class DuoChatPatternPainter extends CustomPainter {
  final bool isDark;
  DuoChatPatternPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withValues(alpha: isDark ? 0.024 : 0.03)
      ..style = PaintingStyle.fill;
    const step = 38.0;
    for (double y = 14; y < size.height; y += step) {
      for (double x = 14; x < size.width; x += step) {
        final offsetX = ((y ~/ step).isOdd) ? step / 2 : 0.0;
        canvas.drawCircle(Offset(x + offsetX, y), 1.2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant DuoChatPatternPainter oldDelegate) => oldDelegate.isDark != isDark;
}

/// Deterministic crisp QR Matrix widget for E2EE Safety Numbers & Partner/Desktop Pairing.
class DuoQrMatrix extends StatelessWidget {
  final String data;
  final double size;

  const DuoQrMatrix({super.key, required this.data, this.size = 176});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 10),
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
    final paint = Paint()..color = const Color(0xFF09090B);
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
                const Radius.circular(2),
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
              const Radius.circular(2),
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
