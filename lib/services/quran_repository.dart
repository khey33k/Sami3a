import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../data/spiritual_playlists.dart';
import '../models/quran_models.dart';
import 'offline_audio_cache.dart';
import 'on_device_whisper.dart';
import 'persistence_service.dart';
import 'quran_detection_engine.dart';
import 'surah_timing_service.dart';

/// Verse details fetched on demand (French translation + phonetic transliteration).
class AyahEnrichment {
  final String french;
  final String transliteration;
  const AyahEnrichment({required this.french, required this.transliteration});
}

/// Centralized repository for offline-first Quran data, Tafsir, persistence,
/// Academy progress, and AI Whisper / Reciter settings.
class QuranRepository extends ChangeNotifier {
  QuranRepository._() {
    engine.loadOfflineCoreCorpus();
  }

  static final QuranRepository instance = QuranRepository._();

  final QuranDetectionEngine engine = QuranDetectionEngine();
  final PersistenceService _persistence = PersistenceService.instance;

  bool _isLoadingFullQuran = false;
  bool _hasLoadError = false;
  bool _isOfflineBundleActive = false;
  bool _hydratedPersistence = false;
  String? _loadErrorMessage;

  List<SurahInfo>? _surahsCache;
  List<ReciterInfo>? _allRecitersCache;
  final Map<int, List<Map<String, String>>> _surahDetailCache = {};
  final Map<int, AyahEnrichment> _ayahEnrichmentCache = {};
  final Map<int, TafsirInfo> _tafsirCache = {};
  final List<RecognitionHistoryItem> _history = [];

  LastReadPosition? _lastRead;
  AcademyStats _academyStats = const AcademyStats();

  // Reader preferences
  double _readerFontSize = 28.0;
  bool _readerShowPhonetic = true;
  bool _readerShowFrench = true;
  bool _readerShowTajwid = false;
  bool _readerMushafMode = false;
  ReaderThemeMode _readerThemeMode = ReaderThemeMode.shazamDark;
  String _readerAudioEdition = 'ar.alafasy';

  // Favorites, Playlists, Offline Audio & Khatma
  Set<int> _favoriteReciterIds = {};
  Set<int> _favoriteSurahNumbers = {};
  ({int reciterId, String reciterName, int surahNumber, String surahName})? _lastListened;
  List<SpiritualPlaylist> _userPlaylists = [];
  List<DownloadedSurahEntry> _downloadedSurahs = [];
  KhatmaPlan _khatmaPlan = const KhatmaPlan();
  ListeningReplayStats _replayStats = const ListeningReplayStats();
  final OfflineAudioCacheBackend _offlineAudio = OfflineAudioCacheBackend();
  final ValueNotifier<Map<String, double>> downloadProgressNotifier = ValueNotifier(const {});

  // AI Detection / Whisper / Reciter configuration (zero-config on-device default!)
  DetectionMode _detectionMode = DetectionMode.hybridNative;
  WhisperProvider _whisperProvider = WhisperProvider.onDeviceTarteel;
  String _whisperApiKey = '';
  String _customWhisperUrl = '';
  String _reciterApiUrl = '';

  bool get isLoadingFullQuran => _isLoadingFullQuran;
  bool get isFullQuranReady => engine.isFullQuranLoaded;
  bool get isOfflineBundleActive => _isOfflineBundleActive;
  bool get hasLoadError => _hasLoadError;
  String? get loadErrorMessage => _loadErrorMessage;
  List<RecognitionHistoryItem> get history => List.unmodifiable(_history);

  LastReadPosition? get lastRead => _lastRead;
  AcademyStats get academyStats => _academyStats;
  double get readerFontSize => _readerFontSize;
  bool get readerShowPhonetic => _readerShowPhonetic;
  bool get readerShowFrench => _readerShowFrench;
  bool get readerShowTajwid => _readerShowTajwid;
  bool get readerMushafMode => _readerMushafMode;
  ReaderThemeMode get readerThemeMode => _readerThemeMode;
  String get readerAudioEdition => _readerAudioEdition;

  Set<int> get favoriteReciterIds => Set.unmodifiable(_favoriteReciterIds);
  Set<int> get favoriteSurahNumbers => Set.unmodifiable(_favoriteSurahNumbers);
  ({int reciterId, String reciterName, int surahNumber, String surahName})? get lastListened =>
      _lastListened;
  List<SpiritualPlaylist> get userPlaylists => List.unmodifiable(_userPlaylists);
  List<DownloadedSurahEntry> get downloadedSurahs => List.unmodifiable(_downloadedSurahs);
  KhatmaPlan get khatmaPlan => _khatmaPlan;
  ListeningReplayStats get replayStats => _replayStats;

