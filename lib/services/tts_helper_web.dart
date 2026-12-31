import 'package:audioplayers/audioplayers.dart';
import 'package:web/web.dart' as web;

Future<void> playTextToSpeech(String text, AudioPlayer player) async {
  try {
    final synth = web.window.speechSynthesis;
    synth.cancel();
    final utterance = web.SpeechSynthesisUtterance(text)
      ..lang = 'ar-SA'
      ..rate = 0.85;
    synth.speak(utterance);
  } catch (_) {
    // Gracefully ignore if browser does not expose speechSynthesis
  }
}
