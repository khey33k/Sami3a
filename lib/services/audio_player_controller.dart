import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/quran_models.dart';
import 'audio_backend.dart';
import 'quran_repository.dart';
import 'surah_timing_service.dart';

/// Pre-split verse payload used by the Apple Music Synced Lyrics view and Mini-Player Live Verse Ribbon.
/// `ayahNumber == 0` represents the live Basmala intro on Surahs 2..114 (except Surah 9).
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

  bool get isBasmala => ayahNumber == 0;
}

/// Global persistent audio playback controller powering:
/// - Background-safe HTMLAudioElement + Lock Screen MediaSession (never stops when leaving Safari!)
/// - 3-tier millisecond word-by-word & verse-by-verse recitation synchronization
/// - Direct deterministic Studio MP3 launch (zero audio/timeline mismatch!)
/// - Granular positionNotifier & activeWordNotifier for locked 60/120fps UI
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
      // If a direct Studio CDN URL failed right at startup, seamlessly fall back to MP3Quran!
      if (_triedStudioUrl &&
          _fallbackMp3QuranUrl != null &&
          _activeAudioUrl != _fallbackMp3QuranUrl &&
          _position.inSeconds < 2) {
        _fallbackToMp3QuranAudio();
        return;
      }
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

  /// Subtle default visual anticipation (+70ms) compensating browser/iOS audio output buffer lag.
  static const int _defaultPipelineLeadMs = 70;

  final Sami3aAudioBackend _backend = Sami3aAudioBackend();
  int _loadGeneration = 0;

  /// High-frequency granular notifiers so scrubber/progress/word highlights update
  /// without rebuilding entire screens or BackdropFilter chrome!
  final ValueNotifier<Duration> positionNotifier = ValueNotifier(Duration.zero);
  final ValueNotifier<({int ayah, int word})> activeWordNotifier =
      ValueNotifier((ayah: 1, word: 0));

  ReciterInfo? _reciter;
  ReciterMoshaf? _moshaf;
  List<SurahInfo> _surahs = const [];
  int _currentIndex = 0;

  String _activeAudioUrl = '';
  String? _fallbackMp3QuranUrl;
  bool _triedStudioUrl = false;

  bool _isPlaying = false;
  bool _isBuffering = false;
  bool _isLooping = false;
  double _playbackRate = 1.0;
  int _userSyncOffsetMs = 0; // Fine-tune offset (-2000..+2000ms) for Bluetooth / personal preference
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  String? _lastError;

  // Live synced Surah verses & word-by-word pointer
  List<SyncedVerseData> _verses = const [];
  Map<int, int> _wordCountByAyah = const {};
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
  int get userSyncOffsetMs => _userSyncOffsetMs;
  Duration get duration => _duration;
  Duration get position => _position;
  String? get lastError => _lastError;

  bool get hasPrevious => hasTrack && _currentIndex > 0;
  bool get hasNext => hasTrack && _currentIndex + 1 < _surahs.length;

  int get sleepSecondsRemaining => _sleepSecondsRemaining;
  bool get stopAtEndOfSurah => _stopAtEndOfSurah;
  bool get hasSleepTimer => _sleepSecondsRemaining > 0 || _stopAtEndOfSurah;

  List<SyncedVerseData> get verses => _verses;
  bool get hasBasmalaItem => _verses.isNotEmpty && _verses.first.isBasmala;
  int get totalVerseCount => hasBasmalaItem ? _verses.length - 1 : _verses.length;
  SurahSyncTimeline? get syncTimeline => _timeline;
  int get activeAyahNumber => _activeAyahNumber;
  int get activeWordIndex => _activeWordIndex;
  double get activeVerseProgress => _activeVerseProgress;

  SyncedVerseData? get currentVerseData {
    if (_verses.isEmpty) return null;
    if (_activeAyahNumber == 0 && hasBasmalaItem) {
      return _verses.first;
    }
    final offset = hasBasmalaItem ? 1 : 0;
    final idx = (offset + _activeAyahNumber - 1).clamp(0, _verses.length - 1);
    return _verses[idx];
  }

  double get progress {
    if (_duration.inMilliseconds <= 0) return 0.0;
    return (_position.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0);
  }

  void setUserSyncOffsetMs(int offsetMs) {
    final clamped = offsetMs.clamp(-2000, 2000);
    if (_userSyncOffsetMs == clamped) return;
    _userSyncOffsetMs = clamped;
    _updateLiveWordTracking();
    notifyListeners();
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

    // 1. Immediately populate cleaned Uthmani verses (Waqf merged + Basmala stripped from v.1!)
    final spokenVerseWords = _loadOfflineVersesSync(surah.number, includeBasmalaRow: false);
    notifyListeners();

    QuranRepository.instance.updateLastListened(
      reciter: activeReciter,
      surah: surah,
    );

    // 2. Resolve deterministic exact audio URL SYNCHRONOUSLY inside user's tap gesture!
    // For all 13 Studio word-segment reciters, starts directly on the exact Quran.com/QDC MP3
    // with ZERO mid-playback reload and 100% Audio == Timeline lock!
    final mp3qUrl = activeMoshaf.surahAudioUrl(surah.number);
    final preferredUrl = SurahTimingService.instance.resolvePreferredAudioUrl(
      reciter: activeReciter,
      moshaf: activeMoshaf,
      surahNumber: surah.number,
    );
    _activeAudioUrl = preferredUrl;
    _fallbackMp3QuranUrl = mp3qUrl;
    _triedStudioUrl = preferredUrl != mp3qUrl;

    final title = '${surah.number}. ${surah.englishName} · ${surah.nameArabic}';

    unawaited(_backend.playUrl(
      preferredUrl,
      title: title,
      artist: activeReciter.name,
      album: 'Sami3a · ${activeMoshaf.name}',
      artworkAsset: activeReciter.photoAsset,
      artworkUrl: activeReciter.photoUrl,
      playbackRate: _playbackRate,
    ));

    // 3. Fetch exact millisecond timeline for `_activeAudioUrl` in parallel
    final fetchedTimeline = await SurahTimingService.instance.fetchTimeline(
      reciter: activeReciter,
      moshaf: activeMoshaf,
      surahNumber: surah.number,
      verseWords: spokenVerseWords,
      playingAudioUrl: _activeAudioUrl,
    );
    if (gen != _loadGeneration) return;

    if (fetchedTimeline != null) {
      _applyTimeline(surah.number, fetchedTimeline);
    } else {
      _maybeBuildFallbackTimeline();
      _updateLiveWordTracking();
      notifyListeners();
    }
  }

  Future<void> _fallbackToMp3QuranAudio() async {
    final surah = currentSurah;
    final activeMoshaf = moshaf;
    final activeReciter = _reciter;
    final fallback = _fallbackMp3QuranUrl;
    if (surah == null || activeMoshaf == null || activeReciter == null || fallback == null) {
      return;
    }

    final gen = _loadGeneration;
    _triedStudioUrl = false;
    _activeAudioUrl = fallback;
    _timeline = null;

    final title = '${surah.number}. ${surah.englishName} · ${surah.nameArabic}';
    unawaited(_backend.playUrl(
      fallback,
      title: title,
      artist: activeReciter.name,
      album: 'Sami3a · ${activeMoshaf.name}',
      artworkAsset: activeReciter.photoAsset,
      artworkUrl: activeReciter.photoUrl,
      playbackRate: _playbackRate,
    ));

    final spokenWords = _verses
        .where((v) => !v.isBasmala)
        .map((v) => v.words)
        .toList();

    final mp3qTimeline = await SurahTimingService.instance.fetchTimeline(
      reciter: activeReciter,
      moshaf: activeMoshaf,
      surahNumber: surah.number,
      verseWords: spokenWords,
      playingAudioUrl: fallback,
    );
    if (gen != _loadGeneration) return;

    if (mp3qTimeline != null) {
      _applyTimeline(surah.number, mp3qTimeline);
    } else {
      _maybeBuildFallbackTimeline();
      _updateLiveWordTracking();
      notifyListeners();
    }
  }

  void _applyTimeline(int surahNumber, SurahSyncTimeline timeline) {
    _timeline = timeline;
    if (timeline.hasBasmalaSpan && !hasBasmalaItem) {
      _loadOfflineVersesSync(surahNumber, includeBasmalaRow: true);
    }
    _updateLiveWordTracking();
    notifyListeners();
  }

  List<List<String>> _loadOfflineVersesSync(
    int surahNumber, {
    required bool includeBasmalaRow,
  }) {
    final entries = QuranRepository.instance.engine.ayahsForSurah(surahNumber);
    final result = <SyncedVerseData>[];
    final wordCounts = <int, int>{};
    final spokenWordsOnly = <List<String>>[];

    if (includeBasmalaRow && surahNumber != 1 && surahNumber != 9) {
      result.add(const SyncedVerseData(
        ayahNumber: 0,
        globalNumber: 0,
        textArabic: 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
        words: QuranSyncTokenizer.basmalaWords,
        french: 'Au nom d\'Allah, le Tout Miséricordieux, le Très Miséricordieux.',
      ));
      wordCounts[0] = QuranSyncTokenizer.basmalaWords.length;
    }

    for (final e in entries) {
      final words = QuranSyncTokenizer.tokenizeVerse(
        e.textUthmani,
        surahNumber: surahNumber,
        ayahNumber: e.numberInSurah,
      );
      spokenWordsOnly.add(words);
      wordCounts[e.numberInSurah] = words.length;
      result.add(SyncedVerseData(
        ayahNumber: e.numberInSurah,
        globalNumber: e.globalNumber,
        textArabic: words.join(' '),
        words: words,
        french: e.frenchTranslation ?? '',
      ));
    }

    _verses = result;
    _wordCountByAyah = wordCounts;
    return spokenWordsOnly;
  }

  void _maybeBuildFallbackTimeline() {
    final surah = currentSurah;
    if (surah == null || _verses.isEmpty || _duration.inMilliseconds <= 0) return;
    if (_timeline != null &&
        _timeline!.tier != SyncPrecisionTier.estimatedProportional) {
      return;
    }
    final spokenWords =
        _verses.where((v) => !v.isBasmala).map((v) => v.words).toList();
    final fallbackTl = SurahTimingService.instance.buildProportionalTimeline(
      surahNumber: surah.number,
      totalDuration: _duration,
      verseWords: spokenWords,
    );
    _timeline = fallbackTl;
    if (fallbackTl.hasBasmalaSpan && !hasBasmalaItem) {
      _loadOfflineVersesSync(surah.number, includeBasmalaRow: true);
    }
  }

  void _updateLiveWordTracking() {
    final tl = _timeline;
    if (tl == null || _verses.isEmpty) return;

    // Effective timeline position includes default audio-pipeline visual lead + user fine-tune offset
    final effectiveMs = max(
      0,
      _position.inMilliseconds + _defaultPipelineLeadMs + _userSyncOffsetMs,
    );

    final hit = tl.locate(
      effectiveMs,
      wordCountByAyah: _wordCountByAyah,
    );
    if (hit != null) {
      final minAyah = hasBasmalaItem ? 0 : 1;
      final nextAyah = hit.ayahNumber.clamp(minAyah, totalVerseCount);
      final maxW = max(0, (_wordCountByAyah[nextAyah] ?? 1) - 1);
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

  /// Jumps directly to a specific verse (or Basmala if `ayahNumber == 0`) & optional word!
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
    await seek(Duration(milliseconds: max(0, targetMs)));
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
    _wordCountByAyah = const {};
    _timeline = null;
    _activeAudioUrl = '';
    _fallbackMp3QuranUrl = null;
    _triedStudioUrl = false;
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
