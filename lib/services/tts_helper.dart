import 'package:audioplayers/audioplayers.dart';
import 'tts_helper_stub.dart'
    if (dart.library.js_interop) 'tts_helper_web.dart' as impl;

/// Speaks Arabic text:
/// - On Web (including GitHub Pages & iOS Safari): uses native Web Speech API (`speechSynthesis`, ar-SA)
///   with zero CORS or proxy dependency.
/// - On Mobile/Desktop: uses Google TTS stream via AudioPlayer.
Future<void> playTextToSpeech(String text, AudioPlayer player) {
  return impl.playTextToSpeech(text, player);
}
