import 'dart:typed_data';
import 'share_card_exporter_stub.dart'
    if (dart.library.js_interop) 'share_card_exporter_web.dart' as impl;

/// Exports a generated PNG Verse Card (triggers direct browser download on Web).
Future<String> exportVerseCardPng(Uint8List pngBytes, String filename) {
  return impl.exportVerseCardPng(pngBytes, filename);
}
