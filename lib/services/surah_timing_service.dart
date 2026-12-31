import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import '../models/quran_models.dart';

/// Timing precision tier for synchronized Surah lyrics & word-by-word progress.
enum SyncPrecisionTier {
  studioWordSegments, // Exact millisecond word segments from Quran.com API v4
  exactVerseInterpolatedWords, // Exact millisecond verse times from MP3Quran + weighted words
  estimatedProportional, // Character-weighted proportional fallback for remaining reciters
}

class WordTimingSpan {
  final int wordIndex; // 0-based index inside the verse's words list
  final int startMs;
  final int endMs;

  const WordTimingSpan({
    required this.wordIndex,
    required this.startMs,
    required this.endMs,
  });
}

class VerseTimingSpan {
  final int ayahNumber; // 1-based verse number in surah
  final int startMs;
  final int endMs;
  final List<WordTimingSpan> words;

  const VerseTimingSpan({
    required this.ayahNumber,
    required this.startMs,
    required this.endMs,
    required this.words,
  });
}

class SurahSyncTimeline {
  final int surahNumber;
  final String? syncedAudioUrl; // Non-null when using Quran.com's exact matched MP3
  final SyncPrecisionTier tier;
  final List<VerseTimingSpan> verses;

  const SurahSyncTimeline({
    required this.surahNumber,
    this.syncedAudioUrl,
    required this.tier,
    required this.verses,
  });

  String get badgeLabel {
    switch (tier) {
      case SyncPrecisionTier.studioWordSegments:
        return 'Synchro mot-à-mot · Studio';
      case SyncPrecisionTier.exactVerseInterpolatedWords:
        return 'Synchro versets · MP3Quran';
      case SyncPrecisionTier.estimatedProportional:
        return 'Suivi intelligent';
    }
  }

  /// Resolves the active verse (1-based) and active word (0-based) for [positionMs].
  ({int ayahNumber, int wordIndex, double verseProgress})? locate(
    int positionMs, {
    required List<int> wordCountsPerVerse,
  }) {
    if (verses.isEmpty) return null;

    // Binary search for the active verse span
    int lo = 0;
    int hi = verses.length - 1;
    VerseTimingSpan? match;

    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      final v = verses[mid];
      if (positionMs < v.startMs) {
        hi = mid - 1;
      } else if (positionMs >= v.endMs) {
        lo = mid + 1;
      } else {
        match = v;
        break;
      }
    }

    // If inside a breath pause between verses, stick gracefully to the closest preceding verse
    match ??= verses[hi.clamp(0, verses.length - 1)];

    final spanDur = max(1, match.endMs - match.startMs);
    final vProg = ((positionMs - match.startMs) / spanDur).clamp(0.0, 1.0);

    int activeWord = 0;
    if (match.words.isNotEmpty) {
      for (final w in match.words) {
        if (positionMs >= w.startMs) {
          activeWord = w.wordIndex;
        } else {
          break;
        }
      }
    } else {
      final wCount = (match.ayahNumber - 1 < wordCountsPerVerse.length)
          ? max(1, wordCountsPerVerse[match.ayahNumber - 1])
          : 1;
      activeWord = (vProg * wCount).floor().clamp(0, wCount - 1);
    }

    return (
      ayahNumber: match.ayahNumber,
      wordIndex: activeWord,
      verseProgress: vProg,
    );
  }
}

/// 3-Tier Precision Timing Resolver for all 248 reciters:
/// 1. Exact Studio Word Segments (`api.quran.com/api/v4/chapter_recitations`) for top reciters
/// 2. Exact Verse Timestamps (`www.mp3quran.net/api/v3/ayat_timing`) + Arabic syllable-weighted word interpolation
/// 3. Smooth duration-weighted proportional fallback so EVERY reciter gets live word tracking
class SurahTimingService {
  SurahTimingService._();
  static final SurahTimingService instance = SurahTimingService._();

  final Map<String, SurahSyncTimeline> _cache = {};

  /// Maps exact MP3Quran Moshaf IDs -> Quran.com API v4 Recitation IDs (millisecond word segments!).
  static const Map<int, int> _moshafToQuranComId = {
    123: 7, // Mishary Rashid Alafasy (Hafs)
    54: 3, // Abdul Rahman Al-Sudais (Hafs)
    118: 6, // Mahmoud Khalil Al-Husary (Hafs)
    332: 12, // Mahmoud Khalil Al-Husary (Muallim)
    112: 9, // Mohamed Siddiq Al-Minshawi (Murattal)
    113: 8, // Mohamed Siddiq Al-Minshawi (Mujawwad)
    53: 2, // Abdul Basit Abdul Samad (Murattal)
    51: 1, // Abdul Basit Abdul Samad (Mujawwad)
    31: 10, // Saud Al-Shuraim (Hafs)
    4: 4, // Abu Bakr Al-Shatri (Hafs)
    106: 11, // Mohamed Al-Tablawi (Hafs)
  };

