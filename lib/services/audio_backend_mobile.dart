import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'audio_backend.dart';

Sami3aAudioBackend createAudioBackend() => _MobileAudioBackend();

class _MobileAudioBackend implements Sami3aAudioBackend {
  final AudioPlayer _player = AudioPlayer();
  final _posCtrl = StreamController<Duration>.broadcast();
  final _durCtrl = StreamController<Duration>.broadcast();
  final _playCtrl = StreamController<bool>.broadcast();
  final _bufCtrl = StreamController<bool>.broadcast();
  final _doneCtrl = StreamController<void>.broadcast();
  final _errCtrl = StreamController<String>.broadcast();

  _MobileAudioBackend() {
    _player.onPositionChanged.listen(_posCtrl.add);
    _player.onDurationChanged.listen(_durCtrl.add);
    _player.onPlayerStateChanged.listen((s) {
      _playCtrl.add(s == PlayerState.playing);
      if (s == PlayerState.playing ||
          s == PlayerState.paused ||
          s == PlayerState.completed ||
          s == PlayerState.stopped) {
        _bufCtrl.add(false);
      }
    });
    _player.onPlayerComplete.listen((_) => _doneCtrl.add(null));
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
    try {
      await _player.play(UrlSource(url));
      await _player.setPlaybackRate(playbackRate);
    } catch (_) {
      _bufCtrl.add(false);
      _playCtrl.add(false);
      _errCtrl.add('Impossible de charger ce flux audio.');
    }
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> resume() => _player.resume();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> setPlaybackRate(double rate) => _player.setPlaybackRate(rate);

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume.clamp(0.0, 1.0));

  @override
  Future<void> stop() => _player.stop();

  @override
  void setMediaSessionCallbacks({
    required void Function() onPlay,
    required void Function() onPause,
    required void Function() onNext,
    required void Function() onPrevious,
    required void Function(Duration pos) onSeekTo,
  }) {}

  @override
  void dispose() {
    _player.dispose();
    _posCtrl.close();
    _durCtrl.close();
    _playCtrl.close();
    _bufCtrl.close();
    _doneCtrl.close();
    _errCtrl.close();
  }
}
