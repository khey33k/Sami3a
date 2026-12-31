import 'dart:async';
import 'package:flutter/widgets.dart';
import 'qibla_sensors.dart';

class _StubQiblaSensorController implements QiblaSensorController {
  final StreamController<QiblaOrientationSample> _ctrl =
      StreamController<QiblaOrientationSample>.broadcast();

  @override
  Stream<QiblaOrientationSample> get stream => _ctrl.stream;

  @override
  bool get needsExplicitPermission => false;

  @override
  Future<bool> requestSensorPermission() async => false;

  @override
  void start() {}

  @override
  void dispose() => _ctrl.close();
}

QiblaSensorController createQiblaSensorController() => _StubQiblaSensorController();

Widget buildArCameraFeed({
  required VoidCallback onCameraReady,
  required ValueChanged<String> onCameraUnavailable,
}) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    onCameraUnavailable('Mode Horizon AR 3D interactif actif.');
  });
  return const SizedBox.shrink();
}
