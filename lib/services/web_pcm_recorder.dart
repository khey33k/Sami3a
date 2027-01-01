import 'dart:typed_data';
import 'web_pcm_recorder_stub.dart'
    if (dart.library.js_interop) 'web_pcm_recorder_web.dart' as impl;

/// Result of a raw WebAudio PCM microphone capture session.
class PcmRecordingResult {
  /// Universal 16-bit mono 16 kHz RIFF/WAV file bytes (works on iOS Safari, HF, OpenAI, etc.).
  final Uint8List wavBytes;

  /// Clean 16 kHz mono Float32 PCM ready for direct neural Whisper inference (no re-decode needed!).
  final Float32List pcm16k;

  /// Peak amplitude observed across the recording (0.0..1.0).
  final double peakAmplitude;

  /// Duration in seconds.
  final double durationSeconds;

  const PcmRecordingResult({
    required this.wavBytes,
    required this.pcm16k,
    required this.peakAmplitude,
    required this.durationSeconds,
  });

  bool get heardAudio => peakAmplitude >= 0.0005 && pcm16k.length >= 4000;
}

abstract class RawAudioRecorder {
  bool get isSupported;
  bool get isRecording;

  /// Starts capturing raw PCM audio with browser noise-suppression & echo-cancellation DISABLED
  /// so melodic Quran recitation (from speakers, TV, mosque, or live Tajwid) is never gated out!
  Future<void> start({
    required void Function(double normalizedLevel) onLevel,
  });

  /// Stops capturing, resamples to 16 kHz mono, normalizes quiet speakers, and encodes WAV.
  Future<PcmRecordingResult?> stop();

  void cancel();
}

RawAudioRecorder createRawAudioRecorder() => impl.createRawAudioRecorder();
