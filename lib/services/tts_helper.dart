import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Plays Arabic text-to-speech on both Mobile (direct URL) and Web (proxy `_redirects`).
Future<void> playTextToSpeech(String text, AudioPlayer player) async {
  final encodedText = Uri.encodeComponent(text);
  final url = kIsWeb
      ? '/tts/$encodedText'
      : 'https://translate.google.com/translate_tts?ie=UTF-8&tl=ar&client=tw-ob&q=$encodedText';
  await player.play(UrlSource(url));
}
