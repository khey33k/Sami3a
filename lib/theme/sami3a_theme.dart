import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';

/// Unified Shazam-inspired + Islamic elegance design system for Sami3a.
class Sami3aColors {
  static const Color bgDeep = Color(0xFF040914);
  static const Color bgNavy = Color(0xFF08142C);
  static const Color bgSurface = Color(0xFF0E1B36);
  static const Color bgCard = Color(0xFF122140);

  // Signature Shazam electric blue palette
  static const Color shazamBlue = Color(0xFF0088FF);
  static const Color shazamBlueBright = Color(0xFF1CA3FF);
  static const Color shazamBlueDeep = Color(0xFF0048C8);
  static const Color shazamCyan = Color(0xFF00E0FF);

  // Listening active state glow
  static const Color listeningTop = Color(0xFF0062E6);
  static const Color listeningMid = Color(0xFF003B99);
  static const Color listeningBottom = Color(0xFF040C24);

  // Quranic accents (harmonized gold & emerald from Sami3a logo)
  static const Color gold = Color(0xFFF5C451);
  static const Color goldSoft = Color(0xFFFFDE8A);
  static const Color emerald = Color(0xFF00D68F);
  static const Color coral = Color(0xFFFF5A6E);

  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Color(0xB3FFFFFF);
  static const Color textMuted = Color(0x66FFFFFF);
  static const Color borderSubtle = Color(0x1FFFFFFF);
}

/// Dedicated Quranic typography helper using bundled offline AmiriQuran (exact Uthmani diacritics)
/// and Amiri Naskh fallback.
class Sami3aTypography {
  static const String quranFontFamily = 'AmiriQuran';
  static const String arabicUiFontFamily = 'Amiri';

  static TextStyle quran({
    double fontSize = 28,
    Color color = Colors.white,
    FontWeight fontWeight = FontWeight.w400,
    double height = 2.0,
  }) {
    return TextStyle(
      fontFamily: quranFontFamily,
      fontFamilyFallback: const [arabicUiFontFamily],
      fontSize: fontSize,
      color: color,
      fontWeight: fontWeight,
      height: height,
    );
  }
}

