import 'web_pcm_recorder.dart';

class _StubRawAudioRecorder implements RawAudioRecorder {
  @override
  bool get isSupported => false;

  @override
  bool get isRecording => false;

  @override
  Future<void> start({
    required void Function(double normalizedLevel) onLevel,
  }) async {}

  @override
  Future<PcmRecordingResult?> stop() async => null;

  @override
  void cancel() {}
}

RawAudioRecorder createRawAudioRecorder() => _StubRawAudioRecorder();
