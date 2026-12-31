import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import '../models/quran_models.dart';
import 'quran_repository.dart';

/// Global persistent audio playback controller powering both the FullPlayerScreen
/// and the persistent floating MiniPlayerBar across all 4 app tabs.
class AudioPlayerController extends ChangeNotifier {
  AudioPlayerController._() {
    _player.onDurationChanged.listen((d) {
      _duration = d;
      notifyListeners();
    });
    _player.onPositionChanged.listen((p) {
      _position = p;
      notifyListeners();
    });
    _player.onPlayerStateChanged.listen((s) {
      _isPlaying = s == PlayerState.playing;
      if (s == PlayerState.playing ||
          s == PlayerState.paused ||
          s == PlayerState.completed ||
          s == PlayerState.stopped) {
        _isBuffering = false;
      }
      notifyListeners();
    });
    _player.onPlayerComplete.listen((_) {
      if (_stopAtEndOfSurah) {
        _stopAtEndOfSurah = false;
        _isPlaying = false;
        notifyListeners();
        return;
      }
      if (_isLooping) {
        _playCurrentInternal();
      } else if (hasNext) {
        next();
      } else {
        _isPlaying = false;
        notifyListeners();
      }
    });
  }

  static final AudioPlayerController instance = AudioPlayerController._();

  final AudioPlayer _player = AudioPlayer();

  ReciterInfo? _reciter;
  ReciterMoshaf? _moshaf;
  List<SurahInfo> _surahs = const [];
  int _currentIndex = 0;

  bool _isPlaying = false;
  bool _isBuffering = false;
  bool _isLooping = false;
  double _playbackRate = 1.0;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  String? _lastError;

  Timer? _sleepTimer;
  int _sleepSecondsRemaining = 0;
  bool _stopAtEndOfSurah = false;

  bool get hasTrack => _reciter != null && _surahs.isNotEmpty;
  ReciterInfo? get reciter => _reciter;
  ReciterMoshaf? get moshaf => _moshaf ?? _reciter?.primaryMoshaf;
  List<SurahInfo> get surahs => _surahs;
  int get currentIndex => _currentIndex;
  SurahInfo? get currentSurah =>
      hasTrack && _currentIndex < _surahs.length ? _surahs[_currentIndex] : null;

  bool get isPlaying => _isPlaying;
  bool get isBuffering => _isBuffering;
  bool get isLooping => _isLooping;
  double get playbackRate => _playbackRate;
  Duration get duration => _duration;
  Duration get position => _position;
  String? get lastError => _lastError;

  bool get hasPrevious => hasTrack && _currentIndex > 0;
  bool get hasNext => hasTrack && _currentIndex + 1 < _surahs.length;

  int get sleepSecondsRemaining => _sleepSecondsRemaining;
  bool get stopAtEndOfSurah => _stopAtEndOfSurah;
  bool get hasSleepTimer => _sleepSecondsRemaining > 0 || _stopAtEndOfSurah;

  double get progress {
    if (_duration.inMilliseconds <= 0) return 0.0;
    return (_position.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0);
  }

  /// Starts playing a reciter/moshaf/surah queue (or keeps playing seamlessly if identical).
  Future<void> playQueue({
    required ReciterInfo reciter,
    ReciterMoshaf? moshaf,
    required List<SurahInfo> surahs,
    required int initialIndex,
    bool forceRestart = false,
  }) async {
    if (surahs.isEmpty) return;
    final targetMoshaf = moshaf ?? reciter.primaryMoshaf;
    final clampedIndex = initialIndex.clamp(0, surahs.length - 1);
    final targetSurah = surahs[clampedIndex];

    final isSameTrack = !forceRestart &&
        _reciter?.id == reciter.id &&
        _moshaf?.id == targetMoshaf.id &&
        currentSurah?.number == targetSurah.number;

    _reciter = reciter;
    _moshaf = targetMoshaf;
    _surahs = surahs;
    _currentIndex = clampedIndex;

    if (isSameTrack) {
      if (!_isPlaying) {
        await resume();
      } else {
        notifyListeners();
      }
      return;
    }

    await _playCurrentInternal();
  }