class Sami3aTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: Sami3aColors.bgDeep,
      colorScheme: ColorScheme.dark(
        primary: Sami3aColors.shazamBlue,
        secondary: Sami3aColors.gold,
        tertiary: Sami3aColors.emerald,
        surface: Sami3aColors.bgSurface,
        error: Sami3aColors.coral,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: Sami3aColors.bgCard,
        contentTextStyle: const TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

/// Frosted glass card following Shazam's sleek dark glass aesthetic.
class GlassCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final bool isHighlighted;
  final Color? highlightColor;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;

  const GlassCard({
    super.key,
    required this.child,
    this.onTap,
    this.isHighlighted = false,
    this.highlightColor,
    this.padding,
    this.margin,
    this.borderRadius = 22,
  });

  @override
  Widget build(BuildContext context) {
    final accent = highlightColor ?? Sami3aColors.shazamBlueBright;
    return Container(
      margin: margin ?? const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(borderRadius),
              splashColor: accent.withValues(alpha: 0.16),
              highlightColor: accent.withValues(alpha: 0.08),
              child: Container(
                padding: padding ?? const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(borderRadius),
                  gradient: LinearGradient(
                    colors: isHighlighted
                        ? [
                            accent.withValues(alpha: 0.22),
                            accent.withValues(alpha: 0.06),
                          ]
                        : [
                            Colors.white.withValues(alpha: 0.09),
                            Colors.white.withValues(alpha: 0.03),
                          ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: isHighlighted
                        ? accent.withValues(alpha: 0.65)
                        : Colors.white.withValues(alpha: 0.12),
                    width: isHighlighted ? 1.5 : 1,
                  ),
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Iconic Shazam-inspired Sami3a emblem painter:
/// combines twin interlocking acoustic arcs with an open book & crescent silhouette.
class Sami3aEmblemPainter extends CustomPainter {
  final Color color;
  final double progress;

  const Sami3aEmblemPainter({
    this.color = Colors.white,
    this.progress = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.shortestSide * 0.34;

    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.shortestSide * 0.085
      ..strokeCap = StrokeCap.round;

    // Shazam-inspired twin interlocking S-wave arcs
    final shift = sin(progress * 2 * pi) * (size.shortestSide * 0.015);
    final upperRect = Rect.fromCircle(
      center: Offset(cx - r * 0.18, cy - r * 0.12 + shift),
      radius: r * 0.72,
    );
    final lowerRect = Rect.fromCircle(
      center: Offset(cx + r * 0.18, cy + r * 0.12 - shift),
      radius: r * 0.72,
    );

    canvas.drawArc(upperRect, pi * 0.95, pi * 1.15, false, arcPaint);
    canvas.drawArc(lowerRect, -pi * 0.05, pi * 1.15, false, arcPaint);

    // Subtle acoustic wave dots / inner resonance bar
    final innerPaint = Paint()
      ..color = color.withValues(alpha: 0.92)
      ..style = PaintingStyle.fill;

    // Delicate crescent accent at top center
    final crescentCenter = Offset(cx, cy - r * 1.12);
    final crescentRadius = size.shortestSide * 0.055;
    final crescentPath = Path()
      ..addOval(Rect.fromCircle(center: crescentCenter, radius: crescentRadius));
    final cutoutPath = Path()
      ..addOval(Rect.fromCircle(
        center: Offset(
          crescentCenter.dx + crescentRadius * 0.42,
          crescentCenter.dy - crescentRadius * 0.22,
        ),
        radius: crescentRadius * 0.82,
      ));
    final crescent = Path.combine(PathOperation.difference, crescentPath, cutoutPath);
    canvas.drawPath(crescent, innerPaint);
  }

  @override
  bool shouldRepaint(covariant Sami3aEmblemPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.progress != progress;
  }
}

/// Subtle geometric 8-point Islamic star watermark used on Result artwork cards.
class IslamicStarPatternPainter extends CustomPainter {
  final Color color;

  const IslamicStarPatternPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final center = Offset(size.width / 2, size.height / 2);
    for (final factor in [0.22, 0.36, 0.52]) {
      final radius = size.shortestSide * factor;
      _drawStar(canvas, center, radius, 8, paint);
    }
    canvas.drawCircle(center, size.shortestSide * 0.46, paint);
  }

  void _drawStar(Canvas canvas, Offset center, double radius, int points, Paint paint) {
    final path = Path();
    final innerRadius = radius * 0.72;
    for (int i = 0; i < points * 2; i++) {
      final r = i.isEven ? radius : innerRadius;
      final angle = (i * pi / points) - pi / 2;
      final x = center.dx + r * cos(angle);
      final y = center.dy + r * sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant IslamicStarPatternPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Live Shazam-style audio level equalizer bars.
class AudioEqualizerBars extends StatelessWidget {
  final double level; // normalized 0..1
  final bool active;
  final double phase; // animation phase 0..1
  final Color color;
  final int barCount;

  const AudioEqualizerBars({
    super.key,
    required this.level,
    required this.active,
    required this.phase,
    this.color = Sami3aColors.shazamCyan,
    this.barCount = 11,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: List.generate(barCount, (i) {
          final centerDist = (i - (barCount - 1) / 2).abs() / (barCount / 2);
          final envelope = 1.0 - (centerDist * 0.55);
          final wave = active
              ? (0.45 + 0.55 * sin(phase * 2 * pi + i * 0.75).abs())
              : 0.15;
          final amplitude = active ? (0.28 + level * 0.72) : 0.18;
          final h = (6 + 28 * envelope * wave * amplitude).clamp(5.0, 34.0);
          return AnimatedContainer(
            duration: const Duration(milliseconds: 90),
            margin: const EdgeInsets.symmetric(horizontal: 2.5),
            width: 3.5,
            height: h,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withValues(alpha: active ? 0.95 : 0.3),
                  color.withValues(alpha: active ? 0.85 : 0.2),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