  double get totalOfflineSizeMb =>
      _downloadedSurahs.fold<int>(0, (s, e) => s + e.sizeBytes) / (1024 * 1024);

  bool isSurahDownloaded(int moshafId, int surahNumber) =>
      _downloadedSurahs.any((e) => e.moshafId == moshafId && e.surahNumber == surahNumber);

  Future<String?> resolveOfflinePlayableUrl(String remoteUrl) async {
    return _offlineAudio.resolveCachedPlayableUrl(remoteUrl);
  }

  ReaderAudioReciter get currentReaderAudioReciter => kReaderAudioReciters.firstWhere(
        (r) => r.edition == _readerAudioEdition,
        orElse: () => kReaderAudioReciters.first,
      );

  DetectionMode get detectionMode => _detectionMode;
  WhisperProvider get whisperProvider => _whisperProvider;
  String get whisperApiKey => _whisperApiKey;
  String get customWhisperUrl => _customWhisperUrl;
  String get reciterApiUrl => _reciterApiUrl;

  bool get isWhisperConfigured {
    switch (_whisperProvider) {
      case WhisperProvider.onDeviceTarteel:
        return OnDeviceWhisperEngine.isSupported;
      case WhisperProvider.huggingfaceTarteel:
      case WhisperProvider.openaiWhisper:
        return _whisperApiKey.trim().isNotEmpty;
      case WhisperProvider.customServer:
        return _customWhisperUrl.trim().isNotEmpty;
    }
  }

  /// Hydrates local offline Quran asset + all persistent user state on app launch.
  Future<void> ensureFullQuranLoaded({bool force = false}) async {
    if (!_hydratedPersistence) {
      await _hydrateSettingsAndStats();
    }
    if (engine.isFullQuranLoaded && !force) return;
    if (_isLoadingFullQuran) return;

    _isLoadingFullQuran = true;
    _hasLoadError = false;
    _loadErrorMessage = null;
    notifyListeners();

    // 1. Offline-first: load bundled 114-surah / 6,236-ayah JSON asset!
    try {
      final rawAsset = await rootBundle.loadString('assets/quran_offline.json');
      final decoded = json.decode(rawAsset) as List<dynamic>;
      final surahs = engine.indexFromCompactBundle(decoded);
      _surahsCache = surahs;
      _isOfflineBundleActive = true;
      await _restorePersistedHistory();
      _isLoadingFullQuran = false;
      notifyListeners();
      return;
    } catch (_) {
      // Fall through to remote AlQuran.cloud API if asset unavailable (e.g. unit test)
    }

    // 2. Fallback: remote API download
    try {
      final results = await Future.wait([
        http
            .get(Uri.parse('https://api.alquran.cloud/v1/quran/quran-simple-clean'))
            .timeout(const Duration(seconds: 25)),
        http
            .get(Uri.parse('https://api.alquran.cloud/v1/quran/quran-uthmani'))
            .timeout(const Duration(seconds: 25)),
      ]);

      if (results[0].statusCode != 200 || results[1].statusCode != 200) {
        throw Exception('Réponse serveur invalide');
      }

      final sJson = json.decode(results[0].body) as Map<String, dynamic>;
      final uJson = json.decode(results[1].body) as Map<String, dynamic>;

      if (sJson['status'] == 'OK' && uJson['status'] == 'OK') {
        final sSurahs = sJson['data']['surahs'] as List<dynamic>;
        final uSurahs = uJson['data']['surahs'] as List<dynamic>;
        engine.indexFromAlQuranCloud(
          simpleSurahs: sSurahs,
          uthmaniSurahs: uSurahs,
        );
        _surahsCache ??= sSurahs
            .map((e) => SurahInfo.fromJson(e as Map<String, dynamic>))
            .toList();
        await _restorePersistedHistory();
      } else {
        throw Exception('Format de données inattendu');
      }
    } catch (_) {
      _hasLoadError = true;
      _loadErrorMessage = 'Mode hors-ligne actif (sourates essentielles disponibles)';
    } finally {
      _isLoadingFullQuran = false;
      notifyListeners();
    }
  }