  /// Maps ReciterInfo.key fallback (from ReciterFingerprintService) -> Quran.com ID.
  static const Map<String, int> _keyToQuranComId = {
    'afs': 7,
    'sds': 3,
    'shur': 10,
  };

  int? _resolveQuranComId(ReciterInfo reciter, ReciterMoshaf moshaf) {
    return _moshafToQuranComId[moshaf.id] ??
        _moshafToQuranComId[reciter.id] ??
        _keyToQuranComId[reciter.key];
  }

  Future<SurahSyncTimeline?> fetchTimeline({
    required ReciterInfo reciter,
    required ReciterMoshaf moshaf,
    required int surahNumber,
    required List<List<String>> verseWords,
  }) async {
    final cacheKey = '${moshaf.id}_$surahNumber';
    if (_cache.containsKey(cacheKey)) return _cache[cacheKey];

    // Tier 1: Quran.com API v4 millisecond word segments
    final qcomId = _resolveQuranComId(reciter, moshaf);
    if (qcomId != null) {
      final studio = await _fetchQuranComWordSegments(
        recitationId: qcomId,
        surahNumber: surahNumber,
      );
      if (studio != null) {
        _cache[cacheKey] = studio;
        return studio;
      }
    }

    // Tier 2: MP3Quran official ayah timestamps + weighted word interpolation
    if (moshaf.id > 0) {
      final mp3q = await _fetchMp3QuranAyahTiming(
        moshafId: moshaf.id,
        surahNumber: surahNumber,
        verseWords: verseWords,
      );
      if (mp3q != null) {
        _cache[cacheKey] = mp3q;
        return mp3q;
      }
    }

    return null;
  }

  /// Tier 3: Builds an instant weighted proportional timeline once audio duration is known.
  SurahSyncTimeline buildProportionalTimeline({
    required int surahNumber,
    required Duration totalDuration,
    required List<List<String>> verseWords,
  }) {
    final totalMs = max(1000, totalDuration.inMilliseconds);
    final verseWeights = verseWords.map((words) {
      double sum = 0;
      for (final w in words) {
        sum += _arabicWordAcousticWeight(w);
      }
      return max(2.0, sum + 1.8); // +1.8 accounts for natural Waqf pause at end of verse
    }).toList();

    final totalWeight = verseWeights.fold<double>(0.0, (a, b) => a + b);
    final spans = <VerseTimingSpan>[];
    double acc = 0.0;

    for (int i = 0; i < verseWords.length; i++) {
      final startMs = ((acc / totalWeight) * totalMs).round();
      acc += verseWeights[i];
      final endMs = ((acc / totalWeight) * totalMs).round();
      spans.add(VerseTimingSpan(
        ayahNumber: i + 1,
        startMs: startMs,
        endMs: max(startMs + 200, endMs),
        words: _interpolateWords(verseWords[i], startMs, max(startMs + 200, endMs)),
      ));
    }

    return SurahSyncTimeline(
      surahNumber: surahNumber,
      tier: SyncPrecisionTier.estimatedProportional,
      verses: spans,
    );
  }

