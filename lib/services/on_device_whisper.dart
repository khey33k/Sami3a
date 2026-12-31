import 'dart:typed_data';
import 'on_device_whisper_stub.dart'
    if (dart.library.js_interop) 'on_device_whisper_web.dart' as impl;

/// Zero-configuration On-Device Tarteel Quran Whisper engine (runs quantized ONNX locally
/// inside a dedicated Web Worker with Web Audio bandpass voice isolation!).
class OnDeviceWhisperEngine {
  static bool get isSupported => impl.isOnDeviceWhisperSupported;

  static Future<String> transcribeAudio({
    required Uint8List audioBytes,
    bool applyNoiseFilter = true,
    void Function(double progress, String status)? onProgress,
  }) {
    return impl.transcribeOnDevice(
      audioBytes: audioBytes,
      applyNoiseFilter: applyNoiseFilter,
      onProgress: onProgress,
    );
  }
}