  Future<void> _hydrateSettingsAndStats() async {
    _hydratedPersistence = true;
    final last = await _persistence.loadLastRead();
    final stats = await _persistence.loadAcademyStats();
    final reader = await _persistence.loadReaderPrefs();
    final ai = await _persistence.loadAiConfig();
    final favReciters = await _persistence.loadFavoriteReciters();
    final favSurahs = await _persistence.loadFavoriteSurahs();
    final lastListen = await _persistence.loadLastListened();
    final playlists = await _persistence.loadUserPlaylists();
    final downloads = await _persistence.loadDownloadedSurahs();
    final khatma = await _persistence.loadKhatmaPlan();
    final replay = await _persistence.loadReplayStats();

    _lastRead = last;
    _academyStats = stats;
    _readerFontSize = reader.fontSize;
    _readerShowPhonetic = reader.showPhonetic;
    _readerShowFrench = reader.showFrench;
    _readerShowTajwid = reader.showTajwid;
    _readerMushafMode = reader.isMushafMode;
    _readerThemeMode = reader.themeMode;
    _readerAudioEdition = reader.audioEdition;
    _favoriteReciterIds = favReciters;
    _favoriteSurahNumbers = favSurahs;
    _lastListened = lastListen;
    _userPlaylists = playlists;
    _downloadedSurahs = downloads;
    _khatmaPlan = khatma;
    _replayStats = replay;
    _detectionMode = ai.detectionMode;
    _whisperProvider = ai.whisperProvider;
    _whisperApiKey = ai.apiKey;
    _customWhisperUrl = ai.customWhisperUrl;
    _reciterApiUrl = ai.reciterApiUrl;
    notifyListeners();
  }

