import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math';
import 'dart:typed_data';
import 'package:web/web.dart' as web;

bool get isOnDeviceWhisperSupported => true;

web.Worker? _worker;
int _reqCounter = 0;

web.Worker _ensureWorker() {
  if (_worker != null) return _worker!;
  final workerUrl = Uri.parse(web.document.baseURI)
      .resolve('sami3a_whisper_worker.js')
      .toString();
  _worker = web.Worker(
    workerUrl.toJS,
    web.WorkerOptions(type: 'module'),
  );
  return _worker!;
}

/// Decodes arbitrary browser-supported audio bytes (MP3, WAV, M4A, WEBM, OPUS, OGG)
/// to 16 kHz mono Float32 PCM using Web Audio API `OfflineAudioContext`, optionally applying
/// a voice bandpass filter (120 Hz high-pass + 3800 Hz low-pass) & peak normalization for
/// noisy mosques, cars, and TV speakers!
Future<Float32List> _decodeAndFilterTo16kPcm(
  Uint8List audioBytes, {
  required bool applyNoiseFilter,
}) async {
  final ctxCtor = globalContext.getProperty('AudioContext'.toJS) ??
      globalContext.getProperty('webkitAudioContext'.toJS);
  if (ctxCtor == null || ctxCtor.isUndefinedOrNull) {
    throw Exception('AudioContext indisponible dans ce navigateur.');
  }

  final audioCtx = (ctxCtor as JSFunction).callAsConstructor<JSObject>();
  try {
    // Copy into fresh ArrayBuffer so decodeAudioData can detach it safely
    final copied = Uint8List.fromList(audioBytes);
    final arrayBuf = copied.buffer.toJS;
    final decoded = await audioCtx
        .callMethod<JSPromise>('decodeAudioData'.toJS, arrayBuf)
        .toDart as JSObject;

    final durationSec = (decoded.getProperty('duration'.toJS) as JSNumber).toDartDouble;
    // Cap clip to 25 seconds for snappy neural inference on mobile CPUs
    final clippedSec = min(25.0, max(0.5, durationSec));
    const targetRate = 16000;
    final lengthSamples = max(1, (clippedSec * targetRate).ceil());

    final offCtor = globalContext.getProperty('OfflineAudioContext'.toJS) ??
        globalContext.getProperty('webkitOfflineAudioContext'.toJS);
    final offlineCtx = (offCtor as JSFunction).callAsConstructor<JSObject>(
      1.toJS,
      lengthSamples.toJS,
      targetRate.toJS,
    );

    final src = offlineCtx.callMethod<JSObject>('createBufferSource'.toJS);
    src.setProperty('buffer'.toJS, decoded);
    final dest = offlineCtx.getProperty('destination'.toJS) as JSObject;

    if (applyNoiseFilter) {
      // Vocal bandpass filter: strip low rumble (<120Hz) & high hiss (>3800Hz)
      final hp = offlineCtx.callMethod<JSObject>('createBiquadFilter'.toJS);
      hp.setProperty('type'.toJS, 'highpass'.toJS);
      (hp.getProperty('frequency'.toJS) as JSObject).setProperty('value'.toJS, 120.toJS);

      final lp = offlineCtx.callMethod<JSObject>('createBiquadFilter'.toJS);
      lp.setProperty('type'.toJS, 'lowpass'.toJS);
      (lp.getProperty('frequency'.toJS) as JSObject).setProperty('value'.toJS, 3800.toJS);

      src.callMethod('connect'.toJS, hp);
      hp.callMethod('connect'.toJS, lp);
      lp.callMethod('connect'.toJS, dest);
    } else {
      src.callMethod('connect'.toJS, dest);
    }

    src.callMethod('start'.toJS, 0.toJS);
    final rendered = await offlineCtx
        .callMethod<JSPromise>('startRendering'.toJS)
        .toDart as JSObject;
    final channelData =
        rendered.callMethod<JSFloat32Array>('getChannelData'.toJS, 0.toJS).toDart;

    // Gentle RMS / peak normalization for distant speakers or TV audio (down to very quiet levels!)
    double maxAbs = 0.0;
    for (int i = 0; i < channelData.length; i++) {
      final a = channelData[i].abs();
      if (a > maxAbs) maxAbs = a;
    }
    if (maxAbs > 0.0005 && maxAbs < 0.88) {
      final gain = min(22.0, 0.90 / maxAbs);
      final out = Float32List(channelData.length);
      for (int i = 0; i < channelData.length; i++) {
        out[i] = (channelData[i] * gain).clamp(-1.0, 1.0);
      }
      return out;
    }
    return Float32List.fromList(channelData);
  } finally {
    try {
      audioCtx.callMethod('close'.toJS);
    } catch (_) {}
  }
}

