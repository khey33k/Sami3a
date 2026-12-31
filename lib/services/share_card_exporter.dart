import 'dart:typed_data';
import 'share_card_exporter_stub.dart'
    if (dart.library.js_interop) 'share_card_exporter_web.dart' as impl;

/// Exports or natively shares a generated HD PNG Verse Card (Web Share API on iOS/Android,
/// instant PNG download fallback on desktop).
Future<String> exportVerseCardPng(
  Uint8List pngBytes,
  String filename, {
  String shareTitle = 'Sami3a · Verset du Coran',
  String shareText = '',
}) {
  return impl.exportVerseCardPng(
    pngBytes,
    filename,
    shareTitle: shareTitle,
    shareText: shareText,
  );
}