  Future<void> _restorePersistedHistory() async {
    if (_history.isNotEmpty) return;
    final raw = await _persistence.loadRawHistory();
    for (final item in raw) {
      final globalNum = (item['g'] as num?)?.toInt();
      if (globalNum == null) continue;
      final ayah = engine.ayahByGlobalNumber(globalNum);
      if (ayah == null) continue;
      final nextGlobal = (item['ng'] as num?)?.toInt();
      final nextAyah = nextGlobal != null ? engine.ayahByGlobalNumber(nextGlobal) : null;
      final stIdx = ((item['st'] as num?)?.toInt() ?? 0).clamp(0, MatchStrategy.values.length - 1);
      final srcIdx =
          ((item['src'] as num?)?.toInt() ?? 0).clamp(0, DetectionSource.values.length - 1);

      _history.add(RecognitionHistoryItem(
        match: DetectionMatch(
          primaryAyah: ayah,
          nextAyah: nextAyah,
          confidence: (item['c'] as num?)?.toDouble() ?? 0.9,
          strategy: MatchStrategy.values[stIdx],
          source: DetectionSource.values[srcIdx],
          matchedQuery: (item['q'] as String?) ?? '',
        ),
        timestamp: DateTime.fromMillisecondsSinceEpoch(
          (item['ts'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
        ),
        isFavorite: (item['fav'] as bool?) ?? false,
      ));
    }
  }

  Future<void> _persistHistory() async {
    await _persistence.saveRawHistory(_history.map((e) => e.toCompactJson()).toList());
  }

  Future<List<SurahInfo>> fetchSurahs() async {
    if (_surahsCache != null && _surahsCache!.isNotEmpty) {
      return _surahsCache!;
    }
    await ensureFullQuranLoaded();
    if (_surahsCache != null && _surahsCache!.isNotEmpty) {
      return _surahsCache!;
    }
    final resp = await http
        .get(Uri.parse('https://api.alquran.cloud/v1/surah'))
        .timeout(const Duration(seconds: 15));
    if (resp.statusCode != 200) {
      throw Exception('Impossible de charger les sourates');
    }
    final data = json.decode(resp.body)['data'] as List<dynamic>;
    _surahsCache = data
        .map((e) => SurahInfo.fromJson(e as Map<String, dynamic>))
        .toList();
    return _surahsCache!;
  }

  /// Offline-first Surah verses loader: immediately returns Uthmani + French from the
  /// local offline bundle, and enriches with phonetics online when available.
  Future<List<Map<String, String>>> fetchSurahVerses(int surahNumber) async {
    if (_surahDetailCache.containsKey(surahNumber)) {
      return _surahDetailCache[surahNumber]!;
    }

    await ensureFullQuranLoaded();
    final localAyahs = engine.ayahsForSurah(surahNumber);

    List<String> phonetics = const [];
    try {
      final phResp = await http
          .get(Uri.parse('https://api.alquran.cloud/v1/surah/$surahNumber/en.transliteration'))
          .timeout(const Duration(seconds: 8));
      if (phResp.statusCode == 200) {
        final phList = json.decode(phResp.body)['data']['ayahs'] as List<dynamic>;
        phonetics = phList.map((e) => '${e['text']}').toList();
      }
    } catch (_) {
      // Offline mode: continue smoothly with Arabic + French from local bundle!
    }

    if (localAyahs.isNotEmpty) {
      final verses = <Map<String, String>>[];
      for (int i = 0; i < localAyahs.length; i++) {
        final a = localAyahs[i];
        verses.add({
          'globalNumber': '${a.globalNumber}',
          'numberInSurah': '${a.numberInSurah}',
          'ar': a.textUthmani,
          'fr': a.frenchTranslation ?? '',
          'ph': i < phonetics.length ? phonetics[i] : (a.transliteration ?? ''),
        });
      }
      _surahDetailCache[surahNumber] = verses;
      return verses;
    }

    // Fallback full remote fetch
    final results = await Future.wait([
      http
          .get(Uri.parse('https://api.alquran.cloud/v1/surah/$surahNumber/quran-uthmani'))
          .timeout(const Duration(seconds: 15)),
      http
          .get(Uri.parse('https://api.alquran.cloud/v1/surah/$surahNumber/fr.hamidullah'))
          .timeout(const Duration(seconds: 15)),
      http
          .get(Uri.parse('https://api.alquran.cloud/v1/surah/$surahNumber/en.transliteration'))
          .timeout(const Duration(seconds: 15)),
    ]);

    final ar = json.decode(results[0].body)['data']['ayahs'] as List<dynamic>;
    final fr = json.decode(results[1].body)['data']['ayahs'] as List<dynamic>;
    final ph = json.decode(results[2].body)['data']['ayahs'] as List<dynamic>;

    final verses = <Map<String, String>>[];
    for (int i = 0; i < ar.length; i++) {
      verses.add({
        'globalNumber': '${ar[i]['number']}',
        'numberInSurah': '${ar[i]['numberInSurah'] ?? (i + 1)}',
        'ar': '${ar[i]['text']}',
        'fr': i < fr.length ? '${fr[i]['text']}' : '',
        'ph': i < ph.length ? '${ph[i]['text']}' : '',
      });
    }
    _surahDetailCache[surahNumber] = verses;
    return verses;
  }

  /// Fetches French translation + transliteration for a single matched ayah.
  Future<AyahEnrichment?> fetchAyahEnrichment(AyahEntry ayah) async {
    if (_ayahEnrichmentCache.containsKey(ayah.globalNumber)) {
      return _ayahEnrichmentCache[ayah.globalNumber];
    }
    String frText = ayah.frenchTranslation ?? '';
    String phText = ayah.transliteration ?? '';

    if (frText.isNotEmpty && phText.isNotEmpty) {
      return AyahEnrichment(french: frText, transliteration: phText);
    }

    try {
      final resp = await http
          .get(Uri.parse(
            'https://api.alquran.cloud/v1/ayah/${ayah.globalNumber}/editions/fr.hamidullah,en.transliteration',
          ))
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        final list = json.decode(resp.body)['data'] as List<dynamic>;
        if (list.length >= 2) {
          frText = '${list[0]['text']}';
          phText = '${list[1]['text']}';
          final enrichment = AyahEnrichment(french: frText, transliteration: phText);
          _ayahEnrichmentCache[ayah.globalNumber] = enrichment;
          return enrichment;
        }
      }
    } catch (_) {
      // Offline fallback: return local French translation if available
    }

    if (frText.isNotEmpty) {
      return AyahEnrichment(french: frText, transliteration: phText);
    }
    return null;
  }

  /// Fetches Tafsir Al-Muyassar + contextual revelation note for a verse.
  Future<TafsirInfo> fetchTafsir(AyahEntry ayah) async {
    if (_tafsirCache.containsKey(ayah.globalNumber)) {
      return _tafsirCache[ayah.globalNumber]!;
    }

    final surah = ayah.toSurahInfo();
    final revelationNote =
        'Sourate ${ayah.surahEnglishName} (${ayah.surahNameArabic}) — sourate ${surah.revelationLabelFr.toLowerCase()} n°${ayah.surahNumber}, comprenant ${ayah.totalAyahsInSurah} versets. Ce passage correspond au verset ${ayah.numberInSurah}.';

    String muyassar = '';
    String french = ayah.frenchTranslation ?? '';
    bool offlineFallback = false;

    try {
      final resp = await http
          .get(Uri.parse(
            'https://api.alquran.cloud/v1/ayah/${ayah.globalNumber}/editions/ar.muyassar,fr.hamidullah',
          ))
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final list = json.decode(resp.body)['data'] as List<dynamic>;
        if (list.isNotEmpty) muyassar = '${list[0]['text']}';
        if (list.length > 1 && french.isEmpty) french = '${list[1]['text']}';
      } else {
        offlineFallback = true;
      }
    } catch (_) {
      offlineFallback = true;
    }

    final info = TafsirInfo(
      arabicMuyassar: muyassar.isNotEmpty
          ? muyassar
          : 'التفسير الميسر غير متاح حالياً بدون اتصال بالإنترنت.',
      frenchTranslation: french,
      revelationNote: revelationNote,
      isFromCacheOrOffline: offlineFallback,
    );
    if (!offlineFallback) {
      _tafsirCache[ayah.globalNumber] = info;
    }
    return info;
  }

