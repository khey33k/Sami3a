import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/quran_models.dart';

/// Acoustic & prosodic voiceprint analyzer for identifying probable Quran reciters.
///
/// Combines:
/// 1. Local real-time prosodic & acoustic signature analysis (recitation tempo in WPM,
///    dynamic envelope variance, breath/pause ratio, and raw audio energy features when available)
///    matched against calibrated profiles of the 6 major reciters.
/// 2. Optional remote ML voiceprint classifier endpoint (MFCC / ECAPA-TDNN backend)
///    configurable in AI Settings.
class ReciterFingerprintService {
  static const List<ReciterInfo> catalog = [
    ReciterInfo(
      id: 123,
      key: 'afs',
      name: 'Mishary Rashid Alafasy',
      nameArabic: 'مشاري العفاسي',
      style: 'Murattal clair · Mélodieux & équilibré',
      server: '8',
      photoAsset: 'assets/reciters/123.jpg',
      typicalWpm: 68,
      typicalDynamicRange: 0.62,
      typicalPauseRatio: 0.28,
    ),
    ReciterInfo(
      id: 54,
      key: 'sds',
      name: 'Abdul Rahman Al-Sudais',
      nameArabic: 'عبدالرحمن السديس',
      style: 'Haram · Cadence soutenue & puissante',
      server: '11',
      photoAsset: 'assets/reciters/54.jpg',
      typicalWpm: 88,
      typicalDynamicRange: 0.72,
      typicalPauseRatio: 0.20,
    ),
    ReciterInfo(
      id: 102,
      key: 'maher',
      name: 'Maher Al-Muaiqly',
      nameArabic: 'ماهر المعيقلي',
      style: 'Murattal fluide · Rythme régulier & posé',
      server: '12',
      photoAsset: 'assets/reciters/102.jpg',
      typicalWpm: 76,
      typicalDynamicRange: 0.44,
      typicalPauseRatio: 0.22,
    ),
    ReciterInfo(
      id: 92,
      key: 'yasser',
      name: 'Yasser Al-Dosari',
      nameArabic: 'ياسر الدوسري',
      style: 'Expressif · Forte amplitude & pauses',
      server: '11',
      photoAsset: 'assets/reciters/92.jpg',
      typicalWpm: 60,
      typicalDynamicRange: 0.85,
      typicalPauseRatio: 0.34,
    ),
    ReciterInfo(
      id: 31,
      key: 'shur',
      name: 'Saud Al-Shuraim',
      nameArabic: 'سعود الشريم',
      style: 'Hadr rapide · Flux continu & sobre',
      server: '7',
      photoAsset: 'assets/reciters/31.jpg',
      typicalWpm: 96,
      typicalDynamicRange: 0.38,
      typicalPauseRatio: 0.16,
    ),
    ReciterInfo(
      id: 30,
      key: 's_gmd',
      name: 'Saad Al-Ghamdi',
      nameArabic: 'سعد الغامدي',
      style: 'Pédagogique · Articulation posée',
      server: '7',
      photoAsset: 'assets/reciters/30.jpg',
      typicalWpm: 70,
      typicalDynamicRange: 0.48,
      typicalPauseRatio: 0.26,
    ),
  ];

  static ReciterInfo? byKey(String key) {
    for (final r in catalog) {
      if (r.key == key) return r;
    }
    return null;
  }

