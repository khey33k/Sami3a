import 'package:flutter/services.dart';

Future<String> exportIcsToCalendar(
  String icsContent,
  String filename, {
  bool preferNativeShare = false,
}) async {
  await Clipboard.setData(ClipboardData(text: icsContent));
  return 'Fichier $filename copié dans le presse-papiers';
}
