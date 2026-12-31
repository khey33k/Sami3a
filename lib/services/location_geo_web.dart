import 'dart:async';
import 'dart:js_interop';
import 'package:web/web.dart' as web;
import 'location_geo.dart';

Future<GeoPositionResult?> getCurrentBrowserPosition() async {
  try {
    final geo = web.window.navigator.geolocation;
    final completer = Completer<GeoPositionResult?>();

    void onSuccess(web.GeolocationPosition pos) {
      if (!completer.isCompleted) {
        completer.complete(GeoPositionResult(
          latitude: pos.coords.latitude.toDouble(),
          longitude: pos.coords.longitude.toDouble(),
          accuracyMeters: pos.coords.accuracy.toDouble(),
        ));
      }
    }

    void onError(web.GeolocationPositionError err) {
      if (!completer.isCompleted) completer.complete(null);
    }

    geo.getCurrentPosition(
      onSuccess.toJS,
      onError.toJS,
      web.PositionOptions(
        enableHighAccuracy: true,
        timeout: 9000,
        maximumAge: 120000,
      ),
    );

    return completer.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () => null,
    );
  } catch (_) {
    return null;
  }
}
