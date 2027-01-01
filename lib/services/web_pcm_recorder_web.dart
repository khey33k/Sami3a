import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math';
import 'dart:typed_data';
import 'package:web/web.dart' as web;
import 'web_pcm_recorder.dart';

/// Direct Web Audio API raw PCM recorder for iOS Safari PWA, Android Chrome & Desktop.
///
/// Solves two notorious iOS/Web bugs that caused Sami3a to hear "silence" 50% of the time:
/// 1. iOS Safari does NOT support MediaRecorder `audio/webm;codecs=opus` (producing empty/corrupt clips).
/// 2. Browser default `noiseSuppression: true` & `echoCancellation: true` treat melodic Quran
///    recitation (Tajwid/Maqam from speakers, TV, mosque, or live voice) as "background noise"
///    and gate it straight to digital silence!
class _WebRawAudioRecorder implements RawAudioRecorder {
  web.MediaStream? _stream;
  JSObject? _audioCtx;
  JSObject? _sourceNode;
  JSObject? _processorNode;
  JSObject? _silentGain;

  final List<Float32List> _chunks = [];
  int _sampleRate = 48000;
  double _peak = 0.0;
  bool _recording = false;

  @override
  bool get isSupported => true;

  @override
  bool get isRecording => _recording;

  @override
  Future<void> start({
    required void Function(double normalizedLevel) onLevel,
  }) async {
    cancel();
    _chunks.clear();
    _peak = 0.0;

    final audioOpts = JSObject();
    audioOpts.setProperty('echoCancellation'.toJS, false.toJS);
    audioOpts.setProperty('noiseSuppression'.toJS, false.toJS);
    audioOpts.setProperty('autoGainControl'.toJS, true.toJS);
    audioOpts.setProperty('channelCount'.toJS, 1.toJS);

    final constraints = web.MediaStreamConstraints(
      audio: audioOpts,
      video: false.toJS,
    );

    final stream =
        await web.window.navigator.mediaDevices.getUserMedia(constraints).toDart;
    _stream = stream;

    final ctxCtor = globalContext.getProperty('AudioContext'.toJS) ??
        globalContext.getProperty('webkitAudioContext'.toJS);
    if (ctxCtor == null || ctxCtor.isUndefinedOrNull) {
      cancel();
      throw Exception('AudioContext indisponible dans ce navigateur.');
    }

    final audioCtx = (ctxCtor as JSFunction).callAsConstructor<JSObject>();
    _audioCtx = audioCtx;

    // Ensure AudioContext is unlocked/running on iOS Safari
    try {
      final state = (audioCtx.getProperty('state'.toJS) as JSString?)?.toDart;
      if (state == 'suspended') {
        await audioCtx.callMethod<JSPromise>('resume'.toJS).toDart;
      }
    } catch (_) {}

    _sampleRate =
        ((audioCtx.getProperty('sampleRate'.toJS) as JSNumber?)?.toDartDouble ?? 48000.0)
            .round();

    final src = audioCtx.callMethod<JSObject>('createMediaStreamSource'.toJS, stream);
    final proc = audioCtx.callMethod<JSObject>(
      'createScriptProcessor'.toJS,
      4096.toJS,
      1.toJS,
      1.toJS,
    );
    // Route through zero-gain node to destination (required by Safari to keep ScriptProcessor ticking without feedback)
    final gain = audioCtx.callMethod<JSObject>('createGain'.toJS);
    (gain.getProperty('gain'.toJS) as JSObject).setProperty('value'.toJS, 0.0.toJS);

    _sourceNode = src;
    _processorNode = proc;
    _silentGain = gain;
    _recording = true;

    final onAudioProcess = ((JSObject event) {
      if (!_recording) return;
      try {
        final inputBuf = event.getProperty('inputBuffer'.toJS) as JSObject;
        final chData =
            inputBuf.callMethod<JSFloat32Array>('getChannelData'.toJS, 0.toJS).toDart;
        final copy = Float32List.fromList(chData);
        _chunks.add(copy);

        double sumSq = 0.0;
        double localPeak = 0.0;
        for (int i = 0; i < copy.length; i++) {
          final v = copy[i];
          sumSq += v * v;
          final a = v.abs();
          if (a > localPeak) localPeak = a;
        }
        if (localPeak > _peak) _peak = localPeak;
        final rms = sqrt(sumSq / max(1, copy.length));
        // Convert RMS to responsive 0..1 level for visual equalizer & voice-presence feedback
        final norm = (rms * 7.5).clamp(0.0, 1.0);
        onLevel(norm);
      } catch (_) {}
    }).toJS;

    proc.setProperty('onaudioprocess'.toJS, onAudioProcess);
    src.callMethod('connect'.toJS, proc);
    proc.callMethod('connect'.toJS, gain);
    final dest = audioCtx.getProperty('destination'.toJS) as JSObject;
    gain.callMethod('connect'.toJS, dest);
  }

