import 'audio_backend_mobile.dart'
    if (dart.library.js_interop) 'audio_backend_web.dart' as impl;

/// Platform-abstracted background-safe audio playback backend.
///
/// - On Web (iOS Safari, Android Chrome, Desktop): uses a direct HTMLAudioElement
///   WITHOUT Web AudioContext so iOS Safari does NOT suspend playback when leaving
///   the browser or locking the screen, plus full Media Session API Lock Screen controls.
/// - On Mobile/Desktop: uses audioplayers with native background audio session.
abstract class Sami3aAudioBackend {
  factory Sami3aAudioBackend() => impl.createAudioBackend();

  Stream<Duration> get onPositionChanged;
  Stream<Duration> get onDurationChanged;
  Stream<bool> get onPlayingChanged;
  Stream<bool> get onBufferingChanged;
  Stream<void> get onComplete;
  Stream<String> get onError;

  Future<void> playUrl(
    String url, {
    required String title,
    required String artist,
    required String album,
    String? artworkAsset,
    String? artworkUrl,
    double playbackRate = 1.0,
  });

  Future<void> pause();
  Future<void> resume();
  Future<void> seek(Duration position);
  Future<void> setPlaybackRate(double rate);
  Future<void> setVolume(double volume);
  Future<void> stop();

  void setMediaSessionCallbacks({
    required void Function() onPlay,
    required void Function() onPause,
    required void Function() onNext,
    required void Function() onPrevious,
    required void Function(Duration pos) onSeekTo,
  });

  void dispose();
}