  Future<void> _playCurrentInternal() async {
    final surah = currentSurah;
    final activeMoshaf = moshaf;
    final activeReciter = _reciter;
    if (surah == null || activeMoshaf == null || activeReciter == null) return;

    _position = Duration.zero;
    _duration = Duration.zero;
    _isBuffering = true;
    _lastError = null;
    notifyListeners();

    QuranRepository.instance.updateLastListened(
      reciter: activeReciter,
      surah: surah,
    );

    try {
      await _player.play(UrlSource(activeMoshaf.surahAudioUrl(surah.number)));
      await _player.setPlaybackRate(_playbackRate);
    } catch (_) {
      _isBuffering = false;
      _isPlaying = false;
      _lastError = 'Impossible de charger ce flux audio.';
      notifyListeners();
    }
  }

  Future<void> togglePlayPause() async {
    if (!hasTrack) return;
    if (_isPlaying) {
      await pause();
    } else {
      await resume();
    }
  }

  Future<void> pause() async {
    if (!_isPlaying) return;
    await _player.pause();
    _isPlaying = false;
    notifyListeners();
  }

  Future<void> resume() async {
    if (!hasTrack) return;
    await _player.resume();
    _isPlaying = true;
    notifyListeners();
  }

  Future<void> seek(Duration position) async {
    await _player.seek(position);
    _position = position;
    notifyListeners();
  }

  Future<void> seekRelative(int deltaSeconds) async {
    final maxSec = _duration.inSeconds > 0 ? _duration.inSeconds : 0;
    final target = (_position.inSeconds + deltaSeconds).clamp(0, maxSec);
    await seek(Duration(seconds: target));
  }

  Future<void> previous() async {
    if (!hasPrevious) return;
    _currentIndex--;
    await _playCurrentInternal();
  }

  Future<void> next() async {
    if (!hasNext) return;
    _currentIndex++;
    await _playCurrentInternal();
  }

  void toggleLoop() {
    _isLooping = !_isLooping;
    notifyListeners();
  }

  Future<void> cycleSpeed() async {
    const speeds = [0.75, 1.0, 1.25, 1.5];
    final nextIdx = (speeds.indexOf(_playbackRate) + 1) % speeds.length;
    _playbackRate = speeds[nextIdx];
    await _player.setPlaybackRate(_playbackRate);
    notifyListeners();
  }

  void setSleepTimerMinutes(int minutes) {
    _sleepTimer?.cancel();
    _stopAtEndOfSurah = false;
    _sleepSecondsRemaining = minutes * 60;
    if (minutes > 0) {
      _sleepTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (_sleepSecondsRemaining <= 1) {
          t.cancel();
          _sleepSecondsRemaining = 0;
          pause();
        } else {
          _sleepSecondsRemaining--;
          notifyListeners();
        }
      });
    }
    notifyListeners();
  }

  void setSleepAtEndOfSurah() {
    _sleepTimer?.cancel();
    _sleepSecondsRemaining = 0;
    _stopAtEndOfSurah = true;
    notifyListeners();
  }

  void cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepSecondsRemaining = 0;
    _stopAtEndOfSurah = false;
    notifyListeners();
  }

  /// Stops audio completely and dismisses the floating MiniPlayerBar.
  Future<void> stopAndDismiss() async {
    _sleepTimer?.cancel();
    await _player.stop();
    _reciter = null;
    _moshaf = null;
    _surahs = const [];
    _currentIndex = 0;
    _isPlaying = false;
    _isBuffering = false;
    _position = Duration.zero;
    _duration = Duration.zero;
    _sleepSecondsRemaining = 0;
    _stopAtEndOfSurah = false;
    notifyListeners();
  }
}
