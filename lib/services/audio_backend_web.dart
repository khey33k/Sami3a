import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'package:web/web.dart' as web;
import 'audio_backend.dart';

Sami3aAudioBackend createAudioBackend() => _WebBackgroundAudioBackend();

/// Background-safe HTMLAudioElement player for Web (iOS Safari, Android Chrome, Desktop).
///
/// Key iOS Safari fix:
/// - Does NOT attach a Web AudioContext (`createMediaElementSource`), because iOS Safari
///   immediately suspends AudioContext when switching apps or locking the screen!
/// - Attaches a clean DOM `<audio>` element with `preload="auto"` and full
///   `navigator.mediaSession` metadata + Lock Screen / Control Center handlers.
class _WebBackgroundAudioBackend implements Sami3aAudioBackend {
  final _posCtrl = StreamController<Duration>.broadcast();
  final _durCtrl = StreamController<Duration>.broadcast();
  final _playCtrl = StreamController<bool>.broadcast();
  final _bufCtrl = StreamController<bool>.broadcast();
  final _doneCtrl = StreamController<void>.broadcast();
  final _errCtrl = StreamController<String>.broadcast();

  late final web.HTMLAudioElement _audio;
  Timer? _syncTimer;

  void Function()? _onPlayCb;
  void Function()? _onPauseCb;
  void Function()? _onNextCb;
  void Function()? _onPrevCb;
  void Function(Duration pos)? _onSeekToCb;

