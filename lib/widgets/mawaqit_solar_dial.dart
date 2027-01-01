import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/prayer_times_calculator.dart';
import '../theme/sami3a_theme.dart';

/// Mawaqit-inspired 24-Hour Rounded-Square Solar Prayer Dial:
/// - Perimeter 24h clock track (12 top, 18 right, 24 bottom, 6 left) with crisp radial ticks
/// - Dynamic astronomical day / twilight / night sky wedges clipped inside the dial
/// - Live glowing current-time sun marker orbiting the perimeter
/// - Floating frosted glass prayer pills with bell alert toggles & highlighted Next Prayer card
class MawaqitSolarDial extends StatelessWidget {
  final DailyPrayerSchedule schedule;
  final DateTime now;
  final PrayerKind nextPrayerKind;
  final Map<PrayerKind, bool> alerts;
  final Map<PrayerKind, int> iqamaOffsets;
  final ValueChanged<PrayerKind> onToggleAlert;

  const MawaqitSolarDial({
    super.key,
    required this.schedule,
    required this.now,
    required this.nextPrayerKind,
    required this.alerts,
    required this.iqamaOffsets,
    required this.onToggleAlert,
  });

  static double _hourDecimal(DateTime dt) =>
      dt.hour + dt.minute / 60.0 + dt.second / 3600.0;

  /// Maps 24-hour clock value to radians (12:00 = top -pi/2, 18:00 = right 0, 24:00 = bottom pi/2, 6:00 = left pi).
  static double hourToAngle(double h) => ((h - 12.0) / 24.0) * 2.0 * pi - pi / 2.0;

