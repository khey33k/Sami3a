import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/quran_models.dart';
import 'quran_detection_engine.dart';

/// Verse details fetched on demand (French translation + phonetic transliteration).
class AyahEnrichment {
  final String french;
  final String transliteration;
  const AyahEnrichment({required this.french, required this.transliteration});
}

/// Centralized repository for Quran API calls, in-memory caching, and detection history.
class QuranRepository extends ChangeNotifier {
  QuranRepository._() {
    engine.loadOfflineCoreCorpus();
  }

  static final QuranRepository instance = QuranRepository._();

  final QuranDetectionEngine engine = QuranDetectionEngine();

  bool _isLoadingFullQuran = false;
  bool _hasLoadError = false;
  String? _loadErrorMessage;

  List<SurahInfo>? _surahsCache;
  final Map<int, List<Map<String, String>>> _surahDetailCache = {};
  final Map<int, AyahEnrichment> _ayahEnrichmentCache = {};
  final List<RecognitionHistoryItem> _history = [];

  bool get isLoadingFullQuran => _isLoadingFullQuran;
  bool get isFullQuranReady => engine.isFullQuranLoaded;
  bool get hasLoadError => _hasLoadError;
  String? get loadErrorMessage => _loadErrorMessage;
  List<RecognitionHistoryItem> get history => List.unmodifiable(_history);

  Future<void> ensureFullQuranLoaded({bool force = false}) async {
    if (engine.isFullQuranLoaded && !force) return;
    if (_isLoadingFullQuran) return;

    _isLoadingFullQuran = true;
    _hasLoadError = false;
    _loadErrorMessage = null;
    notifyListeners();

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
      } else {
        throw Exception('Format de données inattendu');
      }
    } catch (e) {
      _hasLoadError = true;
      _loadErrorMessage = 'Mode hors-ligne actif (sourates essentielles disponibles)';
    } finally {
      _isLoadingFullQuran = false;
      notifyListeners();
    }
  }

  Future<List<SurahInfo>> fetchSurahs() async {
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

  /// Fetches Uthmani Arabic, French Hamidullah translation, and transliteration for a surah.
  Future<List<Map<String, String>>> fetchSurahVerses(int surahNumber) async {
    if (_surahDetailCache.containsKey(surahNumber)) {
      return _surahDetailCache[surahNumber]!;
    }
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
    if (ayah.frenchTranslation != null && ayah.transliteration != null) {
      return AyahEnrichment(
        french: ayah.frenchTranslation!,
        transliteration: ayah.transliteration!,
      );
    }
    if (_ayahEnrichmentCache.containsKey(ayah.globalNumber)) {
      return _ayahEnrichmentCache[ayah.globalNumber];
    }
    try {
      final resp = await http
          .get(Uri.parse(
            'https://api.alquran.cloud/v1/ayah/${ayah.globalNumber}/editions/fr.hamidullah,en.transliteration',
          ))
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode != 200) return null;
      final list = json.decode(resp.body)['data'] as List<dynamic>;
      if (list.length >= 2) {
        final enrichment = AyahEnrichment(
          french: '${list[0]['text']}',
          transliteration: '${list[1]['text']}',
        );
        _ayahEnrichmentCache[ayah.globalNumber] = enrichment;
        return enrichment;
      }
    } catch (_) {
      // Non-blocking: UI gracefully falls back to Arabic text only
    }
    return null;
  }

  void addHistory(DetectionMatch match) {
    // Avoid duplicating the exact same verse consecutively
    _history.removeWhere((item) =>
        item.match.primaryAyah.globalNumber == match.primaryAyah.globalNumber &&
        !item.isFavorite);
    _history.insert(
      0,
      RecognitionHistoryItem(match: match, timestamp: DateTime.now()),
    );
    if (_history.length > 50) {
      _history.removeLast();
    }
    notifyListeners();
  }

  void toggleFavorite(int globalAyahNumber) {
    final idx = _history.indexWhere(
      (h) => h.match.primaryAyah.globalNumber == globalAyahNumber,
    );
    if (idx != -1) {
      _history[idx] = _history[idx].copyWith(isFavorite: !_history[idx].isFavorite);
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
    notifyListeners();
  }
}
