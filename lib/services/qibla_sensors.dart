import 'package:flutter/widgets.dart';
import 'qibla_sensors_stub.dart'
    if (dart.library.js_interop) 'qibla_sensors_web.dart' as impl;

/// Real-time 3D compass + pitch orientation reading from device sensors.
class QiblaOrientationSample {
  /// Compass heading in degrees clockwise from magnetic/true North (0..360).
  final double headingDeg;

  /// Vertical tilt angle in degrees (90 = holding phone upright facing horizon, 0 = flat).
  final double pitchDeg;

  /// True once real hardware orientation readings have arrived.
  final bool isHardwareLive;

  const QiblaOrientationSample({
    required this.headingDeg,
    required this.pitchDeg,
    required this.isHardwareLive,
  });
}

abstract class QiblaSensorController {
  Stream<QiblaOrientationSample> get stream;
  bool get needsExplicitPermission;
  Future<bool> requestSensorPermission();
  void start();
  void dispose();
}

QiblaSensorController createQiblaSensorController() =>
    impl.createQiblaSensorController();

/// Live rear-camera view widget for AR Qibla mode (real WebRTC getUserMedia on Web,
/// graceful callback when unavailable or permission denied).
Widget buildArCameraFeed({
  required VoidCallback onCameraReady,
  required ValueChanged<String> onCameraUnavailable,
}) =>
    impl.buildArCameraFeed(
      onCameraReady: onCameraReady,
      onCameraUnavailable: onCameraUnavailable,
    );