  _WebBackgroundAudioBackend() {
    _audio = web.HTMLAudioElement()
      ..preload = 'auto'
      ..setAttribute('playsinline', 'true')
      ..setAttribute('webkit-playsinline', 'true')
      ..style.display = 'none';

    // Attaching the <audio> element to document.body improves iOS Safari background retention
    web.document.body?.append(_audio);

    _audio.onLoadedMetadata.listen((_) => _emitDuration());
    _audio.onDurationChange.listen((_) => _emitDuration());
    _audio.onCanPlay.listen((_) => _bufCtrl.add(false));
    _audio.onWaiting.listen((_) => _bufCtrl.add(true));
    _audio.onPlaying.listen((_) {
      _bufCtrl.add(false);
      _playCtrl.add(true);
      _setMediaSessionPlaybackState('playing');
      _updateMediaSessionPosition();
    });
    _audio.onPlay.listen((_) {
      _playCtrl.add(true);
      _setMediaSessionPlaybackState('playing');
    });
    _audio.onPause.listen((_) {
      _playCtrl.add(false);
      _setMediaSessionPlaybackState('paused');
      _updateMediaSessionPosition();
    });
    _audio.onEnded.listen((_) {
      _playCtrl.add(false);
      _bufCtrl.add(false);
      _doneCtrl.add(null);
    });
    _audio.onTimeUpdate.listen((_) {
      _emitPosition();
    });
    _audio.onError.listen((_) {
      _bufCtrl.add(false);
      _playCtrl.add(false);
      _errCtrl.add('Impossible de lire ce flux audio.');
    });

    // High-frequency 50ms (20Hz) ticker for razor-sharp word-by-word highlighting
    // (zero wasted rebuilds thanks to isolated positionNotifier & activeWordNotifier!)
    _syncTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!_audio.paused && !_audio.ended) {
        _emitPosition();
      }
    });

    _installMediaSessionHandlers();
  }

  void _emitPosition() {
    final sec = _audio.currentTime;
    if (sec.isFinite && sec >= 0) {
      _posCtrl.add(Duration(milliseconds: (sec * 1000).round()));
    }
  }

  void _emitDuration() {
    final dur = _audio.duration;
    if (dur.isFinite && dur > 0) {
      _durCtrl.add(Duration(milliseconds: (dur * 1000).round()));
      _updateMediaSessionPosition();
    }
  }

  @override
  Stream<Duration> get onPositionChanged => _posCtrl.stream;
  @override
  Stream<Duration> get onDurationChanged => _durCtrl.stream;
  @override
  Stream<bool> get onPlayingChanged => _playCtrl.stream;
  @override
  Stream<bool> get onBufferingChanged => _bufCtrl.stream;
  @override
  Stream<void> get onComplete => _doneCtrl.stream;
  @override
  Stream<String> get onError => _errCtrl.stream;

  @override
  Future<void> playUrl(
    String url, {
    required String title,
    required String artist,
    required String album,
    String? artworkAsset,
    String? artworkUrl,
    double playbackRate = 1.0,
  }) async {
    _bufCtrl.add(true);
    _updateMediaSessionMetadata(
      title: title,
      artist: artist,
      album: album,
      artworkAsset: artworkAsset,
      artworkUrl: artworkUrl,
    );
    try {
      _audio.src = url;
      _audio.playbackRate = playbackRate;
      _audio.load();
      await _audio.play().toDart;
      _audio.playbackRate = playbackRate;
      _setMediaSessionPlaybackState('playing');
      _updateMediaSessionPosition();
    } catch (_) {
      _bufCtrl.add(false);
      _playCtrl.add(false);
      _errCtrl.add('Touchez Lecture pour démarrer l\'audio.');
    }
  }

  @override
  Future<void> pause() async {
    _audio.pause();
    _playCtrl.add(false);
    _setMediaSessionPlaybackState('paused');
  }

  @override
  Future<void> resume() async {
    try {
      await _audio.play().toDart;
      _playCtrl.add(true);
      _setMediaSessionPlaybackState('playing');
    } catch (_) {
      _errCtrl.add('Impossible de reprendre la lecture.');
    }
  }

  @override
  Future<void> seek(Duration position) async {
    final targetSec = position.inMilliseconds / 1000.0;
    final dur = _audio.duration;
    if (dur.isFinite && dur > 0) {
      _audio.currentTime = targetSec.clamp(0.0, dur);
    } else {
      _audio.currentTime = targetSec < 0 ? 0 : targetSec;
    }
    _emitPosition();
    _updateMediaSessionPosition();
  }

  @override
  Future<void> setPlaybackRate(double rate) async {
    _audio.playbackRate = rate;
    _updateMediaSessionPosition();
  }

  @override
  Future<void> setVolume(double volume) async {
    _audio.volume = volume.clamp(0.0, 1.0);
  }

  @override
  Future<void> stop() async {
    _audio.pause();
    _audio.removeAttribute('src');
    _audio.load();
    _playCtrl.add(false);
    _bufCtrl.add(false);
    _setMediaSessionPlaybackState('none');
  }

  @override
  void setMediaSessionCallbacks({
    required void Function() onPlay,
    required void Function() onPause,
    required void Function() onNext,
    required void Function() onPrevious,
    required void Function(Duration pos) onSeekTo,
  }) {
    _onPlayCb = onPlay;
    _onPauseCb = onPause;
    _onNextCb = onNext;
    _onPrevCb = onPrevious;
    _onSeekToCb = onSeekTo;
  }

  // =========================================================================
  // MEDIA SESSION API (iOS Lock Screen, Control Center, Dynamic Island, Android)
  // =========================================================================
  JSObject? get _mediaSession {
    try {
      final nav = web.window.navigator as JSObject;
      final ms = nav.getProperty('mediaSession'.toJS);
      if (ms != null && !ms.isUndefinedOrNull) {
        return ms as JSObject;
      }
    } catch (_) {}
    return null;
  }

  void _updateMediaSessionMetadata({
    required String title,
    required String artist,
    required String album,
    String? artworkAsset,
    String? artworkUrl,
  }) {
    final ms = _mediaSession;
    if (ms == null) return;
    try {
      final base = Uri.parse(web.document.baseURI);
      final icon512 = base.resolve('icons/Icon-512.png').toString();
      final icon192 = base.resolve('icons/Icon-192.png').toString();

      final artwork = <Map<String, String>>[];
      if (artworkAsset != null && artworkAsset.isNotEmpty) {
        final resolved = base.resolve('assets/$artworkAsset').toString();
        artwork.add({
          'src': resolved,
          'sizes': '220x220',
          'type': 'image/jpeg',
        });
      } else if (artworkUrl != null && artworkUrl.isNotEmpty) {
        artwork.add({
          'src': artworkUrl,
          'sizes': '220x220',
          'type': 'image/jpeg',
        });
      }
      artwork.addAll([
        {
          'src': icon192,
          'sizes': '192x192',
          'type': 'image/png',
        },
        {
          'src': icon512,
          'sizes': '512x512',
          'type': 'image/png',
        },
      ]);

      final metaCtor = globalContext.getProperty('MediaMetadata'.toJS);
      if (metaCtor != null && !metaCtor.isUndefinedOrNull) {
        final initObj = <String, Object>{
          'title': title,
          'artist': artist,
          'album': album,
          'artwork': artwork,
        }.jsify();
        final metadata = (metaCtor as JSFunction).callAsConstructor<JSObject>(initObj);
        ms.setProperty('metadata'.toJS, metadata);
      }
    } catch (_) {}
  }

  void _setMediaSessionPlaybackState(String state) {
    final ms = _mediaSession;
    if (ms == null) return;
    try {
      ms.setProperty('playbackState'.toJS, state.toJS);
    } catch (_) {}
  }

  void _updateMediaSessionPosition() {
    final ms = _mediaSession;
    if (ms == null) return;
    try {
      final dur = _audio.duration;
      final pos = _audio.currentTime;
      if (!dur.isFinite || dur <= 0 || !pos.isFinite || pos < 0) return;
      final state = <String, Object>{
        'duration': dur,
        'playbackRate': _audio.playbackRate,
        'position': pos.clamp(0.0, dur),
      }.jsify();
      ms.callMethod('setPositionState'.toJS, state);
    } catch (_) {}
  }

  void _installMediaSessionHandlers() {
    final ms = _mediaSession;
    if (ms == null) return;

    void bind(String action, JSFunction handler) {
      try {
        ms.callMethod('setActionHandler'.toJS, action.toJS, handler);
      } catch (_) {}
    }

    bind('play', (() => _onPlayCb?.call()).toJS);
    bind('pause', (() => _onPauseCb?.call()).toJS);
    bind('nexttrack', (() => _onNextCb?.call()).toJS);
    bind('previoustrack', (() => _onPrevCb?.call()).toJS);
    bind(
      'seekbackward',
      ((JSAny? _) {
        final t = (_audio.currentTime - 10).clamp(0.0, double.infinity);
        _onSeekToCb?.call(Duration(milliseconds: (t * 1000).round()));
      }).toJS,
    );
    bind(
      'seekforward',
      ((JSAny? _) {
        final dur = _audio.duration.isFinite ? _audio.duration : double.infinity;
        final t = (_audio.currentTime + 10).clamp(0.0, dur);
        _onSeekToCb?.call(Duration(milliseconds: (t * 1000).round()));
      }).toJS,
    );
    bind(
      'seekto',
      ((JSAny? details) {
        if (details != null && !details.isUndefinedOrNull) {
          final obj = details as JSObject;
          final seekTime = (obj.getProperty('seekTime'.toJS) as JSNumber?)?.toDartDouble;
          if (seekTime != null && seekTime.isFinite) {
            _onSeekToCb?.call(Duration(milliseconds: (seekTime * 1000).round()));
          }
        }
      }).toJS,
    );
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    _audio.pause();
    _audio.remove();
    _posCtrl.close();
    _durCtrl.close();
    _playCtrl.close();
    _bufCtrl.close();
    _doneCtrl.close();
    _errCtrl.close();
  }
}
