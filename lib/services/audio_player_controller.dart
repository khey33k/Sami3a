import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/quran_models.dart';
import 'audio_backend.dart';
import 'quran_repository.dart';
import 'surah_timing_service.dart';

/// Pre-split verse payload used by the Apple Music Synced Lyrics view and Mini-Player Live Verse Ribbon.
class SyncedVerseData {
  final int ayahNumber;
  final int globalNumber;
  final String textArabic;
  final List<String> words;
  final String french;

  const SyncedVerseData({
    required this.ayahNumber,
    required this.globalNumber,
    required this.textArabic,
    required this.words,
    required this.french,
  });
}

/// Global persistent audio playback controller powering:
/// - Background-safe HTMLAudioElement + Lock Screen MediaSession (never stops when leaving Safari!)
/// - 3-tier millisecond word-by-word & verse-by-verse recitation synchronization
/// - Apple Music Full-Screen Player + Floating Mini-Player + Live Current Verse Ribbon
class AudioPlayerController extends ChangeNotifier {
  AudioPlayerController._() {
    _backend.setMediaSessionCallbacks(
      onPlay: resume,
      onPause: pause,
      onNext: next,
      onPrevious: previous,
      onSeekTo: seek,
    );

    _backend.onDurationChanged.listen((d) {
      _duration = d;
      _maybeBuildFallbackTimeline();
      _updateLiveWordTracking();
      notifyListeners();
    });

    _backend.onPositionChanged.listen((p) {
      _position = p;
      positionNotifier.value = p;
      _updateLiveWordTracking();
    });

    _backend.onPlayingChanged.listen((playing) {
      _isPlaying = playing;
      if (playing) {
        _lastError = null;
      }
      notifyListeners();
    });

    _backend.onBufferingChanged.listen((buf) {
      _isBuffering = buf;
      notifyListeners();
    });

    _backend.onError.listen((err) {
      _lastError = err;
      _isBuffering = false;
      _isPlaying = false;
      notifyListeners();
    });

    _backend.onComplete.listen((_) {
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

  final Sami3aAudioBackend _backend = Sami3aAudioBackend();
  int _loadGeneration = 0;

  /// High-frequency granular notifiers so scrubber/progress/word highlights update
  /// without rebuilding entire screens or BackdropFilter chrome 11x/sec!
  final ValueNotifier<Duration> positionNotifier = ValueNotifier(Duration.zero);
  final ValueNotifier<({int ayah, int word})> activeWordNotifier =
      ValueNotifier((ayah: 1, word: 0));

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

  // Live synced Surah verses & word-by-word pointer
  List<SyncedVerseData> _verses = const [];
  List<int> _wordCountsPerVerse = const [];
  SurahSyncTimeline? _timeline;
  int _activeAyahNumber = 1;
  int _activeWordIndex = 0;
  double _activeVerseProgress = 0.0;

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

  List<SyncedVerseData> get verses => _verses;
  SurahSyncTimeline? get syncTimeline => _timeline;
  int get activeAyahNumber => _activeAyahNumber;
  int get activeWordIndex => _activeWordIndex;
  double get activeVerseProgress => _activeVerseProgress;

  SyncedVerseData? get currentVerseData {
    if (_verses.isEmpty) return null;
    final idx = (_activeAyahNumber - 1).clamp(0, _verses.length - 1);
    return _verses[idx];
  }

  double get progress {
    if (_duration.inMilliseconds <= 0) return 0.0;
    return (_position.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0);
  }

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

    final gen = ++_loadGeneration;
    _position = Duration.zero;
    positionNotifier.value = Duration.zero;
    _duration = Duration.zero;
    _isBuffering = true;
    _lastError = null;
    _timeline = null;
    _activeAyahNumber = 1;
    _activeWordIndex = 0;
    _activeVerseProgress = 0.0;
    activeWordNotifier.value = (ayah: 1, word: 0);

    // 1. Immediately populate verses from our 100% offline engine so UI is instant!
    _loadOfflineVersesSync(surah.number);
    notifyListeners();

    QuranRepository.instance.updateLastListened(
      reciter: activeReciter,
      surah: surah,
    );

    // 2. Start playback IMMEDIATELY inside the user's click gesture (critical for iOS Safari!).
    // Wait: if we have a cached Studio timeline with syncedAudioUrl, use it right away!
    final defaultUrl = activeMoshaf.surahAudioUrl(surah.number);
    final title = '${surah.number}. ${surah.englishName} · ${surah.nameArabic}';

    // Launch audio immediately on user gesture
    unawaited(_backend.playUrl(
      defaultUrl,
      title: title,
      artist: activeReciter.name,
      album: 'Sami3a · ${activeMoshaf.name}',
      artworkAsset: activeReciter.photoAsset,
      artworkUrl: activeReciter.photoUrl,
      playbackRate: _playbackRate,
    ));

    // 3. Fetch millisecond word/verse timestamps in parallel (never blocks audio start!)
    final verseWordLists = _verses.map((v) => v.words).toList();
    final fetchedTimeline = await SurahTimingService.instance.fetchTimeline(
      reciter: activeReciter,
      moshaf: activeMoshaf,
      surahNumber: surah.number,
      verseWords: verseWordLists,
    );
    if (gen != _loadGeneration) return;

    if (fetchedTimeline != null) {
      _timeline = fetchedTimeline;
      // If Tier-1 Studio Word Segments provided its exact aligned Quran.com audio URL
      // and it differs from MP3Quran's server, seamlessly switch to keep exact ms word sync!
      final syncedUrl = fetchedTimeline.syncedAudioUrl;
      if (syncedUrl != null &&
          syncedUrl.isNotEmpty &&
          syncedUrl != defaultUrl &&
          _position.inSeconds < 6) {
        final resumePos = _position;
        await _backend.playUrl(
          syncedUrl,
          title: title,
          artist: activeReciter.name,
          album: 'Sami3a · ${activeMoshaf.name}',
          artworkAsset: activeReciter.photoAsset,
          artworkUrl: activeReciter.photoUrl,
          playbackRate: _playbackRate,
        );
        if (gen == _loadGeneration && resumePos.inMilliseconds > 300) {
          await _backend.seek(resumePos);
        }
      }
      _updateLiveWordTracking();
      notifyListeners();
    } else {
      _maybeBuildFallbackTimeline();
      _updateLiveWordTracking();
      notifyListeners();
    }
  }

  void _loadOfflineVersesSync(int surahNumber) {
    final entries = QuranRepository.instance.engine.ayahsForSurah(surahNumber);
    _verses = entries.map((e) {
      final words = e.textUthmani
          .trim()
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .toList();
      return SyncedVerseData(
        ayahNumber: e.numberInSurah,
        globalNumber: e.globalNumber,
        textArabic: e.textUthmani,
        words: words,
        french: e.frenchTranslation ?? '',
      );
    }).toList();
    _wordCountsPerVerse = _verses.map((v) => v.words.length).toList();
  }

  void _maybeBuildFallbackTimeline() {
    final surah = currentSurah;
    if (surah == null || _verses.isEmpty || _duration.inMilliseconds <= 0) return;
    if (_timeline != null &&
        _timeline!.tier != SyncPrecisionTier.estimatedProportional) {
      return;
    }
    _timeline = SurahTimingService.instance.buildProportionalTimeline(
      surahNumber: surah.number,
      totalDuration: _duration,
      verseWords: _verses.map((v) => v.words).toList(),
    );
  }

  void _updateLiveWordTracking() {
    final tl = _timeline;
    if (tl == null || _verses.isEmpty) return;
    final hit = tl.locate(
      _position.inMilliseconds,
      wordCountsPerVerse: _wordCountsPerVerse,
    );
    if (hit != null) {
      final nextAyah = hit.ayahNumber.clamp(1, _verses.length);
      final maxW = (_verses[nextAyah - 1].words.length - 1).clamp(0, 999);
      final nextWord = hit.wordIndex.clamp(0, maxW);
      _activeAyahNumber = nextAyah;
      _activeWordIndex = nextWord;
      _activeVerseProgress = hit.verseProgress;
      final prev = activeWordNotifier.value;
      if (prev.ayah != nextAyah || prev.word != nextWord) {
        activeWordNotifier.value = (ayah: nextAyah, word: nextWord);
      }
    }
  }

  /// Jumps directly to a specific verse (and optional word) when user taps Lyrics!
  Future<void> seekToVerse(int ayahNumber, {int? wordIndex}) async {
    final tl = _timeline;
    if (tl == null || tl.verses.isEmpty) return;
    final vSpan = tl.verses.where((v) => v.ayahNumber == ayahNumber).firstOrNull;
    if (vSpan == null) return;

    int targetMs = vSpan.startMs;
    if (wordIndex != null && vSpan.words.isNotEmpty) {
      final wSpan = vSpan.words.where((w) => w.wordIndex == wordIndex).firstOrNull;
      if (wSpan != null) {
        targetMs = wSpan.startMs;
      }
    }
    await seek(Duration(milliseconds: targetMs));
    if (!_isPlaying) {
      await resume();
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
    await _backend.pause();
    _isPlaying = false;
    notifyListeners();
  }

  Future<void> resume() async {
    if (!hasTrack) return;
    await _backend.resume();
  }

  Future<void> seek(Duration position) async {
    await _backend.seek(position);
    _position = position;
    positionNotifier.value = position;
    _updateLiveWordTracking();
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
    await _backend.setPlaybackRate(_playbackRate);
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

  Future<void> stopAndDismiss() async {
    _loadGeneration++;
    _sleepTimer?.cancel();
    await _backend.stop();
    _reciter = null;
    _moshaf = null;
    _surahs = const [];
    _verses = const [];
    _timeline = null;
    _currentIndex = 0;
    _isPlaying = false;
    _isBuffering = false;
    _position = Duration.zero;
    positionNotifier.value = Duration.zero;
    _duration = Duration.zero;
    activeWordNotifier.value = (ayah: 1, word: 0);
    _sleepSecondsRemaining = 0;
    _stopAtEndOfSurah = false;
    notifyListeners();
  }
}