  /// Estimates the probable reciter from live microphone telemetry
  /// (sound levels 0..1, listening duration, and word count).
  static ReciterPrediction? analyzeTelemetry({
    required List<double> soundLevels,
    required Duration elapsed,
    required int wordCount,
    Uint8List? audioBytes,
  }) {
    final seconds = max(elapsed.inMilliseconds / 1000.0, 2.0);
    if (wordCount < 2 && soundLevels.isEmpty && (audioBytes == null || audioBytes.isEmpty)) {
      return null;
    }

    // 1. Recitation cadence (Words Per Minute)
    final rawWpm = ((wordCount / seconds) * 60.0).clamp(38.0, 125.0);

    // 2. Dynamic range & pause ratio from microphone envelope (or raw audio bytes)
    double dynamicRange = 0.55;
    double pauseRatio = 0.24;

    if (soundLevels.length >= 4) {
      final mean = soundLevels.reduce((a, b) => a + b) / soundLevels.length;
      final variance = soundLevels
              .map((v) => pow(v - mean, 2))
              .reduce((a, b) => a + b) /
          soundLevels.length;
      dynamicRange = (sqrt(variance) * 2.4).clamp(0.15, 0.95);
      final silentCount = soundLevels.where((v) => v < 0.18).length;
      pauseRatio = (silentCount / soundLevels.length).clamp(0.08, 0.55);
    } else if (audioBytes != null && audioBytes.length > 512) {
      final metrics = _extractByteEnvelopeMetrics(audioBytes);
      dynamicRange = metrics.dynamicRange;
      pauseRatio = metrics.pauseRatio;
    }

    // 3. Gaussian-like similarity score against each reciter's acoustic profile
    final rawScores = <ReciterInfo, double>{};
    double scoreSum = 0.0;

    for (final reciter in catalog) {
      final dWpm = (rawWpm - reciter.typicalWpm) / 28.0;
      final dDyn = (dynamicRange - reciter.typicalDynamicRange) / 0.32;
      final dPause = (pauseRatio - reciter.typicalPauseRatio) / 0.16;
      final distSq = (0.50 * dWpm * dWpm) + (0.30 * dDyn * dDyn) + (0.20 * dPause * dPause);
      final similarity = exp(-distSq);
      rawScores[reciter] = similarity;
      scoreSum += similarity;
    }

    final ranked = rawScores.entries
        .map((e) => ReciterCandidate(
              reciter: e.key,
              probability: scoreSum > 0 ? (e.value / scoreSum) : (1.0 / catalog.length),
            ))
        .toList()
      ..sort((a, b) => b.probability.compareTo(a.probability));

    final wpmInt = rawWpm.round();
    final tempoLabel = wpmInt >= 86
        ? 'Hadr soutenu · $wpmInt mots/min'
        : (wpmInt <= 62
            ? 'Mujawwad posé · $wpmInt mots/min'
            : 'Murattal équilibré · $wpmInt mots/min');

    return ReciterPrediction(
      topMatch: ranked.first,
      alternatives: ranked.skip(1).take(2).toList(),
      wordsPerMinute: wpmInt,
      tempoLabel: tempoLabel,
      engineLabel: 'Profil acoustique local',
      isRemoteModel: false,
    );
  }

  /// Optional remote ML reciter classifier (e.g. FastAPI + ECAPA-TDNN / MFCC model).
  static Future<ReciterPrediction?> classifyViaRemoteApi({
    required String endpointUrl,
    required Uint8List audioBytes,
    required String filename,
    String apiKey = '',
  }) async {
    if (endpointUrl.trim().isEmpty || audioBytes.isEmpty) return null;
    try {
      final request = http.MultipartRequest('POST', Uri.parse(endpointUrl.trim()))
        ..files.add(http.MultipartFile.fromBytes(
          'file',
          audioBytes,
          filename: filename,
        ));
      if (apiKey.trim().isNotEmpty) {
        request.headers['Authorization'] = 'Bearer ${apiKey.trim()}';
      }
      final streamed = await request.send().timeout(const Duration(seconds: 20));
      if (streamed.statusCode < 200 || streamed.statusCode >= 300) return null;
      final body = await streamed.stream.bytesToString();
      final data = json.decode(body) as Map<String, dynamic>;
      final reciterKey = data['reciter_key'] as String?;
      final confidence = (data['confidence'] as num?)?.toDouble() ?? 0.85;
      final reciter = reciterKey != null ? byKey(reciterKey) : null;
      if (reciter == null) return null;

      final others = catalog
          .where((r) => r.key != reciter.key)
          .take(2)
          .map((r) => ReciterCandidate(reciter: r, probability: (1.0 - confidence) / 2))
          .toList();

      return ReciterPrediction(
        topMatch: ReciterCandidate(reciter: reciter, probability: confidence.clamp(0.1, 0.99)),
        alternatives: others,
        wordsPerMinute: (data['wpm'] as num?)?.toInt() ?? reciter.typicalWpm.round(),
        tempoLabel: (data['style'] as String?) ?? reciter.style,
        engineLabel: 'Modèle vocal IA serveur',
        isRemoteModel: true,
      );
    } catch (_) {
      return null;
    }
  }

  static ({double dynamicRange, double pauseRatio}) _extractByteEnvelopeMetrics(
    Uint8List bytes,
  ) {
    // Sample 40 windows across the audio payload to estimate energy variation
    const windows = 40;
    final start = min(64, bytes.length);
    final usable = bytes.length - start;
    if (usable < windows) {
      return (dynamicRange: 0.55, pauseRatio: 0.24);
    }
    final step = usable ~/ windows;
    final energies = <double>[];
    for (int w = 0; w < windows; w++) {
      final offset = start + w * step;
      double sum = 0;
      final count = min(step, 128);
      for (int i = 0; i < count; i++) {
        sum += (bytes[offset + i] - 128).abs() / 128.0;
      }
      energies.add(sum / count);
    }
    final mean = energies.reduce((a, b) => a + b) / energies.length;
    final variance =
        energies.map((e) => pow(e - mean, 2)).reduce((a, b) => a + b) / energies.length;
    final dyn = (sqrt(variance) * 3.0).clamp(0.2, 0.92);
    final quiet = energies.where((e) => e < mean * 0.65).length / energies.length;
    return (dynamicRange: dyn, pauseRatio: quiet.clamp(0.1, 0.5));
  }
}
