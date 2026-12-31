import 'location_geo_stub.dart'
    if (dart.library.js_interop) 'location_geo_web.dart' as impl;

class GeoPositionResult {
  final double latitude;
  final double longitude;
  final double? accuracyMeters;
  const GeoPositionResult({
    required this.latitude,
    required this.longitude,
    this.accuracyMeters,
  });
}

Future<GeoPositionResult?> getCurrentBrowserPosition() =>
    impl.getCurrentBrowserPosition();