  @override
  Future<PcmRecordingResult?> stop() async {
    if (!_recording) return null;
    _recording = false;

    final chunksCopy = List<Float32List>.from(_chunks);
    final sr = _sampleRate;
    final observedPeak = _peak;
    _teardownNodes();

    int totalLen = 0;
    for (final c in chunksCopy) {
      totalLen += c.length;
    }
    if (totalLen < sr ~/ 4) {
      return null;
    }

    // Merge chunks
    final merged = Float32List(totalLen);
    int offset = 0;
    for (final c in chunksCopy) {
      merged.setRange(offset, offset + c.length, c);
      offset += c.length;
    }

    // Resample to 16 kHz mono with simple box-filter averaging (prevents aliasing)
    final pcm16k = _resampleTo16k(merged, sr);

    // Trim excessive leading/trailing dead silence while preserving 250ms padding
    final trimmed = _trimSilence(pcm16k, 16000);

    // Peak normalize quiet distant speakers/TVs gently up to 0.90 peak
    final normalized = _normalize(trimmed);

    final wavBytes = _encodeWav16BitMono(normalized, 16000);
    return PcmRecordingResult(
      wavBytes: wavBytes,
      pcm16k: normalized,
      peakAmplitude: observedPeak,
      durationSeconds: normalized.length / 16000.0,
    );
  }

  @override
  void cancel() {
    _recording = false;
    _chunks.clear();
    _teardownNodes();
  }

  void _teardownNodes() {
    try {
      _processorNode?.setProperty('onaudioprocess'.toJS, null);
      _sourceNode?.callMethod('disconnect'.toJS);
      _processorNode?.callMethod('disconnect'.toJS);
      _silentGain?.callMethod('disconnect'.toJS);
    } catch (_) {}
    try {
      final tracks = _stream?.getTracks().toDart ?? const [];
      for (final t in tracks) {
        t.stop();
      }
    } catch (_) {}
    try {
      _audioCtx?.callMethod('close'.toJS);
    } catch (_) {}
    _stream = null;
    _audioCtx = null;
    _sourceNode = null;
    _processorNode = null;
    _silentGain = null;
  }

  static Float32List _resampleTo16k(Float32List input, int sourceRate) {
    const targetRate = 16000;
    if (sourceRate == targetRate) return input;
    final ratio = sourceRate / targetRate;
    final outLen = max(1, (input.length / ratio).floor());
    final out = Float32List(outLen);
    for (int i = 0; i < outLen; i++) {
      final start = (i * ratio).floor();
      final end = min(input.length, ((i + 1) * ratio).ceil());
      if (end <= start) {
        out[i] = input[min(start, input.length - 1)];
      } else {
        double sum = 0.0;
        for (int j = start; j < end; j++) {
          sum += input[j];
        }
        out[i] = sum / (end - start);
      }
    }
    return out;
  }

  static Float32List _trimSilence(Float32List pcm, int sampleRate) {
    double maxAbs = 0.0;
    for (int i = 0; i < pcm.length; i++) {
      final a = pcm[i].abs();
      if (a > maxAbs) maxAbs = a;
    }
    if (maxAbs < 0.0005) return pcm;

    final thresh = maxAbs * 0.035;
    int first = 0;
    while (first < pcm.length && pcm[first].abs() < thresh) {
      first++;
    }
    int last = pcm.length - 1;
    while (last > first && pcm[last].abs() < thresh) {
      last--;
    }

    final pad = sampleRate ~/ 4; // 250ms padding around speech
    first = max(0, first - pad);
    last = min(pcm.length, last + pad);
    if (last - first < sampleRate ~/ 2) return pcm;
    return Float32List.sublistView(pcm, first, last);
  }

  static Float32List _normalize(Float32List pcm) {
    double maxAbs = 0.0;
    for (int i = 0; i < pcm.length; i++) {
      final a = pcm[i].abs();
      if (a > maxAbs) maxAbs = a;
    }
    if (maxAbs < 0.0004 || maxAbs >= 0.88) return pcm;
    final gain = min(22.0, 0.90 / maxAbs);
    final out = Float32List(pcm.length);
    for (int i = 0; i < pcm.length; i++) {
      out[i] = (pcm[i] * gain).clamp(-1.0, 1.0);
    }
    return out;
  }

  static Uint8List _encodeWav16BitMono(Float32List pcm, int sampleRate) {
    final dataLen = pcm.length * 2;
    final buf = ByteData(44 + dataLen);

    void writeAscii(int offset, String s) {
      for (int i = 0; i < s.length; i++) {
        buf.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    writeAscii(0, 'RIFF');
    buf.setUint32(4, 36 + dataLen, Endian.little);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    buf.setUint32(16, 16, Endian.little); // PCM fmt chunk size
    buf.setUint16(20, 1, Endian.little); // PCM format
    buf.setUint16(22, 1, Endian.little); // Mono
    buf.setUint32(24, sampleRate, Endian.little);
    buf.setUint32(28, sampleRate * 2, Endian.little); // Byte rate
    buf.setUint16(32, 2, Endian.little); // Block align
    buf.setUint16(34, 16, Endian.little); // Bits per sample
    writeAscii(36, 'data');
    buf.setUint32(40, dataLen, Endian.little);

    int pos = 44;
    for (int i = 0; i < pcm.length; i++) {
      final s = (pcm[i].clamp(-1.0, 1.0) * 32767.0).round();
      buf.setInt16(pos, s, Endian.little);
      pos += 2;
    }
    return buf.buffer.asUint8List();
  }
}

RawAudioRecorder createRawAudioRecorder() => _WebRawAudioRecorder();
