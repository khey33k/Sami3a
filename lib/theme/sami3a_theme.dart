import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Unified Shazam-inspired + Apple iOS elegance design system for Sami3a.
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

/// Global Apple-grade bouncing scroll physics across touch, trackpad, and mouse.
class AppleScrollBehavior extends MaterialScrollBehavior {
  const AppleScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
    );
  }

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    // Pure iOS rubber-band bounce without Material stretch/glow overlay
    return child;
  }
}

/// Apple-Music-style spring-press scale micro-interaction (instant 90ms press, silky spring release).
class AppleTapScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  final bool haptic;

  const AppleTapScale({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = 0.968,
    this.haptic = false,
  });

  @override
  State<AppleTapScale> createState() => _AppleTapScaleState();
}

class _AppleTapScaleState extends State<AppleTapScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    if (!enabled) return widget.child;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) HapticFeedback.selectionClick();
              widget.onTap!();
            },
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: Duration(milliseconds: _pressed ? 85 : 220),
        curve: _pressed ? Curves.easeOutQuad : Curves.easeOutBack,
        child: AnimatedOpacity(
          opacity: _pressed ? 0.92 : 1.0,
          duration: const Duration(milliseconds: 90),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Silky Apple Music modal sheet route with fast-out-expo curve and subtle backdrop dim.
class AppleSheetRoute<T> extends PageRouteBuilder<T> {
  AppleSheetRoute({required WidgetBuilder builder})
      : super(
          opaque: false,
          barrierColor: Colors.black.withValues(alpha: 0.45),
          transitionDuration: const Duration(milliseconds: 380),
          reverseTransitionDuration: const Duration(milliseconds: 300),
          pageBuilder: (context, _, _) => builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutExpo,
              reverseCurve: Curves.easeInCubic,
            );
            final slide = Tween<Offset>(
              begin: const Offset(0, 1.0),
              end: Offset.zero,
            ).animate(curved);
            final radius = Tween<double>(begin: 34.0, end: 0.0).animate(curved);
            return SlideTransition(
              position: slide,
              child: AnimatedBuilder(
                animation: radius,
                builder: (_, inner) => radius.value > 0.5
                    ? ClipRRect(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(radius.value),
                        ),
                        child: inner,
                      )
                    : inner!,
                child: child,
              ),
            );
          },
        );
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
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.white.withValues(alpha: 0.06),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
          TargetPlatform.fuchsia: CupertinoPageTransitionsBuilder(),
        },
      ),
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
          letterSpacing: 0.4,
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

/// High-FPS Apple iOS Dark-Glass Card.
///
/// By default (`frosted: false`), renders a GPU-lightweight layered specular glass surface
/// with zero `BackdropFilter` saveLayer overhead so 248+ item lists scroll at locked 60/120fps,
/// paired with crisp Apple spring-press feedback (`AppleTapScale`).
/// Pass `frosted: true` only for static floating chrome overlays.
class GlassCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final bool isHighlighted;
  final Color? highlightColor;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final bool frosted;

  const GlassCard({
    super.key,
    required this.child,
    this.onTap,
    this.isHighlighted = false,
    this.highlightColor,
    this.padding,
    this.margin,
    this.borderRadius = 22,
    this.frosted = false,
  });

  @override
  Widget build(BuildContext context) {
    final accent = highlightColor ?? Sami3aColors.shazamBlueBright;

    final surface = Container(
      padding: padding ?? const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          colors: isHighlighted
              ? [
                  Color.lerp(Sami3aColors.bgCard, accent, 0.24)!.withValues(alpha: 0.94),
                  Color.lerp(Sami3aColors.bgSurface, accent, 0.08)!.withValues(alpha: 0.90),
                ]
              : [
                  const Color(0xFF15264A).withValues(alpha: frosted ? 0.72 : 0.86),
                  const Color(0xFF0B162E).withValues(alpha: frosted ? 0.62 : 0.82),
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: isHighlighted
              ? accent.withValues(alpha: 0.58)
              : Colors.white.withValues(alpha: 0.11),
          width: isHighlighted ? 1.35 : 0.9,
        ),
        boxShadow: isHighlighted
            ? [
                BoxShadow(
                  color: accent.withValues(alpha: 0.14),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: child,
    );

    Widget body = frosted
        ? ClipRRect(
            borderRadius: BorderRadius.circular(borderRadius),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: surface,
            ),
          )
        : surface;

    if (onTap != null) {
      body = AppleTapScale(
        onTap: onTap,
        pressedScale: 0.976,
        haptic: true,
        child: body,
      );
    }

    return Padding(
      padding: margin ?? const EdgeInsets.symmetric(vertical: 5.5, horizontal: 16),
      child: body,
    );
  }
}

