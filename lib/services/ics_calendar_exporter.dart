import 'ics_calendar_exporter_stub.dart'
    if (dart.library.js_interop) 'ics_calendar_exporter_web.dart' as impl;

export 'ics_calendar_generator.dart';

/// Triggers direct iOS / Apple Calendar import (`.ics` file open/download or native Share Sheet).
Future<String> exportIcsToCalendar(
  String icsContent,
  String filename, {
  bool preferNativeShare = false,
}) =>
    impl.exportIcsToCalendar(
      icsContent,
      filename,
      preferNativeShare: preferNativeShare,
    );
