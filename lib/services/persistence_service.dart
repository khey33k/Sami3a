import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/spiritual_playlists.dart';
import '../models/quran_models.dart';
import 'offline_audio_cache.dart';

/// Persists Sami3a history, favorites, last read verse, Academy stats,
/// reader settings, and Whisper/Reciter AI configuration across sessions.
class PersistenceService {
  PersistenceService._();
  static final PersistenceService instance = PersistenceService._();

  static const _kHistory = 'sami3a_history_v2';
  static const _kLastRead = 'sami3a_last_read_v1';
  static const _kAcademyStats = 'sami3a_academy_stats_v1';
  static const _kReaderFontSize = 'sami3a_reader_font_size';
  static const _kReaderShowPhonetic = 'sami3a_reader_phonetic';
  static const _kReaderShowFrench = 'sami3a_reader_french';
  static const _kReaderShowTajwid = 'sami3a_reader_tajwid';
  static const _kReaderMushafMode = 'sami3a_reader_mushaf_mode';
  static const _kReaderThemeMode = 'sami3a_reader_theme_mode';
  static const _kReaderAudioEdition = 'sami3a_reader_audio_edition';
  static const _kFavoriteReciters = 'sami3a_fav_reciters_v1';
  static const _kFavoriteSurahs = 'sami3a_fav_surahs_v1';
  static const _kLastListened = 'sami3a_last_listened_v1';
  static const _kUserPlaylists = 'sami3a_user_playlists_v1';
  static const _kDownloadedSurahs = 'sami3a_offline_audio_v1';
  static const _kKhatmaPlan = 'sami3a_khatma_plan_v1';
  static const _kReplayStats = 'sami3a_replay_stats_v1';
  static const _kDetectionMode = 'sami3a_detection_mode';
  static const _kWhisperProvider = 'sami3a_whisper_provider';
  static const _kWhisperApiKey = 'sami3a_whisper_api_key';
  static const _kWhisperCustomUrl = 'sami3a_whisper_custom_url';
  static const _kReciterApiUrl = 'sami3a_reciter_api_url';

  SharedPreferences? _prefs;

  Future<SharedPreferences?> _ensurePrefs() async {
    if (_prefs != null) return _prefs;
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
    return _prefs;
  }

  Future<void> saveRawHistory(List<Map<String, dynamic>> items) async {
    final p = await _ensurePrefs();
    await p?.setString(_kHistory, json.encode(items));
  }