/// Iconic Shazam-inspired Sami3a emblem painter matching the flagship App Icon:
/// minimalist luminous open Mushaf embraced by twin animated acoustic soundwaves
/// and crowned by a warm champagne-gold crescent moon.
class Sami3aEmblemPainter extends CustomPainter {
  final Color color;
  final double progress;

  const Sami3aEmblemPainter({
    this.color = Colors.white,
    this.progress = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.shortestSide;
    final cx = size.width / 2;
    final cy = size.height / 2;
    final bookY = cy + u * 0.075;

    final phase = progress * 2 * pi;
    final wave1Shift = sin(phase) * (u * 0.014);
    final wave2Shift = sin(phase - 0.7) * (u * 0.018);
    final crescentFloat = sin(phase) * (u * 0.010);

    // 1. Minimalist Open Mushaf (Left & Right Symmetrical Curved Pages)
    final pagePaint = Paint()
      ..color = color.withValues(alpha: 0.96)
      ..style = PaintingStyle.fill;

    final leftPage = Path()
      ..moveTo(cx - u * 0.022, bookY - u * 0.125)
      ..quadraticBezierTo(
        cx - u * 0.11,
        bookY - u * 0.195,
        cx - u * 0.225,
        bookY - u * 0.185,
      )
      ..lineTo(cx - u * 0.225, bookY + u * 0.105)
      ..quadraticBezierTo(
        cx - u * 0.105,
        bookY + u * 0.115,
        cx - u * 0.022,
        bookY + u * 0.185,
      )
      ..close();

    final rightPage = Path()
      ..moveTo(cx + u * 0.022, bookY - u * 0.125)
      ..quadraticBezierTo(
        cx + u * 0.11,
        bookY - u * 0.195,
        cx + u * 0.225,
        bookY - u * 0.185,
      )
      ..lineTo(cx + u * 0.225, bookY + u * 0.105)
      ..quadraticBezierTo(
        cx + u * 0.105,
        bookY + u * 0.115,
        cx + u * 0.022,
        bookY + u * 0.185,
      )
      ..close();

    canvas.drawPath(leftPage, pagePaint);
    canvas.drawPath(rightPage, pagePaint);

    // Outer Mushaf cradle cover stroke
    final coverPaint = Paint()
      ..color = color.withValues(alpha: 0.88)
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * 0.036
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final coverPath = Path()
      ..moveTo(cx - u * 0.275, bookY - u * 0.125)
      ..lineTo(cx - u * 0.275, bookY + u * 0.155)
      ..quadraticBezierTo(
        cx - u * 0.115,
        bookY + u * 0.17,
        cx,
        bookY + u * 0.245,
      )
      ..quadraticBezierTo(
        cx + u * 0.115,
        bookY + u * 0.17,
        cx + u * 0.275,
        bookY + u * 0.155,
      )
      ..lineTo(cx + u * 0.275, bookY - u * 0.125);
    canvas.drawPath(coverPath, coverPaint);

    // 2. Twin Concentric Shazam Acoustic Soundwaves (Left & Right)
    final waveCenter = Offset(cx, bookY + u * 0.01);
    final innerWavePaint = Paint()
      ..color = color.withValues(alpha: 0.94)
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * 0.042
      ..strokeCap = StrokeCap.round;

    final outerWavePaint = Paint()
      ..color = Color.lerp(color, Sami3aColors.shazamCyan, 0.35)!.withValues(alpha: 0.82)
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * 0.038
      ..strokeCap = StrokeCap.round;

    final rInner = Rect.fromCircle(center: waveCenter, radius: u * 0.365 + wave1Shift);
    final rOuter = Rect.fromCircle(center: waveCenter, radius: u * 0.455 + wave2Shift);

    // Left waves
    canvas.drawArc(rInner, pi * 0.81, pi * 0.38, false, innerWavePaint);
    canvas.drawArc(rOuter, pi * 0.78, pi * 0.44, false, outerWavePaint);
    // Right waves
    canvas.drawArc(rInner, -pi * 0.19, pi * 0.38, false, innerWavePaint);
    canvas.drawArc(rOuter, -pi * 0.22, pi * 0.44, false, outerWavePaint);

    // 3. Warm Champagne-Gold Crescent Moon poised above the Mushaf spine
    final crescentCenter = Offset(cx, cy - u * 0.265 + crescentFloat);
    final cr = u * 0.105;
    final crescentPath = Path()
      ..addOval(Rect.fromCircle(center: crescentCenter, radius: cr));
    final cutoutPath = Path()
      ..addOval(Rect.fromCircle(
        center: Offset(
          crescentCenter.dx + cr * 0.40,
          crescentCenter.dy - cr * 0.34,
        ),
        radius: cr * 0.84,
      ));
    final crescent = Path.combine(PathOperation.difference, crescentPath, cutoutPath);

    final crescentPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: const [Color(0xFFFFEAAD), Color(0xFFF2BC52)],
      ).createShader(Rect.fromCircle(center: crescentCenter, radius: cr))
      ..style = PaintingStyle.fill;

    canvas.drawPath(crescent, crescentPaint);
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

/// Single-pass GPU-accelerated Apple-style live audio equalizer bars (zero AnimatedContainer churn).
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
    final totalWidth = (barCount * 8.5).clamp(24.0, 140.0);
    return RepaintBoundary(
      child: CustomPaint(
        size: Size(totalWidth, 34),
        painter: _AudioEqualizerPainter(
          level: level,
          active: active,
          phase: phase,
          color: color,
          barCount: barCount,
        ),
      ),
    );
  }
}