  void addHistory(DetectionMatch match) {
    final existingFav = isFavorite(match.primaryAyah.globalNumber);
    _history.removeWhere(
      (item) => item.match.primaryAyah.globalNumber == match.primaryAyah.globalNumber,
    );
    _history.insert(
      0,
      RecognitionHistoryItem(
        match: match,
        timestamp: DateTime.now(),
        isFavorite: existingFav,
      ),
    );
    if (_history.length > 60) {
      _history.removeLast();
    }
    _persistHistory();
    notifyListeners();
  }

  void toggleFavorite(int globalAyahNumber) {
    final idx = _history.indexWhere(
      (h) => h.match.primaryAyah.globalNumber == globalAyahNumber,
    );
    if (idx != -1) {
      _history[idx] = _history[idx].copyWith(isFavorite: !_history[idx].isFavorite);
      _persistHistory();
      notifyListeners();
    }
  }

  bool isFavorite(int globalAyahNumber) {
    return _history.any(
      (h) => h.match.primaryAyah.globalNumber == globalAyahNumber && h.isFavorite,
    );
  }

  void clearHistory() {
    _history.removeWhere((h) => !h.isFavorite);
    _persistHistory();
    notifyListeners();
  }

  Future<void> updateLastRead(SurahInfo surah, int ayahNumber) async {
    _lastRead = LastReadPosition(
      surahNumber: surah.number,
      surahEnglishName: surah.englishName,
      surahArabicName: surah.nameArabic,
      ayahNumber: ayahNumber,
      updatedAt: DateTime.now(),
    );
    await _persistence.saveLastRead(_lastRead!);
    notifyListeners();
  }

  /// Loads all 248+ official MP3Quran reciters (bundled offline + optional live refresh).
  Future<List<ReciterInfo>> fetchAllReciters({bool refreshFromApi = false}) async {
    if (_allRecitersCache != null && _allRecitersCache!.isNotEmpty && !refreshFromApi) {
      return _allRecitersCache!;
    }

    if (!refreshFromApi) {
      try {
        final raw = await rootBundle.loadString('assets/reciters_offline.json');
        final list = json.decode(raw) as List<dynamic>;
        _allRecitersCache = list
            .map((e) => ReciterInfo.fromCompactJson(e as Map<String, dynamic>))
            .where((r) => r.moshafs.isNotEmpty)
            .toList()
          ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        return _allRecitersCache!;
      } catch (_) {}
    }

    // Live refresh from MP3Quran v3 API (preserving bundled reciter portraits)
    final knownPhotos = <int, ({String? asset, String? url})>{};
    for (final existing in (_allRecitersCache ?? const <ReciterInfo>[])) {
      if (existing.hasPhoto) {
        knownPhotos[existing.id] = (asset: existing.photoAsset, url: existing.photoUrl);
      }
    }
    try {
      final results = await Future.wait([
        http
            .get(Uri.parse('https://mp3quran.net/api/v3/reciters?language=fr'))
            .timeout(const Duration(seconds: 15)),
        http
            .get(Uri.parse('https://mp3quran.net/api/v3/reciters?language=ar'))
            .timeout(const Duration(seconds: 15)),
      ]);
      if (results[0].statusCode == 200) {
        final frList = (json.decode(results[0].body)['reciters'] as List<dynamic>);
        final arMap = <int, String>{};
        if (results[1].statusCode == 200) {
          for (final r in (json.decode(results[1].body)['reciters'] as List<dynamic>)) {
            arMap[(r['id'] as num).toInt()] = (r['name'] as String?) ?? '';
          }
        }
        final parsed = <ReciterInfo>[];
        for (final raw in frList) {
          final r = raw as Map<String, dynamic>;
          final id = (r['id'] as num).toInt();
          final moshafs = <ReciterMoshaf>[];
          for (final mRaw in ((r['moshaf'] as List<dynamic>?) ?? const [])) {
            final m = mRaw as Map<String, dynamic>;
            final srv = (m['server'] as String?) ?? '';
            if (srv.isEmpty) continue;
            final sNums = '${m['surah_list'] ?? ''}'
                .split(',')
                .map((s) => int.tryParse(s.trim()))
                .whereType<int>()
                .toList();
            moshafs.add(ReciterMoshaf(
              id: (m['id'] as num?)?.toInt() ?? 0,
              name: (m['name'] as String?) ?? 'Hafs',
              serverUrl: srv.endsWith('/') ? srv : '$srv/',
              surahTotal: (m['surah_total'] as num?)?.toInt() ?? sNums.length,
              availableSurahs: sNums,
            ));
          }
          if (moshafs.isEmpty) continue;
          final photo = knownPhotos[id];
          parsed.add(ReciterInfo(
            id: id,
            key: 'mp3q_$id',
            name: (r['name'] as String?) ?? '',
            nameArabic: arMap[id] ?? '',
            style: moshafs.first.name,
            server: moshafs.first.serverUrl,
            photoAsset: photo?.asset,
            photoUrl: photo?.url,
            moshafs: moshafs,
          ));
        }
        parsed.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        if (parsed.isNotEmpty) {
          _allRecitersCache = parsed;
          return parsed;
        }
      }
    } catch (_) {}

    return _allRecitersCache ?? const [];
  }

