import 'dart:typed_data';

Future<String> exportVerseCardPng(
  Uint8List pngBytes,
  String filename, {
  String shareTitle = 'Sami3a · Verset du Coran',
  String shareText = '',
}) async {
  return 'Carte générée ($filename · ${(pngBytes.length / 1024).round()} Ko)';
}
