import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/quran_models.dart';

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
  }) async {
    final p = await _ensurePrefs();
    await p?.setDouble(_kReaderFontSize, fontSize);
    await p?.setBool(_kReaderShowPhonetic, showPhonetic);
    await p?.setBool(_kReaderShowFrench, showFrench);
  }

  Future<({double fontSize, bool showPhonetic, bool showFrench})> loadReaderPrefs() async {
    final p = await _ensurePrefs();
    return (
      fontSize: p?.getDouble(_kReaderFontSize) ?? 28.0,
      showPhonetic: p?.getBool(_kReaderShowPhonetic) ?? true,
      showFrench: p?.getBool(_kReaderShowFrench) ?? true,
    );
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