  Future<void> toggleFavoriteReciter(int reciterId) async {
    final updated = {..._favoriteReciterIds};
    if (!updated.add(reciterId)) {
      updated.remove(reciterId);
    }
    _favoriteReciterIds = updated;
    await _persistence.saveFavoriteReciters(updated);
    notifyListeners();
  }

  bool isFavoriteReciter(int reciterId) => _favoriteReciterIds.contains(reciterId);

  Future<void> toggleFavoriteSurah(int surahNumber) async {
    final updated = {..._favoriteSurahNumbers};
    if (!updated.add(surahNumber)) {
      updated.remove(surahNumber);
    }
    _favoriteSurahNumbers = updated;
    await _persistence.saveFavoriteSurahs(updated);
    notifyListeners();
  }

  bool isFavoriteSurah(int surahNumber) => _favoriteSurahNumbers.contains(surahNumber);

  Future<void> updateLastListened({
    required ReciterInfo reciter,
    required SurahInfo surah,
  }) async {
    _lastListened = (
      reciterId: reciter.id,
      reciterName: reciter.name,
      surahNumber: surah.number,
      surahName: surah.englishName,
    );
    await _persistence.saveLastListened(
      reciterId: reciter.id,
      reciterName: reciter.name,
      surahNumber: surah.number,
      surahName: surah.englishName,
    );
    notifyListeners();
  }

  Future<void> updateReaderPrefs({
    double? fontSize,
    bool? showPhonetic,
    bool? showFrench,
    bool? showTajwid,
    bool? isMushafMode,
    ReaderThemeMode? themeMode,
    String? audioEdition,
  }) async {
    _readerFontSize = fontSize ?? _readerFontSize;
    _readerShowPhonetic = showPhonetic ?? _readerShowPhonetic;
    _readerShowFrench = showFrench ?? _readerShowFrench;
    _readerShowTajwid = showTajwid ?? _readerShowTajwid;
    _readerMushafMode = isMushafMode ?? _readerMushafMode;
    _readerThemeMode = themeMode ?? _readerThemeMode;
    _readerAudioEdition = audioEdition ?? _readerAudioEdition;
    await _persistence.saveReaderPrefs(
      fontSize: _readerFontSize,
      showPhonetic: _readerShowPhonetic,
      showFrench: _readerShowFrench,
      showTajwid: _readerShowTajwid,
      isMushafMode: _readerMushafMode,
      themeMode: _readerThemeMode,
      audioEdition: _readerAudioEdition,
    );
    notifyListeners();
  }

  // =========================================================================
  // USER CUSTOM PLAYLISTS
  // =========================================================================
  Future<void> addUserPlaylist(SpiritualPlaylist playlist) async {
    _userPlaylists = [playlist, ..._userPlaylists];
    await _persistence.saveUserPlaylists(_userPlaylists);
    notifyListeners();
  }

  Future<void> deleteUserPlaylist(String playlistId) async {
    _userPlaylists = _userPlaylists.where((p) => p.id != playlistId).toList();
    await _persistence.saveUserPlaylists(_userPlaylists);
    notifyListeners();
  }

