import 'package:audioplayers/audioplayers.dart';

Future<void> playTextToSpeech(String text, AudioPlayer player) async {
  final encodedText = Uri.encodeComponent(text);
  final url =
      'https://translate.google.com/translate_tts?ie=UTF-8&tl=ar&client=tw-ob&q=$encodedText';
  await player.play(UrlSource(url));
}