/// Applies optional 120Hz-3800Hz vocal bandpass filtering directly to 16 kHz mono Float32 PCM
/// without invoking `decodeAudioData` (immune to Safari MediaRecorder codec issues).
Future<Float32List> _filterRawPcm16k(
  Float32List rawPcm, {
  required bool applyNoiseFilter,
}) async {
  if (!applyNoiseFilter) return rawPcm;
  try {
    final offCtor = globalContext.getProperty('OfflineAudioContext'.toJS) ??
        globalContext.getProperty('webkitOfflineAudioContext'.toJS);
    if (offCtor == null || offCtor.isUndefinedOrNull) return rawPcm;
    final len = min(rawPcm.length, 16000 * 25);
    if (len < 1600) return rawPcm;
    final offlineCtx = (offCtor as JSFunction).callAsConstructor<JSObject>(
      1.toJS,
      len.toJS,
      16000.toJS,
    );
    final buf = offlineCtx.callMethod<JSObject>(
      'createBuffer'.toJS,
      1.toJS,
      len.toJS,
      16000.toJS,
    );
    final slice = len == rawPcm.length ? rawPcm : Float32List.sublistView(rawPcm, 0, len);
    buf.callMethod('copyToChannel'.toJS, slice.toJS, 0.toJS);

    final src = offlineCtx.callMethod<JSObject>('createBufferSource'.toJS);
    src.setProperty('buffer'.toJS, buf);
    final hp = offlineCtx.callMethod<JSObject>('createBiquadFilter'.toJS);
    hp.setProperty('type'.toJS, 'highpass'.toJS);
    (hp.getProperty('frequency'.toJS) as JSObject).setProperty('value'.toJS, 110.toJS);
    final lp = offlineCtx.callMethod<JSObject>('createBiquadFilter'.toJS);
    lp.setProperty('type'.toJS, 'lowpass'.toJS);
    (lp.getProperty('frequency'.toJS) as JSObject).setProperty('value'.toJS, 4000.toJS);
    final dest = offlineCtx.getProperty('destination'.toJS) as JSObject;

    src.callMethod('connect'.toJS, hp);
    hp.callMethod('connect'.toJS, lp);
    lp.callMethod('connect'.toJS, dest);
    src.callMethod('start'.toJS, 0.toJS);

    final rendered = await offlineCtx
        .callMethod<JSPromise>('startRendering'.toJS)
        .toDart as JSObject;
    final ch = rendered.callMethod<JSFloat32Array>('getChannelData'.toJS, 0.toJS).toDart;
    double maxAbs = 0.0;
    for (int i = 0; i < ch.length; i++) {
      final a = ch[i].abs();
      if (a > maxAbs) maxAbs = a;
    }
    if (maxAbs > 0.0005 && maxAbs < 0.88) {
      final gain = min(22.0, 0.90 / maxAbs);
      final out = Float32List(ch.length);
      for (int i = 0; i < ch.length; i++) {
        out[i] = (ch[i] * gain).clamp(-1.0, 1.0);
      }
      return out;
    }
    return Float32List.fromList(ch);
  } catch (_) {
    return rawPcm;
  }
}

Future<String> transcribeOnDevice({
  required Uint8List audioBytes,
  Float32List? predecodedPcm16k,
  bool applyNoiseFilter = true,
  void Function(double progress, String status)? onProgress,
}) async {
  onProgress?.call(0.03, 'Filtrage vocal & préparation audio 16 kHz…');
  final pcm = predecodedPcm16k != null && predecodedPcm16k.isNotEmpty
      ? await _filterRawPcm16k(
          predecodedPcm16k,
          applyNoiseFilter: applyNoiseFilter,
        )
      : await _decodeAndFilterTo16kPcm(
          audioBytes,
          applyNoiseFilter: applyNoiseFilter,
        );

  final worker = _ensureWorker();
  final reqId = ++_reqCounter;
  final completer = Completer<String>();

  late final JSFunction msgListener;
  late final JSFunction errListener;

  void cleanup() {
    worker.removeEventListener('message', msgListener);
    worker.removeEventListener('error', errListener);
  }

  msgListener = ((web.MessageEvent event) {
    final data = event.data;
    if (data == null || data.isUndefinedOrNull) return;
    final obj = data as JSObject;
    final id = (obj.getProperty('id'.toJS) as JSNumber?)?.toDartInt;
    if (id != reqId) return;

    final type = (obj.getProperty('type'.toJS) as JSString?)?.toDart ?? '';
    if (type == 'progress') {
      final pct = (obj.getProperty('progress'.toJS) as JSNumber?)?.toDartDouble ?? 0.5;
      final status = (obj.getProperty('status'.toJS) as JSString?)?.toDart ?? '';
      onProgress?.call(pct, status);
    } else if (type == 'result') {
      final text = (obj.getProperty('text'.toJS) as JSString?)?.toDart ?? '';
      cleanup();
      if (!completer.isCompleted) completer.complete(text);
    } else if (type == 'error') {
      final err = (obj.getProperty('error'.toJS) as JSString?)?.toDart ?? 'Erreur Whisper IA';
      cleanup();
      if (!completer.isCompleted) completer.completeError(Exception(err));
    }
  }).toJS;

  errListener = ((web.Event _) {
    cleanup();
    if (!completer.isCompleted) {
      completer.completeError(Exception('Le worker Whisper Coran IA a rencontré une erreur.'));
    }
  }).toJS;

  worker.addEventListener('message', msgListener);
  worker.addEventListener('error', errListener);

  final msg = JSObject();
  msg.setProperty('id'.toJS, reqId.toJS);
  msg.setProperty('type'.toJS, 'transcribe'.toJS);
  msg.setProperty('pcm16k'.toJS, pcm.toJS);
  worker.postMessage(msg);

  return completer.future.timeout(
    const Duration(seconds: 150),
    onTimeout: () {
      cleanup();
      throw Exception('Délai dépassé lors du chargement/analyse Whisper Coran IA.');
    },
  );
}