class _AudioEqualizerPainter extends CustomPainter {
  final double level;
  final bool active;
  final double phase;
  final Color color;
  final int barCount;

  const _AudioEqualizerPainter({
    required this.level,
    required this.active,
    required this.phase,
    required this.color,
    required this.barCount,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const barW = 3.5;
    final step = size.width / barCount;
    final centerY = size.height / 2;

    final shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Colors.white.withValues(alpha: active ? 0.96 : 0.32),
        color.withValues(alpha: active ? 0.88 : 0.22),
      ],
    ).createShader(Offset.zero & size);

    final paint = Paint()..shader = shader;

    for (int i = 0; i < barCount; i++) {
      final centerDist = (i - (barCount - 1) / 2).abs() / (barCount / 2);
      final envelope = 1.0 - (centerDist * 0.55);
      final wave = active
          ? (0.42 + 0.58 * sin(phase * 2 * pi + i * 0.82).abs())
          : 0.16;
      final amplitude = active ? (0.30 + level * 0.70) : 0.18;
      final h = (5.0 + 27.0 * envelope * wave * amplitude).clamp(4.5, size.height);
      final cx = step * (i + 0.5);
      final rrect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, centerY), width: barW, height: h),
        const Radius.circular(3),
      );
      canvas.drawRRect(rrect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _AudioEqualizerPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.level != level ||
      oldDelegate.active != active ||
      oldDelegate.color != color ||
      oldDelegate.barCount != barCount;
}
