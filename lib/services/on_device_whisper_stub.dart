import 'dart:typed_data';

bool get isOnDeviceWhisperSupported => false;

Future<String> transcribeOnDevice({
  required Uint8List audioBytes,
  Float32List? predecodedPcm16k,
  bool applyNoiseFilter = true,
  void Function(double progress, String status)? onProgress,
}) async {
  throw Exception(
    'Whisper intégré sur appareil est disponible sur la version Web. Sur mobile, utilisez le mode Rapide ou une clé API dans Réglages IA.',
  );
}