  /// Exact intersection point of a ray at [angle] from [center] with a rounded square.
  static Offset pointOnRoundedSquare(
    Offset center,
    double halfSize,
    double cornerR,
    double angle,
  ) {
    final dx = cos(angle);
    final dy = sin(angle);
    final tx = dx.abs() > 1e-6 ? halfSize / dx.abs() : 1e9;
    final ty = dy.abs() > 1e-6 ? halfSize / dy.abs() : 1e9;
    final t = min(tx, ty);
    var px = dx * t;
    var py = dy * t;

    final inner = halfSize - cornerR;
    if (px.abs() > inner && py.abs() > inner) {
      final cx = px.sign * inner;
      final cy = py.sign * inner;
      // Solve exact ray intersection with corner circle (t*dx - cx)^2 + (t*dy - cy)^2 = cornerR^2
      final b = -2.0 * (dx * cx + dy * cy);
      final c = cx * cx + cy * cy - cornerR * cornerR;
      final disc = b * b - 4.0 * c;
      if (disc >= 0) {
        final tCorner = (-b + sqrt(disc)) / 2.0;
        px = dx * tCorner;
        py = dy * tCorner;
      }
    }
    return Offset(center.dx + px, center.dy + py);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final totalW = min(constraints.maxWidth, 358.0);
        final dialSize = totalW;

        return Center(
          child: SizedBox(
            width: dialSize,
            height: dialSize,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Background solar wedges + rounded-square track + ticks + live sun orb
                CustomPaint(
                  size: Size(dialSize, dialSize),
                  painter: _SolarDialPainter(
                    schedule: schedule,
                    now: now,
                    nextPrayerKind: nextPrayerKind,
                  ),
                ),

                // Center Sami3a-Mawaqit Mini Clock Emblem
                Center(
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Sami3aColors.shazamBlue.withValues(alpha: 0.45),
                          blurRadius: 16,
                        ),
                      ],
                    ),
                    child: CustomPaint(
                      painter: _CenterClockEmblemPainter(now: now),
                    ),
                  ),
                ),

                // Floating Frosted Prayer Pills positioned cleanly in their astronomical quadrants
                // Adaptive horizontal offset prevents Duhr & Asr from colliding even at 360px widths
                _buildPrayerPill(
                  kind: PrayerKind.sunrise,
                  left: dialSize * 0.125,
                  top: dialSize * 0.22,
                ),
                _buildPrayerPill(
                  kind: PrayerKind.fajr,
                  left: dialSize * 0.125,
                  top: dialSize * 0.435,
                ),
                _buildPrayerPill(
                  kind: PrayerKind.dhuhr,
                  left: nextPrayerKind == PrayerKind.asr
                      ? dialSize * 0.36
                      : dialSize * 0.415,
                  top: dialSize * 0.165,
                ),
                _buildPrayerPill(
                  kind: PrayerKind.asr,
                  right: dialSize * 0.12,
                  top: dialSize * 0.165,
                ),
                _buildPrayerPill(
                  kind: PrayerKind.maghrib,
                  right: dialSize * 0.12,
                  top: dialSize * 0.40,
                ),
                _buildPrayerPill(
                  kind: PrayerKind.isha,
                  right: dialSize * 0.12,
                  bottom: dialSize * 0.195,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPrayerPill({
    required PrayerKind kind,
    double? left,
    double? right,
    double? top,
    double? bottom,
  }) {
    final isNext = kind == nextPrayerKind;
    final dt = schedule.timeFor(kind);
    final timeStr = PrayerTimesCalculator.formatHm(dt);
    final alertOn = alerts[kind] ?? false;
    final iqama = iqamaOffsets[kind] ?? kind.defaultIqamaMinutes;

    return Positioned(
      left: left,
      right: right,
      top: top,
      bottom: bottom,
      child: AppleTapScale(
        pressedScale: 0.94,
        onTap: () {
          HapticFeedback.selectionClick();
          onToggleAlert(kind);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          padding: isNext
              ? const EdgeInsets.fromLTRB(12, 9, 12, 9)
              : const EdgeInsets.symmetric(horizontal: 10, vertical: 6.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(isNext ? 16 : 12),
            gradient: isNext
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF5D34EC), Color(0xFF0077FF)],
                  )
                : null,
            color: isNext ? null : const Color(0xB818294A),
            border: Border.all(
              color: isNext
                  ? Colors.white.withValues(alpha: 0.45)
                  : Colors.white.withValues(alpha: 0.18),
              width: isNext ? 1.4 : 0.9,
            ),
            boxShadow: isNext
                ? [
                    BoxShadow(
                      color: const Color(0xFF5D34EC).withValues(alpha: 0.48),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: isNext
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          kind.labelFr,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Icon(
                          alertOn
                              ? Icons.notifications_active_rounded
                              : Icons.notifications_off_outlined,
                          color: alertOn ? Sami3aColors.goldSoft : Colors.white60,
                          size: 14,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      timeStr,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        letterSpacing: 0.2,
                      ),
                    ),
                    if (kind.isObligatory)
                      Text(
                        '+$iqama min',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          kind.labelFr,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          timeStr,
                          style: const TextStyle(
                            color: Sami3aColors.shazamCyan,
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      alertOn
                          ? Icons.notifications_none_rounded
                          : Icons.notifications_off_outlined,
                      color: alertOn ? Colors.white : Colors.white38,
                      size: 14,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _SolarDialPainter extends CustomPainter {
  final DailyPrayerSchedule schedule;
  final DateTime now;
  final PrayerKind nextPrayerKind;

  const _SolarDialPainter({
    required this.schedule,
    required this.now,
    required this.nextPrayerKind,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final trackHalf = size.width * 0.395;
    final cornerR = size.width * 0.085;
    final trackRect = Rect.fromCenter(
      center: center,
      width: trackHalf * 2,
      height: trackHalf * 2,
    );
    final rrect = RRect.fromRectAndRadius(trackRect, Radius.circular(cornerR));

    // 1. Dynamic Astronomical Day / Twilight / Night Sky Wedges clipped to rounded square
    canvas.save();
    canvas.clipRRect(rrect);

    // Base night sky
    canvas.drawRect(
      trackRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0A1B3D), Color(0xFF040915)],
        ).createShader(trackRect),
    );

    final fajrA = MawaqitSolarDial.hourToAngle(
      MawaqitSolarDial._hourDecimal(schedule.fajr),
    );
    final sunrA = MawaqitSolarDial.hourToAngle(
      MawaqitSolarDial._hourDecimal(schedule.sunrise),
    );
    final maghA = MawaqitSolarDial.hourToAngle(
      MawaqitSolarDial._hourDecimal(schedule.maghrib),
    );
    final ishaA = MawaqitSolarDial.hourToAngle(
      MawaqitSolarDial._hourDecimal(schedule.isha),
    );

    final bigCircle = Rect.fromCircle(center: center, radius: size.width * 0.72);

    // Dawn twilight sector (Fajr -> Sunrise)
    _drawWedge(
      canvas,
      center,
      bigCircle,
      fajrA,
      _positiveSweep(fajrA, sunrA),
      const Color(0xFF174587).withValues(alpha: 0.78),
    );

    // Luminous Daylight sky sector (Sunrise -> Maghrib)
    final daySweep = _positiveSweep(sunrA, maghA);
    final dayPath = Path()
      ..moveTo(center.dx, center.dy)
      ..arcTo(bigCircle, sunrA, daySweep, false)
      ..close();
    canvas.drawPath(
      dayPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF5D92CC),
            Color(0xFF9EB4CC),
            Color(0xFFD0BEAA),
          ],
          stops: [0.0, 0.58, 1.0],
        ).createShader(trackRect),
    );

    // Dusk twilight sector (Maghrib -> Isha)
    _drawWedge(
      canvas,
      center,
      bigCircle,
      maghA,
      _positiveSweep(maghA, ishaA),
      const Color(0xFF143C78).withValues(alpha: 0.80),
    );

    canvas.restore();

    // 2. Crisp Rounded-Square Track Border
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white.withValues(alpha: 0.28),
    );

    // 3. 72 Outer Radial Perimeter Ticks (every 20 minutes) + Cardinal Hour Labels (12, 18, 24, 6)
    for (int i = 0; i < 72; i++) {
      final h = i / 3.0;
      // Leave room for the 4 cardinal labels (6, 12, 18, 24)
      if ((h - 6).abs() < 0.35 ||
          (h - 12).abs() < 0.35 ||
          (h - 18).abs() < 0.35 ||
          h < 0.35 ||
          (24 - h) < 0.35) {
        continue;
      }
      final angle = MawaqitSolarDial.hourToAngle(h);
      final isHour = i % 3 == 0;
      final pInner = MawaqitSolarDial.pointOnRoundedSquare(
        center,
        trackHalf + 6,
        cornerR + 6,
        angle,
      );
      final pOuter = MawaqitSolarDial.pointOnRoundedSquare(
        center,
        trackHalf + (isHour ? 17 : 12),
        cornerR + (isHour ? 17 : 12),
        angle,
      );
      canvas.drawLine(
        pInner,
        pOuter,
        Paint()
          ..color = isHour
              ? Colors.white.withValues(alpha: 0.82)
              : Colors.white.withValues(alpha: 0.38)
          ..strokeWidth = isHour ? 2.1 : 1.2
          ..strokeCap = StrokeCap.round,
      );
    }

    // 4 Cardinal Numbers (12, 18, 24, 6)
    const labels = [
      (12.0, '12'),
      (18.0, '18'),
      (24.0, '24'),
      (6.0, '6'),
    ];
    for (final l in labels) {
      final angle = MawaqitSolarDial.hourToAngle(l.$1);
      final pos = MawaqitSolarDial.pointOnRoundedSquare(
        center,
        trackHalf + 14,
        cornerR + 14,
        angle,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: l.$2,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
    }

    // 4. Small Glowing Perimeter Anchor Dots for each Prayer
    for (final k in PrayerKind.values) {
      final h = MawaqitSolarDial._hourDecimal(schedule.timeFor(k));
      final angle = MawaqitSolarDial.hourToAngle(h);
      final pt = MawaqitSolarDial.pointOnRoundedSquare(
        center,
        trackHalf,
        cornerR,
        angle,
      );
      final isNext = k == nextPrayerKind;
      canvas.drawCircle(
        pt,
        isNext ? 5.2 : 3.6,
        Paint()..color = isNext ? Sami3aColors.goldSoft : Colors.white,
      );
    }

    // 5. Glowing Current-Time Sun / Orb Marker along the 24h perimeter!
    final nowH = MawaqitSolarDial._hourDecimal(now);
    final nowAngle = MawaqitSolarDial.hourToAngle(nowH);
    final nowPt = MawaqitSolarDial.pointOnRoundedSquare(
      center,
      trackHalf,
      cornerR,
      nowAngle,
    );
    canvas.drawCircle(
      nowPt,
      14,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawCircle(nowPt, 7.5, Paint()..color = Colors.white);
  }

  double _positiveSweep(double start, double end) {
    var diff = (end - start) % (2 * pi);
    if (diff < 0) diff += 2 * pi;
    return diff;
  }

  void _drawWedge(
    Canvas canvas,
    Offset center,
    Rect bounds,
    double start,
    double sweep,
    Color color,
  ) {
    final p = Path()
      ..moveTo(center.dx, center.dy)
      ..arcTo(bounds, start, sweep, false)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _SolarDialPainter old) =>
      old.now.minute != now.minute ||
      old.nextPrayerKind != nextPrayerKind ||
      old.schedule.date != schedule.date;
}

class _CenterClockEmblemPainter extends CustomPainter {
  final DateTime now;
  const _CenterClockEmblemPainter({required this.now});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.38;

    // Subtle 8-point star outline
    final starPath = Path();
    for (int i = 0; i < 16; i++) {
      final rad = (i * pi / 8) - pi / 2;
      final dist = i.isEven ? r : r * 0.76;
      final x = c.dx + dist * cos(rad);
      final y = c.dy + dist * sin(rad);
      if (i == 0) {
        starPath.moveTo(x, y);
      } else {
        starPath.lineTo(x, y);
      }
    }
    starPath.close();
    canvas.drawPath(
      starPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFF5D34EC).withValues(alpha: 0.32),
    );

    // Live clock hands inside central emblem
    final hAngle = ((now.hour % 12 + now.minute / 60.0) / 12.0) * 2 * pi - pi / 2;
    final mAngle = (now.minute / 60.0) * 2 * pi - pi / 2;

    canvas.drawLine(
      c,
      Offset(c.dx + r * 0.52 * cos(hAngle), c.dy + r * 0.52 * sin(hAngle)),
      Paint()
        ..color = const Color(0xFF4321B8)
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      c,
      Offset(c.dx + r * 0.74 * cos(mAngle), c.dy + r * 0.74 * sin(mAngle)),
      Paint()
        ..color = Sami3aColors.shazamBlue
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(c, 2.5, Paint()..color = const Color(0xFF4321B8));
  }

  @override
  bool shouldRepaint(covariant _CenterClockEmblemPainter old) =>
      old.now.minute != now.minute;
}