  // =========================================================================
  // OFFLINE SURAH DOWNLOADS (CACHE STORAGE / AIRPLANE MODE)
  // =========================================================================
  Future<DownloadedSurahEntry> downloadSurahAudio({
    required ReciterInfo reciter,
    required ReciterMoshaf moshaf,
    required SurahInfo surah,
  }) async {
    final key = '${moshaf.id}_${surah.number}';
    final url = SurahTimingService.instance.resolvePreferredAudioUrl(
      reciter: reciter,
      moshaf: moshaf,
      surahNumber: surah.number,
    );

    final nextMap = Map<String, double>.from(downloadProgressNotifier.value);
    nextMap[key] = 0.05;
    downloadProgressNotifier.value = nextMap;

    try {
      final sizeBytes = await _offlineAudio.downloadAndStore(
        url,
        onProgress: (p) {
          final m = Map<String, double>.from(downloadProgressNotifier.value);
          m[key] = p;
          downloadProgressNotifier.value = m;
        },
      );

      final entry = DownloadedSurahEntry(
        reciterId: reciter.id,
        moshafId: moshaf.id,
        surahNumber: surah.number,
        reciterName: reciter.name,
        surahName: surah.englishName,
        url: url,
        sizeBytes: sizeBytes,
        downloadedAtMs: DateTime.now().millisecondsSinceEpoch,
      );

      _downloadedSurahs = [
        entry,
        ..._downloadedSurahs.where((e) => e.cacheKey != key),
      ];
      await _persistence.saveDownloadedSurahs(_downloadedSurahs);
      notifyListeners();
      return entry;
    } finally {
      final doneMap = Map<String, double>.from(downloadProgressNotifier.value);
      doneMap.remove(key);
      downloadProgressNotifier.value = doneMap;
    }
  }

  Future<void> removeDownloadedSurah(DownloadedSurahEntry entry) async {
    await _offlineAudio.removeCached(entry.url);
    _downloadedSurahs =
        _downloadedSurahs.where((e) => e.cacheKey != entry.cacheKey).toList();
    await _persistence.saveDownloadedSurahs(_downloadedSurahs);
    notifyListeners();
  }

  Future<void> clearAllOfflineAudio() async {
    await _offlineAudio.clearAll();
    _downloadedSurahs = [];
    await _persistence.saveDownloadedSurahs(_downloadedSurahs);
    notifyListeners();
  }

  // =========================================================================
  // KHATMA READING PLAN (604 MADINA MUSHAF PAGES)
  // =========================================================================
  Future<void> startKhatmaPlan(int targetDays) async {
    _khatmaPlan = KhatmaPlan(
      isActive: true,
      targetDays: targetDays.clamp(7, 365),
      completedPages: _khatmaPlan.completedPages,
      startEpochMs: _khatmaPlan.startEpochMs > 0
          ? _khatmaPlan.startEpochMs
          : DateTime.now().millisecondsSinceEpoch,
    );
    await _persistence.saveKhatmaPlan(_khatmaPlan);
    notifyListeners();
  }

  Future<void> markKhatmaPageRead(int pageNumber, {bool completed = true}) async {
    final p = pageNumber.clamp(1, KhatmaPlan.totalPages);
    final updated = {..._khatmaPlan.completedPages};
    if (completed) {
      updated.add(p);
    } else {
      updated.remove(p);
    }
    _khatmaPlan = _khatmaPlan.copyWith(
      isActive: true,
      completedPages: updated,
      startEpochMs: _khatmaPlan.startEpochMs > 0
          ? _khatmaPlan.startEpochMs
          : DateTime.now().millisecondsSinceEpoch,
    );
    await _persistence.saveKhatmaPlan(_khatmaPlan);
    notifyListeners();
  }

  Future<void> resetKhatmaPlan() async {
    _khatmaPlan = const KhatmaPlan();
    await _persistence.saveKhatmaPlan(_khatmaPlan);
    notifyListeners();
  }

  // =========================================================================
  // APPLE MUSIC REPLAY LISTENING TELEMETRY
  // =========================================================================
  Future<void> recordListeningSession({int? surahNumber, int? reciterId}) async {
    final nextSurahs = Map<int, int>.from(_replayStats.surahPlayCounts);
    if (surahNumber != null && surahNumber > 0) {
      nextSurahs[surahNumber] = (nextSurahs[surahNumber] ?? 0) + 1;
    }
    _replayStats = ListeningReplayStats(
      totalSeconds: _replayStats.totalSeconds,
      totalSessions: _replayStats.totalSessions + 1,
      surahPlayCounts: nextSurahs,
      reciterSeconds: _replayStats.reciterSeconds,
      dailySeconds: _replayStats.dailySeconds,
    );
    await _persistence.saveReplayStats(_replayStats);
    notifyListeners();
  }