  Future<List<Map<String, dynamic>>> loadRawHistory() async {
    final p = await _ensurePrefs();
    final raw = p?.getString(_kHistory);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = json.decode(raw) as List<dynamic>;
      return list.whereType<Map<String, dynamic>>().toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveLastRead(LastReadPosition pos) async {
    final p = await _ensurePrefs();
    await p?.setString(_kLastRead, json.encode(pos.toJson()));
  }

  Future<LastReadPosition?> loadLastRead() async {
    final p = await _ensurePrefs();
    final raw = p?.getString(_kLastRead);
    if (raw == null || raw.isEmpty) return null;
    try {
      return LastReadPosition.fromJson(json.decode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveAcademyStats(AcademyStats stats) async {
    final p = await _ensurePrefs();
    await p?.setString(_kAcademyStats, json.encode(stats.toJson()));
  }

  Future<AcademyStats> loadAcademyStats() async {
    final p = await _ensurePrefs();
    final raw = p?.getString(_kAcademyStats);
    if (raw == null || raw.isEmpty) return const AcademyStats();
    try {
      return AcademyStats.fromJson(json.decode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AcademyStats();
    }
  }

  Future<void> saveReaderPrefs({
    required double fontSize,
    required bool showPhonetic,
    required bool showFrench,
    bool? showTajwid,
    bool? isMushafMode,
    ReaderThemeMode? themeMode,
    String? audioEdition,
  }) async {
    final p = await _ensurePrefs();
    await p?.setDouble(_kReaderFontSize, fontSize);
    await p?.setBool(_kReaderShowPhonetic, showPhonetic);
    await p?.setBool(_kReaderShowFrench, showFrench);
    if (showTajwid != null) await p?.setBool(_kReaderShowTajwid, showTajwid);
    if (isMushafMode != null) await p?.setBool(_kReaderMushafMode, isMushafMode);
    if (themeMode != null) await p?.setInt(_kReaderThemeMode, themeMode.index);
    if (audioEdition != null) await p?.setString(_kReaderAudioEdition, audioEdition);
  }

  Future<({
    double fontSize,
    bool showPhonetic,
    bool showFrench,
    bool showTajwid,
    bool isMushafMode,
    ReaderThemeMode themeMode,
    String audioEdition,
  })> loadReaderPrefs() async {
    final p = await _ensurePrefs();
    final themeIdx =
        (p?.getInt(_kReaderThemeMode) ?? 0).clamp(0, ReaderThemeMode.values.length - 1);
    return (
      fontSize: p?.getDouble(_kReaderFontSize) ?? 28.0,
      showPhonetic: p?.getBool(_kReaderShowPhonetic) ?? true,
      showFrench: p?.getBool(_kReaderShowFrench) ?? true,
      showTajwid: p?.getBool(_kReaderShowTajwid) ?? false,
      isMushafMode: p?.getBool(_kReaderMushafMode) ?? false,
      themeMode: ReaderThemeMode.values[themeIdx],
      audioEdition: p?.getString(_kReaderAudioEdition) ?? 'ar.alafasy',
    );
  }

  Future<void> saveUserPlaylists(List<SpiritualPlaylist> playlists) async {
    final p = await _ensurePrefs();
    await p?.setString(
      _kUserPlaylists,
      json.encode(playlists.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<SpiritualPlaylist>> loadUserPlaylists() async {
    final p = await _ensurePrefs();
    final raw = p?.getString(_kUserPlaylists);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = json.decode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(SpiritualPlaylist.fromUserJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveDownloadedSurahs(List<DownloadedSurahEntry> entries) async {
    final p = await _ensurePrefs();
    await p?.setString(
      _kDownloadedSurahs,
      json.encode(entries.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<DownloadedSurahEntry>> loadDownloadedSurahs() async {
    final p = await _ensurePrefs();
    final raw = p?.getString(_kDownloadedSurahs);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = json.decode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(DownloadedSurahEntry.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveKhatmaPlan(KhatmaPlan plan) async {
    final p = await _ensurePrefs();
    await p?.setString(_kKhatmaPlan, json.encode(plan.toJson()));
  }

  Future<KhatmaPlan> loadKhatmaPlan() async {
    final p = await _ensurePrefs();
    final raw = p?.getString(_kKhatmaPlan);
    if (raw == null || raw.isEmpty) return const KhatmaPlan();
    try {
      return KhatmaPlan.fromJson(json.decode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const KhatmaPlan();
    }
  }

  Future<void> saveReplayStats(ListeningReplayStats stats) async {
    final p = await _ensurePrefs();
    await p?.setString(_kReplayStats, json.encode(stats.toJson()));
  }

  Future<ListeningReplayStats> loadReplayStats() async {
    final p = await _ensurePrefs();
    final raw = p?.getString(_kReplayStats);
    if (raw == null || raw.isEmpty) return const ListeningReplayStats();
    try {
      return ListeningReplayStats.fromJson(json.decode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const ListeningReplayStats();
    }
  }

  Future<void> saveFavoriteReciters(Set<int> ids) async {
    final p = await _ensurePrefs();
    await p?.setStringList(_kFavoriteReciters, ids.map((e) => '$e').toList());
  }

  Future<Set<int>> loadFavoriteReciters() async {
    final p = await _ensurePrefs();
    final list = p?.getStringList(_kFavoriteReciters) ?? const [];
    return list.map(int.tryParse).whereType<int>().toSet();
  }

  Future<void> saveFavoriteSurahs(Set<int> surahNumbers) async {
    final p = await _ensurePrefs();
    await p?.setStringList(_kFavoriteSurahs, surahNumbers.map((e) => '$e').toList());
  }

  Future<Set<int>> loadFavoriteSurahs() async {
    final p = await _ensurePrefs();
    final list = p?.getStringList(_kFavoriteSurahs) ?? const [];
    return list.map(int.tryParse).whereType<int>().toSet();
  }

  Future<void> saveLastListened({
    required int reciterId,
    required String reciterName,
    required int surahNumber,
    required String surahName,
  }) async {
    final p = await _ensurePrefs();
    await p?.setString(
      _kLastListened,
      json.encode({
        'rid': reciterId,
        'rname': reciterName,
        'sn': surahNumber,
        'sname': surahName,
      }),
    );
  }

  Future<({int reciterId, String reciterName, int surahNumber, String surahName})?>
      loadLastListened() async {
    final p = await _ensurePrefs();
    final raw = p?.getString(_kLastListened);
    if (raw == null || raw.isEmpty) return null;
    try {
      final m = json.decode(raw) as Map<String, dynamic>;
      return (
        reciterId: (m['rid'] as num).toInt(),
        reciterName: (m['rname'] as String?) ?? '',
        surahNumber: (m['sn'] as num).toInt(),
        surahName: (m['sname'] as String?) ?? '',
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveAiConfig({
    required DetectionMode detectionMode,
    required WhisperProvider whisperProvider,
    required String apiKey,
    required String customWhisperUrl,
    required String reciterApiUrl,
  }) async {
    final p = await _ensurePrefs();
    await p?.setInt(_kDetectionMode, detectionMode.index);
    await p?.setInt(_kWhisperProvider, whisperProvider.index);
    await p?.setString(_kWhisperApiKey, apiKey.trim());
    await p?.setString(_kWhisperCustomUrl, customWhisperUrl.trim());
    await p?.setString(_kReciterApiUrl, reciterApiUrl.trim());
  }

  Future<({
    DetectionMode detectionMode,
    WhisperProvider whisperProvider,
    String apiKey,
    String customWhisperUrl,
    String reciterApiUrl,
  })> loadAiConfig() async {
    final p = await _ensurePrefs();
    final dmIdx = (p?.getInt(_kDetectionMode) ?? 0).clamp(0, DetectionMode.values.length - 1);
    final wpIdx =
        (p?.getInt(_kWhisperProvider) ?? 0).clamp(0, WhisperProvider.values.length - 1);
    return (
      detectionMode: DetectionMode.values[dmIdx],
      whisperProvider: WhisperProvider.values[wpIdx],
      apiKey: p?.getString(_kWhisperApiKey) ?? '',
      customWhisperUrl: p?.getString(_kWhisperCustomUrl) ?? '',
      reciterApiUrl: p?.getString(_kReciterApiUrl) ?? '',
    );
  }
}
