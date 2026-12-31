import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math';
import 'dart:ui_web' as ui_web;
import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;
import 'qibla_sensors.dart';

class _WebQiblaSensorController implements QiblaSensorController {
  final StreamController<QiblaOrientationSample> _controller =
      StreamController<QiblaOrientationSample>.broadcast();

  JSFunction? _absListener;
  JSFunction? _relListener;
  bool _started = false;
  bool _receivedAbsolute = false;
  double? _smoothSin;
  double? _smoothCos;
  double _smoothPitch = 78.0;

  @override
  Stream<QiblaOrientationSample> get stream => _controller.stream;

  @override
  bool get needsExplicitPermission {
    try {
      final ctor = web.window.getProperty('DeviceOrientationEvent'.toJS);
      if (ctor == null || ctor.isUndefinedOrNull) return false;
      final req = (ctor as JSObject).getProperty('requestPermission'.toJS);
      return req != null && !req.isUndefinedOrNull;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> requestSensorPermission() async {
    try {
      final ctor = web.window.getProperty('DeviceOrientationEvent'.toJS);
      if (ctor != null && !ctor.isUndefinedOrNull) {
        final obj = ctor as JSObject;
        final req = obj.getProperty('requestPermission'.toJS);
        if (req != null && !req.isUndefinedOrNull) {
          final promise = obj.callMethod<JSPromise<JSString>>('requestPermission'.toJS);
          final res = (await promise.toDart).toDart;
          if (res != 'granted') return false;
        }
      }
      start();
      return true;
    } catch (_) {
      return false;
    }
  }

  void _handleEvent(web.Event rawEvent, {required bool fromAbsolute}) {
    if (!fromAbsolute && _receivedAbsolute) return;
    final ev = rawEvent as JSObject;

    double? heading;
    // 1. iOS Safari provides direct clockwise true/magnetic compass heading
    final webkitProp = ev.getProperty('webkitCompassHeading'.toJS);
    if (webkitProp != null && !webkitProp.isUndefinedOrNull) {
      final v = (webkitProp as JSNumber).toDartDouble;
      if (v.isFinite) heading = v;
    }

    // 2. Android Chrome / W3C absolute alpha (counter-clockwise -> clockwise)
    if (heading == null) {
      final alphaProp = ev.getProperty('alpha'.toJS);
      if (alphaProp != null && !alphaProp.isUndefinedOrNull) {
        final alpha = (alphaProp as JSNumber).toDartDouble;
        if (alpha.isFinite) {
          heading = (360.0 - alpha) % 360.0;
          if (fromAbsolute) _receivedAbsolute = true;
        }
      }
    }

    if (heading == null) return;

    double pitch = _smoothPitch;
    final betaProp = ev.getProperty('beta'.toJS);
    if (betaProp != null && !betaProp.isUndefinedOrNull) {
      final b = (betaProp as JSNumber).toDartDouble;
      if (b.isFinite) {
        pitch = b.clamp(-10.0, 170.0);
      }
    }

    // Low-pass circular filter (eliminates jitter & 359°->0° wrap snaps)
    final rad = heading * pi / 180.0;
    const alphaSmooth = 0.24;
    if (_smoothSin == null || _smoothCos == null) {
      _smoothSin = sin(rad);
      _smoothCos = cos(rad);
      _smoothPitch = pitch;
    } else {
      _smoothSin = _smoothSin! + alphaSmooth * (sin(rad) - _smoothSin!);
      _smoothCos = _smoothCos! + alphaSmooth * (cos(rad) - _smoothCos!);
      _smoothPitch = _smoothPitch + alphaSmooth * (pitch - _smoothPitch);
    }

    final smoothedDeg = (atan2(_smoothSin!, _smoothCos!) * 180.0 / pi + 360.0) % 360.0;
    if (!_controller.isClosed) {
      _controller.add(QiblaOrientationSample(
        headingDeg: smoothedDeg,
        pitchDeg: _smoothPitch,
        isHardwareLive: true,
      ));
    }
  }

  @override
  void start() {
    if (_started) return;
    _started = true;
    _absListener = ((web.Event e) => _handleEvent(e, fromAbsolute: true)).toJS;
    _relListener = ((web.Event e) => _handleEvent(e, fromAbsolute: false)).toJS;
    web.window.addEventListener('deviceorientationabsolute', _absListener!);
    web.window.addEventListener('deviceorientation', _relListener!);
  }

  @override
  void dispose() {
    if (_absListener != null) {
      web.window.removeEventListener('deviceorientationabsolute', _absListener!);
    }
    if (_relListener != null) {
      web.window.removeEventListener('deviceorientation', _relListener!);
    }
    _controller.close();
  }
}

QiblaSensorController createQiblaSensorController() => _WebQiblaSensorController();

int _arViewCounter = 0;

class _WebArCameraFeed extends StatefulWidget {
  final VoidCallback onCameraReady;
  final ValueChanged<String> onCameraUnavailable;

  const _WebArCameraFeed({
    required this.onCameraReady,
    required this.onCameraUnavailable,
  });

  @override
  State<_WebArCameraFeed> createState() => _WebArCameraFeedState();
}

class _WebArCameraFeedState extends State<_WebArCameraFeed> {
  late final String _viewType;
  web.HTMLVideoElement? _videoEl;
  web.MediaStream? _stream;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    _viewType = 'sami3a-ar-qibla-video-${++_arViewCounter}';
    _videoEl = web.HTMLVideoElement()
      ..autoplay = true
      ..muted = true
      ..setAttribute('playsinline', 'true')
      ..setAttribute('webkit-playsinline', 'true')
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover'
      ..style.backgroundColor = '#040914';

    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => _videoEl!,
    );

    _startCamera();
  }

  Future<void> _startCamera() async {
    try {
      final mediaDevices = web.window.navigator.mediaDevices;
      final videoOpts = JSObject();
      final facing = JSObject();
      facing.setProperty('ideal'.toJS, 'environment'.toJS);
      videoOpts.setProperty('facingMode'.toJS, facing);
      final constraints = web.MediaStreamConstraints(
        video: videoOpts,
        audio: false.toJS,
      );
      final stream = await mediaDevices.getUserMedia(constraints).toDart;
      if (_disposed) {
        _stopStream(stream);
        return;
      }
      _stream = stream;
      _videoEl?.srcObject = stream;
      try {
        await _videoEl?.play().toDart;
      } catch (_) {}
      if (!_disposed) widget.onCameraReady();
    } catch (_) {
      if (!_disposed) {
        widget.onCameraUnavailable(
          'Caméra arrière indisponible — mode Horizon AR 3D interactif activé.',
        );
      }
    }
  }

  void _stopStream(web.MediaStream? s) {
    if (s == null) return;
    try {
      final tracks = s.getTracks().toDart;
      for (final t in tracks) {
        t.stop();
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _disposed = true;
    _stopStream(_stream);
    _videoEl?.srcObject = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _viewType);
  }
}

Widget buildArCameraFeed({
  required VoidCallback onCameraReady,
  required ValueChanged<String> onCameraUnavailable,
}) =>
    _WebArCameraFeed(
      onCameraReady: onCameraReady,
      onCameraUnavailable: onCameraUnavailable,
    );