  Future<SurahSyncTimeline?> _fetchQuranComWordSegments({
    required int recitationId,
    required int surahNumber,
  }) async {
    try {
      final resp = await http
          .get(Uri.parse(
            'https://api.quran.com/api/v4/chapter_recitations/$recitationId/$surahNumber?segments=true',
          ))
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode != 200) return null;

      final audioFile = json.decode(resp.body)['audio_file'] as Map<String, dynamic>?;
      if (audioFile == null) return null;

      final audioUrl = audioFile['audio_url'] as String?;
      final rawTimestamps = audioFile['timestamps'] as List<dynamic>?;
      if (rawTimestamps == null || rawTimestamps.isEmpty) return null;

      final verses = <VerseTimingSpan>[];
      for (final item in rawTimestamps) {
        final m = item as Map<String, dynamic>;
        final key = '${m['verse_key'] ?? ''}';
        final parts = key.split(':');
        if (parts.length != 2) continue;
        final ayahNum = int.tryParse(parts[1]);
        if (ayahNum == null) continue;

        final fromMs = (m['timestamp_from'] as num?)?.toInt() ?? 0;
        final toMs = (m['timestamp_to'] as num?)?.toInt() ?? (fromMs + 1000);
        final rawSegs = (m['segments'] as List<dynamic>?) ?? const [];

        final wordSpans = <WordTimingSpan>[];
        for (final seg in rawSegs) {
          if (seg is List && seg.length >= 3) {
            final wIdx = (seg[0] as num).toInt() - 1; // API is 1-based
            final wStart = (seg[1] as num).toInt();
            final wEnd = (seg[2] as num).toInt();
            if (wIdx >= 0 && wEnd > wStart) {
              wordSpans.add(WordTimingSpan(
                wordIndex: wIdx,
                startMs: wStart,
                endMs: wEnd,
              ));
            }
          }
        }
        wordSpans.sort((a, b) => a.startMs.compareTo(b.startMs));

        verses.add(VerseTimingSpan(
          ayahNumber: ayahNum,
          startMs: fromMs,
          endMs: toMs,
          words: wordSpans,
        ));
      }

      if (verses.isEmpty) return null;
      verses.sort((a, b) => a.ayahNumber.compareTo(b.ayahNumber));
      return SurahSyncTimeline(
        surahNumber: surahNumber,
        syncedAudioUrl: audioUrl,
        tier: SyncPrecisionTier.studioWordSegments,
        verses: verses,
      );
    } catch (_) {
      return null;
    }
  }

  Future<SurahSyncTimeline?> _fetchMp3QuranAyahTiming({
    required int moshafId,
    required int surahNumber,
    required List<List<String>> verseWords,
  }) async {
    try {
      final resp = await http
          .get(Uri.parse(
            'https://www.mp3quran.net/api/v3/ayat_timing?surah=$surahNumber&read=$moshafId',
          ))
          .timeout(const Duration(seconds: 7));
      if (resp.statusCode != 200) return null;

      final decoded = json.decode(resp.body);
      if (decoded is! List || decoded.isEmpty) return null;

      final verses = <VerseTimingSpan>[];
      for (final raw in decoded) {
        if (raw is! Map<String, dynamic>) continue;
        final ayahNum = (raw['ayah'] as num?)?.toInt();
        final startMs = (raw['start_time'] as num?)?.toInt();
        final endMs = (raw['end_time'] as num?)?.toInt();
        if (ayahNum == null || ayahNum <= 0 || startMs == null || endMs == null) continue;
        if (endMs <= startMs) continue;

        final words = (ayahNum - 1 < verseWords.length)
            ? _interpolateWords(verseWords[ayahNum - 1], startMs, endMs)
            : const <WordTimingSpan>[];

        verses.add(VerseTimingSpan(
          ayahNumber: ayahNum,
          startMs: startMs,
          endMs: endMs,
          words: words,
        ));
      }

      if (verses.isEmpty) return null;
      verses.sort((a, b) => a.ayahNumber.compareTo(b.ayahNumber));
      return SurahSyncTimeline(
        surahNumber: surahNumber,
        tier: SyncPrecisionTier.exactVerseInterpolatedWords,
        verses: verses,
      );
    } catch (_) {
      return null;
    }
  }

  /// Distributes word start/end milliseconds inside a verse using Arabic syllable & Madd weights.
  static List<WordTimingSpan> _interpolateWords(
    List<String> words,
    int startMs,
    int endMs,
  ) {
    if (words.isEmpty) return const [];
    final weights = words.map(_arabicWordAcousticWeight).toList();
    final totalW = weights.fold<double>(0.0, (a, b) => a + b);
    // Reserve the final 10% for end-of-verse pause/resonance
    final activeSpan = max(100, ((endMs - startMs) * 0.92).round());

    final out = <WordTimingSpan>[];
    double acc = 0.0;
    for (int i = 0; i < words.length; i++) {
      final wStart = startMs + ((acc / totalW) * activeSpan).round();
      acc += weights[i];
      final wEnd = startMs + ((acc / totalW) * activeSpan).round();
      out.add(WordTimingSpan(
        wordIndex: i,
        startMs: wStart,
        endMs: max(wStart + 50, wEnd),
      ));
    }
    return out;
  }

  /// Estimates relative vocal duration of an Arabic word (accounts for Madd ~, Shadda, and base letters).
  static double _arabicWordAcousticWeight(String word) {
    double weight = 1.0;
    for (int i = 0; i < word.length; i++) {
      final code = word.codeUnitAt(i);
      // Maddah / superscript alif / elongated vowels take longer to recite
      if (code == 0x0653 || code == 0x0670) {
        weight += 2.2;
      } else if (code == 0x0651) {
        // Shadda (gemination)
        weight += 0.9;
      } else if (code == 0x0627 || code == 0x0648 || code == 0x064A) {
        // Alif, Waw, Ya (often Madd letters)
        weight += 0.95;
      } else if (code >= 0x0621 && code <= 0x064A) {
        // Core Arabic consonant
        weight += 0.7;
      }
    }
    return weight;
  }
}
