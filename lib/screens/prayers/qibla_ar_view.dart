import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/audio_player_controller.dart';
import '../../services/location_and_mosque_service.dart';
import '../../services/prayer_times_calculator.dart';
import '../../services/qibla_sensors.dart';
import '../../theme/sami3a_theme.dart';

/// Mawaqit-inspired Qibla Compass + Full Live Camera Augmented Reality (AR) Qibla Finder!
///
/// - Mode Boussole: Sleek circular dark glass compass with rotating N/E/S/W dial,
///   isometric gold-trimmed Kaaba badge orbiting the Qibla azimuth, center pointer needle,
///   emerald lock halo + haptic feedback within ±4°.
/// - Mode Réalité Augmentée (AR): Live rear camera stream (with 3D Starry Horizon fallback)
///   + real-time perspective-projected floating 3D Kaaba beacon, golden sky light beam,
///   distance & azimuth HUD, and directional turn arrows when facing away from Mecca.
class QiblaArView extends StatefulWidget {
  final VoidCallback onTapLocation;
  const QiblaArView({super.key, required this.onTapLocation});

  @override
  State<QiblaArView> createState() => _QiblaArViewState();
}

class _QiblaArViewState extends State<QiblaArView>
    with SingleTickerProviderStateMixin {
  final PrayerSpaceController _ctrl = PrayerSpaceController.instance;
  late final QiblaSensorController _sensors;
  late final AnimationController _pulseCtrl;
  StreamSubscription<QiblaOrientationSample>? _sub;

  bool _isArMode = false;
  bool _cameraReady = false;
  String? _cameraFallbackNote;
  bool _sensorPermissionGranted = false;

  // Live hardware orientation or interactive preview heading
  bool _hasHardwareCompass = false;
  double _headingDeg = 0.0;
  double _pitchDeg = 82.0; // ~82° = upright handheld camera toward horizon
  bool _wasAligned = false;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _sensors = createQiblaSensorController();
    _sub = _sensors.stream.listen(_onOrientation);
    if (!_sensors.needsExplicitPermission) {
      _sensors.start();
    }
  }

  void _onOrientation(QiblaOrientationSample sample) {
    if (!mounted) return;
    final aligned = _deltaToQibla(sample.headingDeg).abs() <= 4.5;
    if (aligned && !_wasAligned) {
      HapticFeedback.heavyImpact();
    }
    _wasAligned = aligned;
    setState(() {
      _hasHardwareCompass = sample.isHardwareLive;
      _headingDeg = sample.headingDeg;
      _pitchDeg = sample.pitchDeg;
    });
  }

  /// Shortest signed angular delta (-180..+180) from current heading to Qibla.
  /// Positive = turn RIGHT (clockwise); Negative = turn LEFT (counter-clockwise).
  double _deltaToQibla(double heading) {
    var d = (_ctrl.qiblaBearing - heading) % 360.0;
    if (d > 180.0) d -= 360.0;
    if (d < -180.0) d += 360.0;
    return d;
  }

  Future<void> _activateCompassPermission() async {
    HapticFeedback.selectionClick();
    final ok = await _sensors.requestSensorPermission();
    if (!mounted) return;
    setState(() => _sensorPermissionGranted = ok);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Capteur non autorisé — glissez le cadran avec le doigt pour orienter manuellement.',
          ),
        ),
      );
    }
  }

  Future<void> _switchMode(bool ar) async {
    HapticFeedback.selectionClick();
    if (ar && _sensors.needsExplicitPermission && !_sensorPermissionGranted) {
      await _sensors.requestSensorPermission();
    }
    if (!mounted) return;
    setState(() {
      _isArMode = ar;
      if (ar) {
        _cameraReady = false;
        _cameraFallbackNote = null;
        // On desktop preview without sensors, start slightly off-center so user can pan or lock!
        if (!_hasHardwareCompass) {
          _headingDeg = (_ctrl.qiblaBearing - 14.0 + 360.0) % 360.0;
        }
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _sensors.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_ctrl, AudioPlayerController.instance]),
      builder: (context, _) {
        final qibla = _ctrl.qiblaBearing;
        final distKm = _ctrl.distanceToKaabaKm.round();
        final cardinal = PrayerTimesCalculator.cardinalFr(qibla);
        final delta = _deltaToQibla(_headingDeg);
        final isAligned = delta.abs() <= 5.0;
        final bottomGap = AudioPlayerController.instance.hasTrack
            ? (AudioPlayerController.instance.isLiveRadio ? 156.0 : 196.0)
            : 96.0;

        return Column(
          children: [
            // Location header matching Mawaqit "Actuellement situé à 📍 Metz, France"
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 6),
              child: Column(
                children: [
                  const Text(
                    'Actuellement situé à',
                    style: TextStyle(color: Colors.white60, fontSize: 12.5),
                  ),
                  const SizedBox(height: 3),
                  GestureDetector(
                    onTap: widget.onTapLocation,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.location_on_rounded,
                            color: Colors.white, size: 18),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            _ctrl.cityLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.keyboard_arrow_down_rounded,
                            color: Colors.white60, size: 18),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Kaaba · ${qibla.round()}° $cardinal · ${_formatKm(distKm)} km',
                    style: const TextStyle(
                      color: Sami3aColors.goldSoft,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),

            // Segmented Switch: Boussole | Réalité Augmentée (AR)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: Colors.white.withValues(alpha: 0.08),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _SegmentBtn(
                        icon: Icons.explore_rounded,
                        label: 'Boussole',
                        selected: !_isArMode,
                        onTap: () => _switchMode(false),
                      ),
                    ),
                    Expanded(
                      child: _SegmentBtn(
                        icon: Icons.view_in_ar_rounded,
                        label: 'Réalité Augmentée',
                        selected: _isArMode,
                        accent: Sami3aColors.emerald,
                        onTap: () => _switchMode(true),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (_sensors.needsExplicitPermission &&
                !_hasHardwareCompass &&
                !_sensorPermissionGranted)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Sami3aColors.shazamBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _activateCompassPermission,
                  icon: const Icon(Icons.compass_calibration_rounded, size: 18),
                  label: const Text(
                    'Activer la boussole iPhone',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
              ),

            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: _isArMode
                    ? _buildArCameraExperience(qibla, distKm, cardinal, delta, isAligned)
                    : _buildMawaqitCompassExperience(qibla, delta, isAligned),
              ),
            ),
            SizedBox(height: bottomGap),
          ],
        );
      },
    );
  }

  String _formatKm(int km) {
    final s = '$km';
    if (s.length <= 3) return s;
    return '${s.substring(0, s.length - 3)} ${s.substring(s.length - 3)}';
  }

  /// Mawaqit-inspired sleek circular compass with orbiting Kaaba icon & alignment lock.
  Widget _buildMawaqitCompassExperience(
    double qibla,
    double delta,
    bool isAligned,
  ) {
    return LayoutBuilder(
      key: const ValueKey('compass_mode'),
      builder: (context, constraints) {
        final availH = constraints.maxHeight;
        final compassOuter = (availH - 98).clamp(138.0, 254.0);
        final dialSize = compassOuter * 0.88;
        final kaabaOrbit = dialSize * 0.49;
        final kaabaBadge = (compassOuter * 0.165).clamp(32.0, 42.0);
        final compact = availH < 320;

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragUpdate: _hasHardwareCompass
              ? null
              : (d) {
                  setState(() {
                    _headingDeg = (_headingDeg - d.delta.dx * 0.65) % 360.0;
                    if (_headingDeg < 0) _headingDeg += 360.0;
                  });
                },
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: compact ? 2 : 6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Live Alignment Status Pill
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: EdgeInsets.symmetric(
                        horizontal: 13, vertical: compact ? 4 : 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: isAligned
                          ? Sami3aColors.emerald.withValues(alpha: 0.22)
                          : Colors.white.withValues(alpha: 0.08),
                      border: Border.all(
                        color: isAligned
                            ? Sami3aColors.emerald
                            : Colors.white.withValues(alpha: 0.14),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isAligned
                              ? Icons.verified_rounded
                              : (delta > 0
                                  ? Icons.turn_right_rounded
                                  : Icons.turn_left_rounded),
                          size: 15,
                          color: isAligned ? Sami3aColors.emerald : Sami3aColors.shazamCyan,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isAligned
                              ? 'Vous faites face à la Qibla ✓'
                              : (delta > 0
                                  ? 'Tournez à droite de ${delta.round()}°'
                                  : 'Tournez à gauche de ${delta.abs().round()}°'),
                          style: TextStyle(
                            color: isAligned ? Sami3aColors.emerald : Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: compact ? 6 : 12),

                  // Main Circular Mawaqit-style Compass (auto-scales smoothly for compact screens!)
                  SizedBox(
                    width: compassOuter,
                    height: compassOuter,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned(
                          top: 0,
                          child: Container(
                            width: 4,
                            height: 11,
                            decoration: BoxDecoration(
                              color: isAligned
                                  ? Sami3aColors.emerald
                                  : Sami3aColors.shazamCyan,
                              borderRadius: BorderRadius.circular(3),
                              boxShadow: [
                                BoxShadow(
                                  color: (isAligned
                                          ? Sami3aColors.emerald
                                          : Sami3aColors.shazamCyan)
                                      .withValues(alpha: 0.8),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                          ),
                        ),

                        Transform.rotate(
                          angle: -_headingDeg * pi / 180.0,
                          child: SizedBox(
                            width: dialSize,
                            height: dialSize,
                            child: Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.center,
                              children: [
                                CustomPaint(
                                  size: Size(dialSize, dialSize),
                                  painter: _MawaqitCompassPainter(
                                    qiblaDeg: qibla,
                                    isAligned: isAligned,
                                  ),
                                ),
                                Transform.translate(
                                  offset: Offset(
                                    kaabaOrbit * sin(qibla * pi / 180.0),
                                    -kaabaOrbit * cos(qibla * pi / 180.0),
                                  ),
                                  child: Transform.rotate(
                                    angle: _headingDeg * pi / 180.0,
                                    child: Container(
                                      width: kaabaBadge,
                                      height: kaabaBadge,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: const Color(0xFF151926),
                                        border: Border.all(
                                          color: isAligned
                                              ? Sami3aColors.emerald
                                              : Sami3aColors.gold,
                                          width: isAligned ? 2.2 : 1.6,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: (isAligned
                                                    ? Sami3aColors.emerald
                                                    : Sami3aColors.gold)
                                                .withValues(alpha: 0.45),
                                            blurRadius: 12,
                                          ),
                                        ],
                                      ),
                                      child: Center(
                                        child: CustomPaint(
                                          size: Size(kaabaBadge * 0.52, kaabaBadge * 0.52),
                                          painter: const _KaabaIconPainter(),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        Transform.rotate(
                          angle: delta * pi / 180.0,
                          child: CustomPaint(
                            size: Size(dialSize * 0.34, dialSize * 0.34),
                            painter: _CompassNeedlePainter(isAligned: isAligned),
                          ),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: compact ? 6 : 10),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _hasHardwareCompass
                            ? Icons.sensors_rounded
                            : Icons.touch_app_rounded,
                        size: 14,
                        color: _hasHardwareCompass
                            ? Sami3aColors.emerald
                            : Colors.white54,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          _hasHardwareCompass
                              ? 'Boussole active · Cap ${_headingDeg.round()}°'
                              : 'Glissez pour orienter · Cap ${_headingDeg.round()}°',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white54, fontSize: 11.2),
                        ),
                      ),
                      if (!_hasHardwareCompass) ...[
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.heavyImpact();
                            setState(() => _headingDeg = qibla);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: Sami3aColors.shazamBlue.withValues(alpha: 0.28),
                              border: Border.all(
                                  color: Sami3aColors.shazamCyan.withValues(alpha: 0.5)),
                            ),
                            child: const Text(
                              'Aligner',
                              style: TextStyle(
                                color: Sami3aColors.shazamCyan,
                                fontWeight: FontWeight.w800,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Full Augmented Reality (AR) Live Camera Qibla Finder with 3D floating Kaaba + light beam!
  Widget _buildArCameraExperience(
    double qibla,
    int distKm,
    String cardinal,
    double delta,
    bool isAligned,
  ) {
    return Padding(
      key: const ValueKey('ar_mode'),
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;
            // Camera horizontal FOV ~68° (±34° from center)
            const halfFov = 34.0;
            final inView = delta.abs() <= halfFov + 10.0;
            final normX = (delta / halfFov).clamp(-1.35, 1.35);
            final kaabaX = (w / 2) + normX * (w * 0.44);
            // Vertical pitch projection (~82° upright = horizon center)
            final pitchOffset = ((_pitchDeg - 82.0) / 45.0).clamp(-0.35, 0.35);
            final kaabaY = (h * 0.44) + pitchOffset * h * 0.35;

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragUpdate: _hasHardwareCompass
                  ? null
                  : (d) {
                      setState(() {
                        _headingDeg = (_headingDeg - d.delta.dx * 0.42) % 360.0;
                        if (_headingDeg < 0) _headingDeg += 360.0;
                      });
                    },
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF040914),
                  border: Border.all(
                    color: isAligned
                        ? Sami3aColors.emerald.withValues(alpha: 0.75)
                        : Colors.white.withValues(alpha: 0.16),
                    width: isAligned ? 2.0 : 1.0,
                  ),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // 1. Real live rear camera feed (WebRTC getUserMedia)
                    buildArCameraFeed(
                      onCameraReady: () {
                        if (mounted) setState(() => _cameraReady = true);
                      },
                      onCameraUnavailable: (msg) {
                        if (mounted) {
                          setState(() {
                            _cameraReady = false;
                            _cameraFallbackNote = msg;
                          });
                        }
                      },
                    ),

                    // 2. Immersive 3D Starry Night Horizon AR Backdrop when camera isn't streaming
                    if (!_cameraReady)
                      CustomPaint(
                        painter: _ArStarryHorizonPainter(
                          headingDeg: _headingDeg,
                          qiblaDeg: qibla,
                        ),
                      ),

                    // 3. Subtle AR horizon reticle + top compass ribbon tape
                    CustomPaint(
                      painter: _ArHudOverlayPainter(
                        headingDeg: _headingDeg,
                        qiblaDeg: qibla,
                        isAligned: isAligned,
                      ),
                    ),

                    // 4. Floating 3D Luminous Kaaba Beacon + Golden Sky Beam in world space!
                    if (inView)
                      AnimatedBuilder(
                        animation: _pulseCtrl,
                        builder: (_, _) {
                          final pulse = Curves.easeInOut.transform(_pulseCtrl.value);
                          return Positioned(
                            left: kaabaX - 74,
                            top: kaabaY - 101,
                            width: 148,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Vertical golden sky beam rising above the Kaaba
                                Container(
                                  width: isAligned ? 5 : 3,
                                  height: 62,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.transparent,
                                        (isAligned
                                                ? Sami3aColors.emerald
                                                : Sami3aColors.gold)
                                            .withValues(alpha: 0.75),
                                      ],
                                    ),
                                  ),
                                ),
                                // Glowing floating 3D Kaaba AR emblem
                                Transform.translate(
                                  offset: Offset(0, -pulse * 6),
                                  child: Container(
                                    width: 78,
                                    height: 78,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        colors: [
                                          (isAligned
                                                  ? Sami3aColors.emerald
                                                  : Sami3aColors.gold)
                                              .withValues(alpha: 0.36 + pulse * 0.14),
                                          const Color(0xCC060D21),
                                        ],
                                      ),
                                      border: Border.all(
                                        color: isAligned
                                            ? Sami3aColors.emerald
                                            : Sami3aColors.gold,
                                        width: isAligned ? 2.8 : 2.0,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: (isAligned
                                                  ? Sami3aColors.emerald
                                                  : Sami3aColors.gold)
                                              .withValues(alpha: 0.55),
                                          blurRadius: 26,
                                          spreadRadius: 2,
                                        ),
                                      ],
                                    ),
                                    child: const Center(
                                      child: CustomPaint(
                                        size: Size(42, 42),
                                        painter: _KaabaIconPainter(),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                // Floating AR world-space distance & direction badge
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 11, vertical: 5),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    color: Colors.black.withValues(alpha: 0.72),
                                    border: Border.all(
                                      color: isAligned
                                          ? Sami3aColors.emerald
                                          : Sami3aColors.gold.withValues(alpha: 0.65),
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        isAligned ? 'LA QIBLA ✓' : 'KAABA · LA MECQUE',
                                        style: TextStyle(
                                          color: isAligned
                                              ? Sami3aColors.emerald
                                              : Sami3aColors.goldSoft,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0.8,
                                        ),
                                      ),
                                      Text(
                                        '${_formatKm(distKm)} km · ${qibla.round()}° $cardinal',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),

                    // 5. Left / Right Guidance Chevron Pill when Kaaba is outside FOV
                    if (!inView)
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22),
                            color: Colors.black.withValues(alpha: 0.74),
                            border: Border.all(
                              color: Sami3aColors.shazamCyan.withValues(alpha: 0.55),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (delta < 0) ...[
                                const Icon(Icons.chevron_left_rounded,
                                    color: Sami3aColors.shazamCyan, size: 26),
                                const SizedBox(width: 4),
                              ],
                              Text(
                                delta < 0
                                    ? 'Tournez à gauche · ${delta.abs().round()}°'
                                    : 'Tournez à droite · ${delta.round()}°',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                              if (delta > 0) ...[
                                const SizedBox(width: 4),
                                const Icon(Icons.chevron_right_rounded,
                                    color: Sami3aColors.shazamCyan, size: 26),
                              ],
                            ],
                          ),
                        ),
                      ),

                    // 6. Top-left AR LIVE badge
                    Positioned(
                      left: 12,
                      top: 44,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: Colors.black.withValues(alpha: 0.60),
                          border: Border.all(
                            color: (_cameraReady
                                    ? Sami3aColors.emerald
                                    : Sami3aColors.shazamCyan)
                                .withValues(alpha: 0.6),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _cameraReady
                                    ? Sami3aColors.emerald
                                    : Sami3aColors.shazamCyan,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _cameraReady ? 'AR CAMÉRA LIVE' : 'AR HORIZON 3D',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.7,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // 7. Bottom AR status & quick-center strip
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: Colors.black.withValues(alpha: 0.66),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.14)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                isAligned
                                    ? 'Alignement parfait avec la Kaaba · Cap ${_headingDeg.round()}°'
                                    : (_cameraFallbackNote ??
                                        'Dirigez le téléphone vers l\'horizon · Cap ${_headingDeg.round()}°'),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isAligned
                                      ? Sami3aColors.emerald
                                      : Colors.white70,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (!_hasHardwareCompass) ...[
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () {
                                  HapticFeedback.heavyImpact();
                                  setState(() => _headingDeg = qibla);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    color: Sami3aColors.shazamBlue,
                                  ),
                                  child: const Text(
                                    'Centrer',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SegmentBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _SegmentBtn({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.accent = Sami3aColors.shazamBlue,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: selected ? accent.withValues(alpha: 0.28) : Colors.transparent,
          border: Border.all(
            color: selected ? accent.withValues(alpha: 0.7) : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: selected ? Colors.white : Colors.white54),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? Colors.white : Colors.white54,
                  fontSize: 12.2,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mawaqit-style dark circular compass dial with subtle ticks & cardinal letters (N, E, S, O).
class _MawaqitCompassPainter extends CustomPainter {
  final double qiblaDeg;
  final bool isAligned;

  const _MawaqitCompassPainter({
    required this.qiblaDeg,
    required this.isAligned,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2;

    // Outer subtle bezel ring
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF1F2B47),
            const Color(0xFF10182C),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );
    canvas.drawCircle(
      center,
      r - 1.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..color = isAligned
            ? Sami3aColors.emerald.withValues(alpha: 0.7)
            : Colors.white.withValues(alpha: 0.16),
    );

    // 36 fine degree ticks around perimeter
    for (int i = 0; i < 36; i++) {
      final deg = i * 10.0;
      final rad = (deg - 90.0) * pi / 180.0;
      final isMajor = i % 9 == 0;
      final inner = r - (isMajor ? 16 : 11);
      final outer = r - 6;
      canvas.drawLine(
        Offset(center.dx + inner * cos(rad), center.dy + inner * sin(rad)),
        Offset(center.dx + outer * cos(rad), center.dy + outer * sin(rad)),
        Paint()
          ..color = isMajor ? Colors.white60 : Colors.white24
          ..strokeWidth = isMajor ? 2.0 : 1.2
          ..strokeCap = StrokeCap.round,
      );
    }

    // Subtle Qibla radial guide line from center to Kaaba rim
    final qRad = (qiblaDeg - 90.0) * pi / 180.0;
    canvas.drawLine(
      center,
      Offset(center.dx + (r - 12) * cos(qRad), center.dy + (r - 12) * sin(qRad)),
      Paint()
        ..color = (isAligned ? Sami3aColors.emerald : Sami3aColors.gold)
            .withValues(alpha: 0.28)
        ..strokeWidth = 1.6,
    );

    // Cardinal labels N, E, S, O
    const cardinals = [
      (0.0, 'N', Sami3aColors.coral),
      (90.0, 'E', Colors.white70),
      (180.0, 'S', Colors.white70),
      (270.0, 'O', Colors.white70),
    ];
    for (final c in cardinals) {
      final rad = (c.$1 - 90.0) * pi / 180.0;
      final pos = Offset(
        center.dx + (r - 30) * cos(rad),
        center.dy + (r - 30) * sin(rad),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: c.$2,
          style: TextStyle(
            color: c.$3,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _MawaqitCompassPainter old) =>
      old.qiblaDeg != qiblaDeg || old.isAligned != isAligned;
}

class _CompassNeedlePainter extends CustomPainter {
  final bool isAligned;
  const _CompassNeedlePainter({required this.isAligned});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    // Forward tip (toward Qibla)
    final tip = Path()
      ..moveTo(cx, cy - size.height * 0.44)
      ..lineTo(cx + 10, cy)
      ..lineTo(cx - 10, cy)
      ..close();
    canvas.drawPath(
      tip,
      Paint()..color = isAligned ? Sami3aColors.emerald : Colors.white,
    );

    // Rear counterweight
    final tail = Path()
      ..moveTo(cx, cy + size.height * 0.34)
      ..lineTo(cx + 9, cy)
      ..lineTo(cx - 9, cy)
      ..close();
    canvas.drawPath(
      tail,
      Paint()..color = Colors.white.withValues(alpha: 0.24),
    );

    canvas.drawCircle(
      Offset(cx, cy),
      5.5,
      Paint()..color = const Color(0xFF0A1429),
    );
    canvas.drawCircle(
      Offset(cx, cy),
      3.0,
      Paint()..color = isAligned ? Sami3aColors.emerald : Sami3aColors.gold,
    );
  }

  @override
  bool shouldRepaint(covariant _CompassNeedlePainter old) =>
      old.isAligned != isAligned;
}

/// Crisp vector 3D Isometric Kaaba cube with golden Kiswah band (Hizam).
class _KaabaIconPainter extends CustomPainter {
  const _KaabaIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;

    // Top roof face
    final top = Path()
      ..moveTo(cx, h * 0.10)
      ..lineTo(w * 0.88, h * 0.30)
      ..lineTo(cx, h * 0.48)
      ..lineTo(w * 0.12, h * 0.30)
      ..close();
    canvas.drawPath(top, Paint()..color = const Color(0xFF282C38));

    // Left dark onyx face
    final left = Path()
      ..moveTo(w * 0.12, h * 0.30)
      ..lineTo(cx, h * 0.48)
      ..lineTo(cx, h * 0.90)
      ..lineTo(w * 0.12, h * 0.72)
      ..close();
    canvas.drawPath(left, Paint()..color = const Color(0xFF0E1017));

    // Right deeper face
    final right = Path()
      ..moveTo(w * 0.88, h * 0.30)
      ..lineTo(cx, h * 0.48)
      ..lineTo(cx, h * 0.90)
      ..lineTo(w * 0.88, h * 0.72)
      ..close();
    canvas.drawPath(right, Paint()..color = const Color(0xFF1A1E29));

    // Golden Kiswah Hizam band across left & right faces
    final bandL = Path()
      ..moveTo(w * 0.12, h * 0.42)
      ..lineTo(cx, h * 0.60)
      ..lineTo(cx, h * 0.68)
      ..lineTo(w * 0.12, h * 0.50)
      ..close();
    final bandR = Path()
      ..moveTo(w * 0.88, h * 0.42)
      ..lineTo(cx, h * 0.60)
      ..lineTo(cx, h * 0.68)
      ..lineTo(w * 0.88, h * 0.50)
      ..close();
    final goldPaint = Paint()..color = const Color(0xFFF5C96B);
    canvas.drawPath(bandL, goldPaint);
    canvas.drawPath(bandR, goldPaint);

    // Subtle golden outline edge
    canvas.drawLine(
      Offset(cx, h * 0.48),
      Offset(cx, h * 0.90),
      Paint()
        ..color = Colors.white24
        ..strokeWidth = 0.8,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// AR Starry Horizon 3D simulator backdrop (when live camera stream is unavailable/desktop).
class _ArStarryHorizonPainter extends CustomPainter {
  final double headingDeg;
  final double qiblaDeg;
  const _ArStarryHorizonPainter({
    required this.headingDeg,
    required this.qiblaDeg,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Deep twilight-to-midnight sky + ground horizon gradient
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF061638),
            Color(0xFF0B2554),
            Color(0xFF102447),
            Color(0xFF050A18),
          ],
          stops: [0.0, 0.52, 0.62, 1.0],
        ).createShader(rect),
    );

    // Deterministic parallax starfield scrolling smoothly with headingDeg
    final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.55);
    for (int i = 0; i < 42; i++) {
      final baseDeg = (i * 37.3) % 360.0;
      var dx = (baseDeg - headingDeg) % 360.0;
      if (dx > 180) dx -= 360;
      if (dx < -180) dx += 360;
      if (dx.abs() > 45) continue;
      final sx = size.width * 0.5 + (dx / 38.0) * size.width * 0.5;
      final sy = size.height * (0.12 + ((i * 19) % 40) / 100.0);
      canvas.drawCircle(Offset(sx, sy), (i % 3 == 0) ? 1.8 : 1.1, starPaint);
    }

    // Subtle 3D AR ground perspective grid below horizon
    final horizonY = size.height * 0.60;
    final gridPaint = Paint()
      ..color = Sami3aColors.shazamCyan.withValues(alpha: 0.14)
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(0, horizonY), Offset(size.width, horizonY), gridPaint);
    for (int i = 1; i <= 4; i++) {
      final y = horizonY + (size.height - horizonY) * (i * i / 16.0);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    final shift = ((headingDeg % 30.0) / 30.0) * 60.0;
    for (int i = -4; i <= 8; i++) {
      final topX = size.width * 0.5 + (i * 34.0) - shift * 0.5;
      final botX = size.width * 0.5 + (i * 110.0) - shift * 1.6;
      canvas.drawLine(
        Offset(topX, horizonY),
        Offset(botX, size.height),
        gridPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ArStarryHorizonPainter old) =>
      old.headingDeg != headingDeg || old.qiblaDeg != qiblaDeg;
}

/// Top AR Compass Ribbon Tape + Center Reticle Crosshair.
class _ArHudOverlayPainter extends CustomPainter {
  final double headingDeg;
  final double qiblaDeg;
  final bool isAligned;
  const _ArHudOverlayPainter({
    required this.headingDeg,
    required this.qiblaDeg,
    required this.isAligned,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Top translucent compass tape bar
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, 36),
      Paint()..color = Colors.black.withValues(alpha: 0.48),
    );

    const spanDeg = 76.0;
    final pxPerDeg = size.width / spanDeg;
    final startDeg = (headingDeg - spanDeg / 2).floor();
    final endDeg = (headingDeg + spanDeg / 2).ceil();

    for (int d = startDeg; d <= endDeg; d++) {
      final norm = ((d % 360) + 360) % 360;
      if (norm % 5 != 0) continue;
      final x = (size.width / 2) + (d - headingDeg) * pxPerDeg;
      final isCard = norm % 45 == 0;
      canvas.drawLine(
        Offset(x, isCard ? 22 : 27),
        Offset(x, 34),
        Paint()
          ..color = isCard ? Colors.white70 : Colors.white30
          ..strokeWidth = isCard ? 1.6 : 1.0,
      );
      if (isCard) {
        final label = PrayerTimesCalculator.cardinalFr(norm.toDouble());
        final tp = TextPainter(
          text: TextSpan(
            text: label,
            style: TextStyle(
              color: label == 'N' ? Sami3aColors.coral : Colors.white70,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(x - tp.width / 2, 6));
      }
    }

    // Center heading caret on tape
    canvas.drawLine(
      Offset(size.width / 2, 0),
      Offset(size.width / 2, 36),
      Paint()
        ..color = isAligned ? Sami3aColors.emerald : Sami3aColors.shazamCyan
        ..strokeWidth = 2.0,
    );

    // Center AR aiming crosshair ring
    final center = Offset(size.width / 2, size.height * 0.44);
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = isAligned ? 2.2 : 1.2
      ..color = (isAligned ? Sami3aColors.emerald : Colors.white)
          .withValues(alpha: isAligned ? 0.85 : 0.25);
    canvas.drawCircle(center, 46, ringPaint);
  }

  @override
  bool shouldRepaint(covariant _ArHudOverlayPainter old) =>
      old.headingDeg != headingDeg ||
      old.qiblaDeg != qiblaDeg ||
      old.isAligned != isAligned;
}