  Future<void> recordListeningSeconds(int addedSeconds, {int? reciterId}) async {
    if (addedSeconds <= 0) return;
    final today = _todayKey();
    final nextRec = Map<int, int>.from(_replayStats.reciterSeconds);
    if (reciterId != null && reciterId > 0) {
      nextRec[reciterId] = (nextRec[reciterId] ?? 0) + addedSeconds;
    }
    final nextDaily = Map<String, int>.from(_replayStats.dailySeconds);
    nextDaily[today] = (nextDaily[today] ?? 0) + addedSeconds;
    // Keep last 90 daily buckets so storage stays tiny
    if (nextDaily.length > 90) {
      final sortedKeys = nextDaily.keys.toList()..sort();
      for (final oldKey in sortedKeys.take(nextDaily.length - 90)) {
        nextDaily.remove(oldKey);
      }
    }
    _replayStats = ListeningReplayStats(
      totalSeconds: _replayStats.totalSeconds + addedSeconds,
      totalSessions: _replayStats.totalSessions,
      surahPlayCounts: _replayStats.surahPlayCounts,
      reciterSeconds: nextRec,
      dailySeconds: nextDaily,
    );
    await _persistence.saveReplayStats(_replayStats);
    notifyListeners();
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  AcademyStats _bumpDailyStreak(AcademyStats s, int addedXp) {
    final today = _todayKey();
    int nextDaily = s.dailyStreak;
    if (s.lastActiveDay != today) {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final yKey =
          '${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';
      nextDaily = (s.lastActiveDay == yKey) ? (s.dailyStreak + 1) : 1;
    }
    return s.copyWith(
      xp: s.xp + addedXp,
      dailyStreak: nextDaily,
      lastActiveDay: today,
    );
  }

  Future<void> addAcademyXp(int amount) async {
    _academyStats = _bumpDailyStreak(_academyStats, amount);
    await _persistence.saveAcademyStats(_academyStats);
    notifyListeners();
  }

  Future<void> recordQuizAnswer({required bool correct, required int currentStreak}) async {
    final xpGain = correct ? (10 + (currentStreak >= 3 ? 5 : 0)) : 2;
    _academyStats = _bumpDailyStreak(_academyStats, xpGain).copyWith(
      totalAnswered: _academyStats.totalAnswered + 1,
      totalCorrect: _academyStats.totalCorrect + (correct ? 1 : 0),
      bestStreak: currentStreak > _academyStats.bestStreak
          ? currentStreak
          : _academyStats.bestStreak,
    );
    await _persistence.saveAcademyStats(_academyStats);
    notifyListeners();
  }

  Future<void> markLessonCompleted(String lessonId) async {
    final isNew = !_academyStats.completedLessons.contains(lessonId);
    final updated = {..._academyStats.completedLessons, lessonId};
    _academyStats = _bumpDailyStreak(_academyStats, isNew ? 25 : 0).copyWith(
      completedLessons: updated,
    );
    await _persistence.saveAcademyStats(_academyStats);
    notifyListeners();
  }

  Future<void> toggleMasteredLetter(String letter) async {
    final updated = {..._academyStats.masteredLetters};
    final added = updated.add(letter);
    if (!added) updated.remove(letter);
    _academyStats = _bumpDailyStreak(_academyStats, added ? 8 : 0).copyWith(
      masteredLetters: updated,
    );
    await _persistence.saveAcademyStats(_academyStats);
    notifyListeners();
  }

  Future<void> toggleMemorizedAyah(int globalAyahNumber) async {
    final updated = {..._academyStats.memorizedAyahs};
    final added = updated.add(globalAyahNumber);
    if (!added) updated.remove(globalAyahNumber);
    _academyStats = _bumpDailyStreak(_academyStats, added ? 30 : 0).copyWith(
      memorizedAyahs: updated,
    );
    await _persistence.saveAcademyStats(_academyStats);
    notifyListeners();
  }

  Future<void> updateAiConfig({
    DetectionMode? detectionMode,
    WhisperProvider? whisperProvider,
    String? apiKey,
    String? customWhisperUrl,
    String? reciterApiUrl,
  }) async {
    _detectionMode = detectionMode ?? _detectionMode;
    _whisperProvider = whisperProvider ?? _whisperProvider;
    _whisperApiKey = apiKey ?? _whisperApiKey;
    _customWhisperUrl = customWhisperUrl ?? _customWhisperUrl;
    _reciterApiUrl = reciterApiUrl ?? _reciterApiUrl;

    await _persistence.saveAiConfig(
      detectionMode: _detectionMode,
      whisperProvider: _whisperProvider,
      apiKey: _whisperApiKey,
      customWhisperUrl: _customWhisperUrl,
      reciterApiUrl: _reciterApiUrl,
    );
    notifyListeners();
  }
}
