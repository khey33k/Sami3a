import 'dart:typed_data';

Future<String> exportVerseCardPng(Uint8List pngBytes, String filename) async {
  // On mobile/desktop without platform share plugin, inform the caller cleanly.
  return 'Carte générée (${(pngBytes.lengthInBytes / 1024).round()} Ko) — capture prête à partager.';
}
