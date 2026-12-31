import 'dart:math';
import '../models/quran_models.dart';

/// High-accuracy, zero-jank Quran recognition & recitation evaluation engine.
///
/// Upgrades over naive substring search:
/// 1. Deep Arabic & Quranic Rasm normalization (diacritics, pause marks, alif/hamza/taa marbuta,
///    and frequent MSA-ASR vs Quranic orthography equivalences like الرحمان <-> الرحمن).
/// 2. Phonetic skeleton folding (handles ASR confusions: ض/د/ظ, ذ/ز, ص/س, ط/ت, ق/ك, ح/ه).
/// 3. Pre-built inverted index (exact word + phonetic word -> ayah indices) so live partial
///    ASR callbacks complete in a few milliseconds without blocking 60fps animations.
/// 4. Hybrid multi-signal scorer:
///    - Exact normalized containment & word-boundary bonus
///    - Ordered token alignment / fuzzy token matching (Levenshtein)
///    - Character trigram Dice similarity (handles merged/split words like يا ايها / يايها)
///    - Multi-verse sliding window (ayah[i] + ayah[i+1]) for continuous recitation across verses
/// 5. Smart Basmala handling: matches Al-Fatiha 1:1 when user recites Basmala alone,
///    and strips leading Basmala when followed by another surah's verse.
/// 6. Embedded offline fallback corpus of the most recited surahs/verses so Sami3a works
///    immediately even before API download completes or offline.
class QuranDetectionEngine {
  final List<AyahEntry> _ayahs = [];
  final Map<int, AyahEntry> _byGlobalNumber = {};
  final Map<String, List<int>> _wordIndex = {};
  final Map<String, List<int>> _phoneticIndex = {};
  bool _isFullQuranLoaded = false;

  bool get isFullQuranLoaded => _isFullQuranLoaded;
  int get indexedAyahCount => _ayahs.length;
  List<AyahEntry> get ayahs => List.unmodifiable(_ayahs);

  AyahEntry? ayahByGlobalNumber(int globalNumber) => _byGlobalNumber[globalNumber];

  /// Returns surrounding verses (previous, current, next) within the same surah.
  List<AyahEntry> getContextWindow(AyahEntry center, {int radius = 1}) {
    final surahAyahs = _ayahs
        .where((a) =>
            a.surahNumber == center.surahNumber &&
            a.numberInSurah >= center.numberInSurah - radius &&
            a.numberInSurah <= center.numberInSurah + radius)
        .toList()
      ..sort((a, b) => a.numberInSurah.compareTo(b.numberInSurah));
    return surahAyahs;
  }

  /// Returns all indexed ayahs for a specific surah.
  List<AyahEntry> ayahsForSurah(int surahNumber) {
    return _ayahs.where((a) => a.surahNumber == surahNumber).toList()
      ..sort((a, b) => a.numberInSurah.compareTo(b.numberInSurah));
  }

  /// Common MSA ASR spelling -> Quranic Rasm canonicalization.
  static const Map<String, String> _quranicOrthographyMap = {
    'الرحمان': 'الرحمن',
    'رحمان': 'رحمن',
    'السماوات': 'السموات',
    'سماوات': 'سموات',
    'ابراهيم': 'ابرهيم',
    'اسماعيل': 'اسمعيل',
    'اسحاق': 'اسحق',
    'الشيطان': 'الشيطن',
    'شيطان': 'شيطن',
    'العالمين': 'العلمين',
    'عالمين': 'علمين',
    'الصلاه': 'الصلوه',
    'صلاه': 'صلوه',
    'الزكاه': 'الزكوه',
    'زكاه': 'زكوه',
    'الحياه': 'الحيوه',
    'حياه': 'حيوه',
    'ذالك': 'ذلك',
    'لاكن': 'لكن',
    'هاذا': 'هذا',
    'هاذه': 'هذه',
    'هاولاء': 'هولاء',
    'اولائك': 'اوليك',
    'ملائكه': 'مليكه',
    'الكتاب': 'الكتب',
    'يايها': 'يا ايها',
    'ياايها': 'يا ايها',
    'سليمان': 'سليمن',
    'هارون': 'هرون',
    'داوود': 'داود',
    'قيامه': 'قيمه',
    'القيامه': 'القيمه',
    'صراط': 'صرط',
    'الصراط': 'الصرط',
    'السراط': 'الصرط',
    'مالك': 'ملك',
    'باسم': 'بسم',
    'الله': 'الله',
    'اللاه': 'الله',
    'الاخره': 'الاخره',
    'موسي': 'موسا',
    'عيسي': 'عيسا',
  };

  /// Normalizes Arabic text for matching (removes tashkeel, Quranic signs, tatweel,
  /// unifies hamza/alif/ya/taa marbuta, and normalizes common ASR vs Rasm differences).
  static String normalizeArabic(String input) {
    if (input.isEmpty) return '';
    var s = input
        // Remove tashkeel, superscript alif, Quranic annotation/pause marks, tatweel
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED\u0640\u0610-\u061A]'), '')
        // Normalize Alef & Alif Maksura variants
        .replaceAll(RegExp(r'[أإآٱآى]'), 'ا')
        // Normalize Taa Marbuta -> Haa
        .replaceAll('ة', 'ه')
        // Normalize Waw/Ya with hamza
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll('ء', '')
        // Keep only core Arabic letters and whitespace
        .replaceAll(RegExp(r'[^\u0621-\u064A\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (s.isEmpty) return '';

    final words = s.split(' ');
    final mapped = <String>[];
    for (final w in words) {
      if (w.isEmpty) continue;
      final replacement = _quranicOrthographyMap[w];
      if (replacement != null) {
        mapped.addAll(replacement.split(' '));
      } else {
        mapped.add(w);
      }
    }
    return mapped.join(' ');
  }

  /// Creates a phonetic consonant skeleton resilient to Arabic ASR letter confusions
  /// (e.g. س/ص/ث, ت/ط, د/ض, ذ/ز/ظ, ق/ك, ح/ه) and elongated vowels (ا/و/ي).
  static String toPhoneticSkeleton(String normalized) {
    if (normalized.isEmpty) return '';
    final buffer = StringBuffer();
    String? prev;
    for (int i = 0; i < normalized.length; i++) {
      final ch = normalized[i];
      if (ch == ' ') {
        if (prev != ' ') {
          buffer.write(' ');
          prev = ' ';
        }
        continue;
      }
      final mapped = _foldPhoneticChar(ch);
      if (mapped.isEmpty) continue;
      // Collapse consecutive duplicate consonants (shadda / ASR doubling)
      if (mapped != prev) {
        buffer.write(mapped);
        prev = mapped;
      }
    }
    return buffer.toString().trim();
  }

  static String _foldPhoneticChar(String ch) {
    switch (ch) {
      case 'ص':
      case 'ث':
        return 'س';
      case 'ط':
        return 'ت';
      case 'ض':
        return 'د';
      case 'ذ':
      case 'ظ':
        return 'ز';
      case 'ق':
        return 'ك';
      case 'ح':
        return 'ه';
      // Drop medial weak vowels lightly? Keep 'و' & 'ي', fold bare 'ا' to keep skeleton compact
      case 'ا':
        return '';
      default:
        return ch;
    }
  }

  static Set<String> extractTrigrams(String text) {
    final compact = text.replaceAll(' ', '');
    if (compact.length < 3) {
      return compact.isEmpty ? const {} : {compact};
    }
    final set = <String>{};
    for (int i = 0; i <= compact.length - 3; i++) {
      set.add(compact.substring(i, i + 3));
    }
    return set;
  }

  /// Loads the built-in offline core corpus so detection works immediately on startup.
  void loadOfflineCoreCorpus() {
    if (_isFullQuranLoaded) return;
    _clearAndIndex(_buildOfflineCoreEntries());
  }

  /// Indexes the full 114-surah / 6,236-ayah offline bundle (`assets/quran_offline.json`).
  List<SurahInfo> indexFromCompactBundle(List<dynamic> surahList) {
    final entries = <AyahEntry>[];
    final surahs = <SurahInfo>[];

    for (final raw in surahList) {
      final s = raw as Map<String, dynamic>;
      final surahNum = (s['n'] as num).toInt();
      final surahNameAr = (s['ar'] as String?) ?? '';
      final surahNameEn = (s['en'] as String?) ?? '';
      final surahTr = (s['tr'] as String?) ?? '';
      final revType = (s['rv'] as String?) ?? 'Meccan';
      final rawAyahs = s['a'] as List<dynamic>;

      surahs.add(SurahInfo(
        number: surahNum,
        nameArabic: surahNameAr,
        englishName: surahNameEn,
        englishNameTranslation: surahTr,
        revelationType: revType,
        numberOfAyahs: rawAyahs.length,
      ));

      for (final a in rawAyahs) {
        final row = a as List<dynamic>;
        final globalNum = (row[0] as num).toInt();
        final numberInSurah = (row[1] as num).toInt();
        final rawUthmani = (row[2] as String?) ?? '';
        var cleanedSimple = (row[3] as String?) ?? rawUthmani;
        final french = row.length > 4 ? (row[4] as String?) : null;

        if (surahNum != 1 && surahNum != 9 && numberInSurah == 1) {
          cleanedSimple = _stripLeadingBasmalaRaw(cleanedSimple);
        }

        entries.add(_createAyahEntry(
          globalNumber: globalNum,
          surahNumber: surahNum,
          surahNameArabic: surahNameAr,
          surahEnglishName: surahNameEn,
          revelationType: revType,
          totalAyahsInSurah: rawAyahs.length,
          numberInSurah: numberInSurah,
          textUthmani: rawUthmani,
          textSimple: cleanedSimple,
          frenchTranslation: french,
        ));
      }
    }

    _clearAndIndex(entries);
    _isFullQuranLoaded = entries.length >= 6000;
    return surahs;
  }

  /// Indexes the full Quran from AlQuran.cloud JSON payloads (`quran-simple-clean` + `quran-uthmani`).
  void indexFromAlQuranCloud({
    required List<dynamic> simpleSurahs,
    required List<dynamic> uthmaniSurahs,
  }) {
    final entries = <AyahEntry>[];
    final surahCount = min(simpleSurahs.length, uthmaniSurahs.length);

    for (int s = 0; s < surahCount; s++) {
      final sSimple = simpleSurahs[s] as Map<String, dynamic>;
      final sUthmani = uthmaniSurahs[s] as Map<String, dynamic>;
      final surahNum = (sSimple['number'] as num).toInt();
      final surahNameAr = (sSimple['name'] as String?) ?? '';
      final surahNameEn = (sSimple['englishName'] as String?) ?? '';
      final revType = (sSimple['revelationType'] as String?) ?? 'Meccan';
      final ayahsSimple = sSimple['ayahs'] as List<dynamic>;
      final ayahsUthmani = sUthmani['ayahs'] as List<dynamic>;
      final count = min(ayahsSimple.length, ayahsUthmani.length);

      for (int i = 0; i < count; i++) {
        final aSimple = ayahsSimple[i] as Map<String, dynamic>;
        final aUthmani = ayahsUthmani[i] as Map<String, dynamic>;
        final rawSimple = (aSimple['text'] as String?) ?? '';
        final rawUthmani = (aUthmani['text'] as String?) ?? rawSimple;
        final numberInSurah = (aSimple['numberInSurah'] as num?)?.toInt() ?? (i + 1);
        final globalNum = (aSimple['number'] as num?)?.toInt() ?? (entries.length + 1);

        // Clean prepended Basmala from verse 1 of surahs 2..114 (except 9) in simple-clean
        // so searching the verse itself without Basmala yields a 100% score!
        var cleanedSimple = rawSimple;
        if (surahNum != 1 && surahNum != 9 && numberInSurah == 1) {
          cleanedSimple = _stripLeadingBasmalaRaw(cleanedSimple);
        }

        entries.add(_createAyahEntry(
          globalNumber: globalNum,
          surahNumber: surahNum,
          surahNameArabic: surahNameAr,
          surahEnglishName: surahNameEn,
          revelationType: revType,
          totalAyahsInSurah: count,
          numberInSurah: numberInSurah,
          textUthmani: rawUthmani,
          textSimple: cleanedSimple,
        ));
      }
    }

    _clearAndIndex(entries);
    _isFullQuranLoaded = true;
  }

  /// Helper for unit testing or custom datasets.
  void indexEntries(List<AyahEntry> entries, {bool markFull = false}) {
    _clearAndIndex(entries);
    _isFullQuranLoaded = markFull;
  }

  void _clearAndIndex(List<AyahEntry> entries) {
    _ayahs
      ..clear()
      ..addAll(entries);
    _byGlobalNumber.clear();
    _wordIndex.clear();
    _phoneticIndex.clear();

    for (int idx = 0; idx < _ayahs.length; idx++) {
      final ayah = _ayahs[idx];
      _byGlobalNumber[ayah.globalNumber] = ayah;
      final seenWords = <String>{};
      for (final w in ayah.normalizedWords) {
        if (w.length < 2 || !seenWords.add(w)) continue;
        (_wordIndex[w] ??= <int>[]).add(idx);
      }
      final seenPhon = <String>{};
      for (final pw in ayah.phoneticWords) {
        if (pw.length < 2 || !seenPhon.add(pw)) continue;
        (_phoneticIndex[pw] ??= <int>[]).add(idx);
      }
    }
  }

  static String _stripLeadingBasmalaRaw(String text) {
    final trimmed = text.trim();
    const patterns = [
      'بسم الله الرحمن الرحيم',
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
      'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
    ];
    for (final p in patterns) {
      if (trimmed.startsWith(p) && trimmed.length > p.length + 2) {
        return trimmed.substring(p.length).trim();
      }
    }
    return trimmed;
  }

  static AyahEntry _createAyahEntry({
    required int globalNumber,
    required int surahNumber,
    required String surahNameArabic,
    required String surahEnglishName,
    required String revelationType,
    required int totalAyahsInSurah,
    required int numberInSurah,
    required String textUthmani,
    required String textSimple,
    String? frenchTranslation,
    String? transliteration,
  }) {
    final norm = normalizeArabic(textSimple);
    final normWords = norm.isEmpty ? <String>[] : norm.split(' ');
    final phon = toPhoneticSkeleton(norm);
    final phonWords = phon.isEmpty ? <String>[] : phon.split(' ');
    final trigrams = extractTrigrams(norm);

    return AyahEntry(
      globalNumber: globalNumber,
      surahNumber: surahNumber,
      surahNameArabic: surahNameArabic,
      surahEnglishName: surahEnglishName,
      revelationType: revelationType,
      totalAyahsInSurah: totalAyahsInSurah,
      numberInSurah: numberInSurah,
      textUthmani: textUthmani,
      textSimple: textSimple,
      normalizedText: norm,
      normalizedWords: normWords,
      phoneticSkeleton: phon,
      phoneticWords: phonWords,
      charTrigrams: trigrams,
      frenchTranslation: frenchTranslation,
      transliteration: transliteration,
    );
  }

  /// Searches the indexed Quran for the transcribed speech or text query.
  /// Returns up to [maxResults] matches sorted by descending confidence.
  List<DetectionMatch> search(String rawInput, {int maxResults = 5}) {
    if (_ayahs.isEmpty) return const [];

    var normalizedQuery = normalizeArabic(rawInput);
    if (normalizedQuery.length < 3) return const [];

    // Strip Isti'adha ("أعوذ بالله من الشيطان الرجيم") if spoken before recitation
    const istiadha = 'اعوذ بالله من الشيطن الرجيم';
    if (normalizedQuery.startsWith(istiadha) &&
        normalizedQuery.length > istiadha.length + 3) {
      normalizedQuery = normalizedQuery.substring(istiadha.length).trim();
    }

    // Smart Basmala handling:
    // Only strip leading Basmala if the user recited MORE words after it.
    // If the user recited ONLY Basmala, keep it so Al-Fatiha 1:1 matches!
    const basmalaNorm = 'بسم الله الرحمن الرحيم';
    if (normalizedQuery.startsWith(basmalaNorm) &&
        normalizedQuery.length > basmalaNorm.length + 4) {
      normalizedQuery = normalizedQuery.substring(basmalaNorm.length).trim();
    }

    if (normalizedQuery.length < 3) return const [];

    final queryWords = normalizedQuery.split(' ').where((w) => w.isNotEmpty).toList();
    if (queryWords.isEmpty) return const [];

    final queryPhon = toPhoneticSkeleton(normalizedQuery);
    final queryPhonWords = queryPhon.split(' ').where((w) => w.isNotEmpty).toList();
    final queryTrigrams = extractTrigrams(normalizedQuery);

    // Stage 1: Fast candidate retrieval via inverted index
    final candidateVotes = <int, double>{};
    for (final w in queryWords) {
      if (w.length < 2) continue;
      final hits = _wordIndex[w];
      if (hits != null) {
        // Rare words carry higher inverse-document-frequency weight!
        final idf = 1.0 / log(hits.length + 2.0);
        for (final idx in hits) {
          candidateVotes[idx] = (candidateVotes[idx] ?? 0.0) + (2.4 * idf);
        }
      }
    }
    for (final pw in queryPhonWords) {
      if (pw.length < 2) continue;
      final hits = _phoneticIndex[pw];
      if (hits != null) {
        final idf = 1.0 / log(hits.length + 2.0);
        for (final idx in hits) {
          candidateVotes[idx] = (candidateVotes[idx] ?? 0.0) + (1.2 * idf);
        }
      }
    }

    List<int> candidates;
    if (candidateVotes.isEmpty) {
      // Fallback: full linear scan when ASR heavily distorted every word
      candidates = List<int>.generate(_ayahs.length, (i) => i);
    } else {
      final sortedIds = candidateVotes.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      candidates = sortedIds.take(180).map((e) => e.key).toList();
    }

    // Stage 2: Score single ayahs AND 2-ayah windows (for continuous recitation)
    final scored = <DetectionMatch>[];

    for (final idx in candidates) {
      final ayah = _ayahs[idx];
      final singleResult = _scoreCandidate(
        queryNorm: normalizedQuery,
        queryWords: queryWords,
        queryPhon: queryPhon,
        queryPhonWords: queryPhonWords,
        queryTrigrams: queryTrigrams,
        targetNorm: ayah.normalizedText,
        targetWords: ayah.normalizedWords,
        targetPhon: ayah.phoneticSkeleton,
        targetPhonWords: ayah.phoneticWords,
        targetTrigrams: ayah.charTrigrams,
      );

      double bestScore = singleResult.score;
      MatchStrategy bestStrategy = singleResult.strategy;
      AyahEntry? pairedNext;

      // Check 2-verse window if query has ≥ 4 words and next ayah is in the same surah
      if (queryWords.length >= 4 &&
          idx + 1 < _ayahs.length &&
          _ayahs[idx + 1].surahNumber == ayah.surahNumber) {
        final next = _ayahs[idx + 1];
        final combinedNorm = '${ayah.normalizedText} ${next.normalizedText}';
        final combinedWords = [...ayah.normalizedWords, ...next.normalizedWords];
        final combinedPhon = '${ayah.phoneticSkeleton} ${next.phoneticSkeleton}';
        final combinedPhonWords = [...ayah.phoneticWords, ...next.phoneticWords];
        final combinedTrigrams = {...ayah.charTrigrams, ...next.charTrigrams};

        final multiResult = _scoreCandidate(
          queryNorm: normalizedQuery,
          queryWords: queryWords,
          queryPhon: queryPhon,
          queryPhonWords: queryPhonWords,
          queryTrigrams: queryTrigrams,
          targetNorm: combinedNorm,
          targetWords: combinedWords,
          targetPhon: combinedPhon,
          targetPhonWords: combinedPhonWords,
          targetTrigrams: combinedTrigrams,
        );

        // Only prefer multi-verse if it genuinely improves the match substantially
        // and the query actually overlaps both verses.
        final overlapsNext = queryWords.any(
          (qw) => next.normalizedWords.any((nw) => _wordSimilarity(qw, nw) >= 0.72),
        );
        if (overlapsNext && multiResult.score > bestScore + 0.08) {
          bestScore = multiResult.score;
          bestStrategy = MatchStrategy.multiVerse;
          pairedNext = next;
        }
      }

      if (bestScore >= 0.42) {
        scored.add(DetectionMatch(
          primaryAyah: ayah,
          nextAyah: pairedNext,
          confidence: bestScore.clamp(0.0, 0.999),
          strategy: bestStrategy,
          matchedQuery: rawInput.trim(),
        ));
      }
    }

    scored.sort((a, b) {
      final cmp = b.confidence.compareTo(a.confidence);
      if (cmp != 0) return cmp;
      // Tie-breaker: prefer shorter / more exact length match
      final diffA = (a.primaryAyah.normalizedText.length - normalizedQuery.length).abs();
      final diffB = (b.primaryAyah.normalizedText.length - normalizedQuery.length).abs();
      return diffA.compareTo(diffB);
    });

    // Deduplicate overlapping windows
    final results = <DetectionMatch>[];
    final seenKeys = <String>{};
    for (final m in scored) {
      final key = '${m.primaryAyah.surahNumber}:${m.primaryAyah.numberInSurah}';
      if (seenKeys.add(key)) {
        results.add(m);
        if (results.length >= maxResults) break;
      }
    }

    return results;
  }

  _ScoreOutcome _scoreCandidate({
    required String queryNorm,
    required List<String> queryWords,
    required String queryPhon,
    required List<String> queryPhonWords,
    required Set<String> queryTrigrams,
    required String targetNorm,
    required List<String> targetWords,
    required String targetPhon,
    required List<String> targetPhonWords,
    required Set<String> targetTrigrams,
  }) {
    if (targetNorm.isEmpty || targetWords.isEmpty) {
      return const _ScoreOutcome(0.0, MatchStrategy.fuzzyWord);
    }

    // 1. Exact full or substring match
    if (targetNorm == queryNorm) {
      return const _ScoreOutcome(0.995, MatchStrategy.exact);
    }

    if (targetNorm.contains(queryNorm) && queryNorm.length >= 5) {
      final coverage = (queryNorm.length / targetNorm.length).clamp(0.2, 1.0);
      final wordBonus = (queryWords.length >= 3 ? 0.08 : 0.02);
      final score = (0.84 + coverage * 0.12 + wordBonus).clamp(0.0, 0.99);
      return _ScoreOutcome(score, MatchStrategy.exact);
    }

    if (queryNorm.contains(targetNorm) && targetNorm.length >= 6) {
      final coverage = (targetNorm.length / queryNorm.length).clamp(0.3, 1.0);
      final score = (0.78 + coverage * 0.16).clamp(0.0, 0.96);
      return _ScoreOutcome(score, MatchStrategy.exact);
    }

    // 2. Ordered fuzzy word alignment (query words -> target words)
    final wordAlign = _orderedWordAlignmentScore(queryWords, targetWords);

    // 3. Phonetic ordered word alignment
    final phonAlign = _orderedWordAlignmentScore(queryPhonWords, targetPhonWords);

    // 4. Character trigram containment (how much of query trigrams appear in target)
    double trigramContainment = 0.0;
    if (queryTrigrams.isNotEmpty && targetTrigrams.isNotEmpty) {
      int overlap = 0;
      for (final tg in queryTrigrams) {
        if (targetTrigrams.contains(tg)) overlap++;
      }
      final recall = overlap / queryTrigrams.length;
      final precision = overlap / targetTrigrams.length;
      // Weight recall higher since users often recite part of a long ayah (e.g. Ayat Al-Kursi)
      trigramContainment = (0.76 * recall) + (0.24 * precision);
    }

    // 5. Phonetic substring bonus
    double phonSubstringBonus = 0.0;
    if (queryPhon.length >= 5 && targetPhon.contains(queryPhon)) {
      phonSubstringBonus = 0.18;
    }

    // Combine signals
    final fuzzyScore = (0.48 * wordAlign) + (0.28 * phonAlign) + (0.24 * trigramContainment);
    final phoneticScore = (0.55 * phonAlign) + (0.25 * trigramContainment) + phonSubstringBonus;

    // Penalize single very-short queries matching huge verses accidentally
    final shortQueryFactor = queryWords.length == 1 && queryNorm.length < 5 ? 0.72 : 1.0;

    if (phoneticScore > fuzzyScore + 0.04) {
      return _ScoreOutcome(
        (phoneticScore * shortQueryFactor).clamp(0.0, 0.95),
        MatchStrategy.phonetic,
      );
    }

    return _ScoreOutcome(
      (fuzzyScore * shortQueryFactor).clamp(0.0, 0.96),
      MatchStrategy.fuzzyWord,
    );
  }

  /// Computes an order-preserving fuzzy alignment score between query tokens and target tokens.
  /// Handles insertions, deletions, and minor ASR misspellings within each word.
  static double _orderedWordAlignmentScore(List<String> query, List<String> target) {
    if (query.isEmpty || target.isEmpty) return 0.0;

    double totalSim = 0.0;
    int searchStart = 0;
    int matchedInOrder = 0;

    for (final qw in query) {
      double bestSim = 0.0;
      int bestPos = -1;

      // Search from current ordered position first (preferred), fallback to whole target
      for (int j = searchStart; j < target.length; j++) {
        final sim = _wordSimilarity(qw, target[j]);
        if (sim > bestSim) {
          bestSim = sim;
          bestPos = j;
          if (sim >= 0.99) break;
        }
      }

      if (bestSim < 0.65 && searchStart > 0) {
        for (int j = 0; j < searchStart; j++) {
          final sim = _wordSimilarity(qw, target[j]) * 0.82; // slight out-of-order penalty
          if (sim > bestSim) {
            bestSim = sim;
            bestPos = j;
          }
        }
      }

      if (bestSim >= 0.58) {
        totalSim += bestSim;
        if (bestPos >= searchStart) {
          searchStart = bestPos + 1;
          matchedInOrder++;
        }
      }
    }

    final queryCoverage = totalSim / query.length;
    final orderFactor = query.length <= 1 ? 1.0 : (0.85 + 0.15 * (matchedInOrder / query.length));
    // Slight preference when target length is close to query length (avoid matching 100-word ayahs on 2 words)
    final lengthRatio = min(query.length, target.length) / max(query.length, target.length);
    final lengthBonus = 0.88 + (0.12 * sqrt(lengthRatio));

    return (queryCoverage * orderFactor * lengthBonus).clamp(0.0, 1.0);
  }

  /// Normalized similarity (0..1) between two Arabic words using Levenshtein distance.
  static double _wordSimilarity(String a, String b) {
    if (a == b) return 1.0;
    if (a.isEmpty || b.isEmpty) return 0.0;
    final maxLen = max(a.length, b.length);
    if ((a.length - b.length).abs() > maxLen * 0.6) return 0.0;
    final dist = _levenshtein(a, b);
    return (1.0 - dist / maxLen).clamp(0.0, 1.0);
  }

  static int _levenshtein(String a, String b) {
    final m = a.length;
    final n = b.length;
    var prev = List<int>.generate(n + 1, (j) => j);
    var curr = List<int>.filled(n + 1, 0);
    for (int i = 1; i <= m; i++) {
      curr[0] = i;
      for (int j = 1; j <= n; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        curr[j] = min(
          min(curr[j - 1] + 1, prev[j] + 1),
          prev[j - 1] + cost,
        );
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[n];
  }

  /// Evaluates a user's recitation word-by-word for the AI Recitation Coach.
  static RecitationEvaluation evaluateRecitation({
    required String expectedArabic,
    required String spokenArabic,
  }) {
    final displayWords = expectedArabic
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final spokenNorm = normalizeArabic(spokenArabic);
    final spokenWords = spokenNorm.isEmpty ? <String>[] : spokenNorm.split(' ');
    final spokenPhonWords = toPhoneticSkeleton(spokenNorm)
        .split(' ')
        .where((w) => w.isNotEmpty)
        .toList();

    final diffs = <RecitationWordDiff>[];
    int cursor = 0;
    double scoreSum = 0.0;

    for (final rawWord in displayWords) {
      final expNorm = normalizeArabic(rawWord);
      final expPhon = toPhoneticSkeleton(expNorm);

      double bestSim = 0.0;
      int bestIdx = -1;

      for (int j = cursor; j < min(spokenWords.length, cursor + 4); j++) {
        final s1 = _wordSimilarity(expNorm, spokenWords[j]);
        final s2 = j < spokenPhonWords.length
            ? _wordSimilarity(expPhon, spokenPhonWords[j]) * 0.92
            : 0.0;
        final sim = max(s1, s2);
        if (sim > bestSim) {
          bestSim = sim;
          bestIdx = j;
        }
      }

      if (bestSim >= 0.80) {
        diffs.add(RecitationWordDiff(
          expectedWord: rawWord,
          status: WordDiffStatus.correct,
        ));
        scoreSum += 1.0;
        cursor = bestIdx + 1;
      } else if (bestSim >= 0.52) {
        diffs.add(RecitationWordDiff(
          expectedWord: rawWord,
          status: WordDiffStatus.close,
        ));
        scoreSum += 0.6;
        cursor = bestIdx + 1;
      } else {
        diffs.add(RecitationWordDiff(
          expectedWord: rawWord,
          status: WordDiffStatus.missing,
        ));
      }
    }

    final accuracy = displayWords.isEmpty ? 0.0 : scoreSum / displayWords.length;
    return RecitationEvaluation(
      wordDiffs: diffs,
      accuracy: accuracy,
      isPerfect: accuracy >= 0.92,
    );
  }

  /// Embedded core offline corpus (Al-Fatiha, Ayat Al-Kursi, Al-Kawthar, Al-Ikhlas, Al-Falaq, An-Nas).
  static List<AyahEntry> _buildOfflineCoreEntries() {
    const rawCore = <Map<String, dynamic>>[
      // Surah 1: Al-Fatiha
      {
        'g': 1, 's': 1, 'sn': 'سُورَةُ ٱلْفَاتِحَةِ', 'se': 'Al-Faatiha', 'r': 'Meccan', 't': 7, 'n': 1,
        'u': 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
        'c': 'بسم الله الرحمن الرحيم',
        'fr': 'Au nom d\'Allah, le Tout Miséricordieux, le Très Miséricordieux.',
        'ph': 'Bismi Allahi alrrahmani alrraheemi',
      },
      {
        'g': 2, 's': 1, 'sn': 'سُورَةُ ٱلْفَاتِحَةِ', 'se': 'Al-Faatiha', 'r': 'Meccan', 't': 7, 'n': 2,
        'u': 'ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ',
        'c': 'الحمد لله رب العالمين',
        'fr': 'Louange à Allah, Seigneur de l\'univers.',
        'ph': 'Alhamdu lillahi rabbi alAAalameena',
      },
      {
        'g': 3, 's': 1, 'sn': 'سُورَةُ ٱلْفَاتِحَةِ', 'se': 'Al-Faatiha', 'r': 'Meccan', 't': 7, 'n': 3,
        'u': 'ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
        'c': 'الرحمن الرحيم',
        'fr': 'Le Tout Miséricordieux, le Très Miséricordieux,',
        'ph': 'Alrrahmani alrraheemi',
      },
      {
        'g': 4, 's': 1, 'sn': 'سُورَةُ ٱلْفَاتِحَةِ', 'se': 'Al-Faatiha', 'r': 'Meccan', 't': 7, 'n': 4,
        'u': 'مَٰلِكِ يَوْمِ ٱلدِّينِ',
        'c': 'مالك يوم الدين',
        'fr': 'Maître du Jour de la rétribution.',
        'ph': 'Maliki yawmi alddeeni',
      },
      {
        'g': 5, 's': 1, 'sn': 'سُورَةُ ٱلْفَاتِحَةِ', 'se': 'Al-Faatiha', 'r': 'Meccan', 't': 7, 'n': 5,
        'u': 'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ',
        'c': 'إياك نعبد وإياك نستعين',
        'fr': 'C\'est Toi [Seul] que nous adorons, et c\'est Toi [Seul] dont nous implorons secours.',
        'ph': 'Iyyaka naAAbudu wa-iyyaka nastaAAeenu',
      },
      {
        'g': 6, 's': 1, 'sn': 'سُورَةُ ٱلْفَاتِحَةِ', 'se': 'Al-Faatiha', 'r': 'Meccan', 't': 7, 'n': 6,
        'u': 'ٱهْدِنَا ٱلصِّرَٰطَ ٱلْمُسْتَقِيمَ',
        'c': 'اهدنا الصراط المستقيم',
        'fr': 'Guide-nous dans le droit chemin,',
        'ph': 'Ihdina alssirata almustaqeema',
      },
      {
        'g': 7, 's': 1, 'sn': 'سُورَةُ ٱلْفَاتِحَةِ', 'se': 'Al-Faatiha', 'r': 'Meccan', 't': 7, 'n': 7,
        'u': 'صِرَٰطَ ٱلَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ ٱلْمَغْضُوبِ عَلَيْهِمْ وَلَا ٱلضَّآلِّينَ',
        'c': 'صراط الذين أنعمت عليهم غير المغضوب عليهم ولا الضالين',
        'fr': 'le chemin de ceux que Tu as comblés de faveurs, non pas de ceux qui ont encouru Ta colère, ni des égarés.',
        'ph': 'Sirata allatheena anAAamta AAalayhim ghayri almaghdoobi AAalayhim wala alddalleena',
      },
      // Ayat Al-Kursi (2:255)
      {
        'g': 262, 's': 2, 'sn': 'سُورَةُ البَقَرَةِ', 'se': 'Al-Baqara', 'r': 'Medinan', 't': 286, 'n': 255,
        'u': 'ٱللَّهُ لَآ إِلَٰهَ إِلَّا هُوَ ٱلْحَىُّ ٱلْقَيُّومُ ۚ لَا تَأْخُذُهُۥ سِنَةٌ وَلَا نَوْمٌ ۚ لَّهُۥ مَا فِى ٱلسَّمَٰوَٰتِ وَمَا فِى ٱلْأَرْضِ',
        'c': 'الله لا إله إلا هو الحي القيوم لا تأخذه سنة ولا نوم له ما في السماوات وما في الأرض',
        'fr': 'Allah ! Point de divinité à part Lui, le Vivant, Celui qui subsiste par Lui-même. Ni somnolence ni sommeil ne Le saisissent.',
        'ph': 'Allahu la ilaha illa huwa alhayyu alqayyoomu...',
      },
      // Surah 108: Al-Kawthar
      {
        'g': 6205, 's': 108, 'sn': 'سُورَةُ الكَوْثَرِ', 'se': 'Al-Kawthar', 'r': 'Meccan', 't': 3, 'n': 1,
        'u': 'إِنَّآ أَعْطَيْنَٰكَ ٱلْكَوْثَرَ',
        'c': 'إنا أعطيناك الكوثر',
        'fr': 'Nous t\'avons certes accordé l\'Abondance.',
        'ph': 'Inna aAAtaynaka alkawthara',
      },
      {
        'g': 6206, 's': 108, 'sn': 'سُورَةُ الكَوْثَرِ', 'se': 'Al-Kawthar', 'r': 'Meccan', 't': 3, 'n': 2,
        'u': 'فَصَلِّ لِرَبِّكَ وَٱنْحَرْ',
        'c': 'فصل لربك وانحر',
        'fr': 'Accomplis la Salat pour ton Seigneur et sacrifie.',
        'ph': 'Fasalli lirabbika wainhar',
      },
      {
        'g': 6207, 's': 108, 'sn': 'سُورَةُ الكَوْثَرِ', 'se': 'Al-Kawthar', 'r': 'Meccan', 't': 3, 'n': 3,
        'u': 'إِنَّ شَانِئَكَ هُوَ ٱلْأَبْتَرُ',
        'c': 'إن شانئك هو الأبتر',
        'fr': 'Celui qui te hait sera certes, sans postérité.',
        'ph': 'Inna shani-aka huwa al-abtaru',
      },
      // Surah 112: Al-Ikhlas
      {
        'g': 6222, 's': 112, 'sn': 'سُورَةُ الإِخْلَاصِ', 'se': 'Al-Ikhlaas', 'r': 'Meccan', 't': 4, 'n': 1,
        'u': 'قُلْ هُوَ ٱللَّهُ أَحَدٌ',
        'c': 'قل هو الله أحد',
        'fr': 'Dis : « Il est Allah, Unique.',
        'ph': 'Qul huwa Allahu ahadun',
      },
      {
        'g': 6223, 's': 112, 'sn': 'سُورَةُ الإِخْلَاصِ', 'se': 'Al-Ikhlaas', 'r': 'Meccan', 't': 4, 'n': 2,
        'u': 'ٱللَّهُ ٱلصَّمَدُ',
        'c': 'الله الصمد',
        'fr': 'Allah, Le Seul à être imploré pour ce que nous désirons.',
        'ph': 'Allahu alssamadu',
      },
      {
        'g': 6224, 's': 112, 'sn': 'سُورَةُ الإِخْلَاصِ', 'se': 'Al-Ikhlaas', 'r': 'Meccan', 't': 4, 'n': 3,
        'u': 'لَمْ يَلِدْ وَلَمْ يُولَدْ',
        'c': 'لم يلد ولم يولد',
        'fr': 'Il n\'a jamais engendré, n\'a pas été engendré non plus.',
        'ph': 'Lam yalid walam yooladu',
      },
      {
        'g': 6225, 's': 112, 'sn': 'سُورَةُ الإِخْلَاصِ', 'se': 'Al-Ikhlaas', 'r': 'Meccan', 't': 4, 'n': 4,
        'u': 'وَلَمْ يَكُن لَّهُۥ كُفُوًا أَحَدٌۢ',
        'c': 'ولم يكن له كفوا أحد',
        'fr': 'Et nul n\'est égal à Lui ».',
        'ph': 'Walam yakun lahu kufuwan ahadun',
      },
      // Surah 113: Al-Falaq
      {
        'g': 6226, 's': 113, 'sn': 'سُورَةُ الفَلَقِ', 'se': 'Al-Falaq', 'r': 'Meccan', 't': 5, 'n': 1,
        'u': 'قُلْ أَعُوذُ بِرَبِّ ٱلْفَلَقِ',
        'c': 'قل أعوذ برب الفلق',
        'fr': 'Dis : « Je cherche protection auprès du Seigneur de l\'aube naissante,',
        'ph': 'Qul aAAoothu birabbi alfalaqi',
      },
      {
        'g': 6227, 's': 113, 'sn': 'سُورَةُ الفَلَقِ', 'se': 'Al-Falaq', 'r': 'Meccan', 't': 5, 'n': 2,
        'u': 'مِن شَرِّ مَا خَلَقَ',
        'c': 'من شر ما خلق',
        'fr': 'contre le mal des êtres qu\'Il a créés,',
        'ph': 'Min sharri ma khalaqa',
      },
      {
        'g': 6228, 's': 113, 'sn': 'سُورَةُ الفَلَقِ', 'se': 'Al-Falaq', 'r': 'Meccan', 't': 5, 'n': 3,
        'u': 'وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ',
        'c': 'ومن شر غاسق إذا وقب',
        'fr': 'contre le mal de l\'obscurité quand elle s\'approfondit,',
        'ph': 'Wamin sharri ghasiqin itha waqaba',
      },
      {
        'g': 6229, 's': 113, 'sn': 'سُورَةُ الفَلَقِ', 'se': 'Al-Falaq', 'r': 'Meccan', 't': 5, 'n': 4,
        'u': 'وَمِن شَرِّ ٱلنَّفَّٰثَٰتِ فِى ٱلْعُقَدِ',
        'c': 'ومن شر النفاثات في العقد',
        'fr': 'contre le mal de celles qui soufflent sur les nœuds,',
        'ph': 'Wamin sharri alnnaffathati fee alAAuqadi',
      },
      {
        'g': 6230, 's': 113, 'sn': 'سُورَةُ الفَلَقِ', 'se': 'Al-Falaq', 'r': 'Meccan', 't': 5, 'n': 5,
        'u': 'وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ',
        'c': 'ومن شر حاسد إذا حسد',
        'fr': 'et contre le mal de l\'envieux quand il envie ».',
        'ph': 'Wamin sharri hasidin itha hasada',
      },
      // Surah 114: An-Nas
      {
        'g': 6231, 's': 114, 'sn': 'سُورَةُ النَّاسِ', 'se': 'An-Naas', 'r': 'Meccan', 't': 6, 'n': 1,
        'u': 'قُلْ أَعُوذُ بِرَبِّ ٱلنَّاسِ',
        'c': 'قل أعوذ برب الناس',
        'fr': 'Dis : « Je cherche protection auprès du Seigneur des hommes.',
        'ph': 'Qul aAAoothu birabbi alnnasi',
      },
      {
        'g': 6232, 's': 114, 'sn': 'سُورَةُ النَّاسِ', 'se': 'An-Naas', 'r': 'Meccan', 't': 6, 'n': 2,
        'u': 'مَلِكِ ٱلنَّاسِ',
        'c': 'ملك الناس',
        'fr': 'Le Souverain des hommes,',
        'ph': 'Maliki alnnasi',
      },
      {
        'g': 6233, 's': 114, 'sn': 'سُورَةُ النَّاسِ', 'se': 'An-Naas', 'r': 'Meccan', 't': 6, 'n': 3,
        'u': 'إِلَٰهِ ٱلنَّاسِ',
        'c': 'إله الناس',
        'fr': 'Dieu des hommes,',
        'ph': 'Ilahi alnnasi',
      },
      {
        'g': 6234, 's': 114, 'sn': 'سُورَةُ النَّاسِ', 'se': 'An-Naas', 'r': 'Meccan', 't': 6, 'n': 4,
        'u': 'مِن شَرِّ ٱلْوَسْوَاسِ ٱلْخَنَّاسِ',
        'c': 'من شر الوسواس الخناس',
        'fr': 'contre le mal du mauvais conseiller, furtif,',
        'ph': 'Min sharri alwaswasi alkhannasi',
      },
      {
        'g': 6235, 's': 114, 'sn': 'سُورَةُ النَّاسِ', 'se': 'An-Naas', 'r': 'Meccan', 't': 6, 'n': 5,
        'u': 'ٱلَّذِى يُوَسْوِسُ فِى صُدُورِ ٱلنَّاسِ',
        'c': 'الذي يوسوس في صدور الناس',
        'fr': 'qui souffle le mal dans les poitrines des hommes,',
        'ph': 'Allathee yuwaswisu fee sudoori alnnasi',
      },
      {
        'g': 6236, 's': 114, 'sn': 'سُورَةُ النَّاسِ', 'se': 'An-Naas', 'r': 'Meccan', 't': 6, 'n': 6,
        'u': 'مِنَ ٱلْجِنَّةِ وَٱلنَّاسِ',
        'c': 'من الجنة والناس',
        'fr': 'qu\'il (le conseiller) soit un djinn, ou un être humain ».',
        'ph': 'Mina aljinnati waalnnasi',
      },
    ];

    return rawCore.map((m) {
      return _createAyahEntry(
        globalNumber: m['g'] as int,
        surahNumber: m['s'] as int,
        surahNameArabic: m['sn'] as String,
        surahEnglishName: m['se'] as String,
        revelationType: m['r'] as String,
        totalAyahsInSurah: m['t'] as int,
        numberInSurah: m['n'] as int,
        textUthmani: m['u'] as String,
        textSimple: m['c'] as String,
        frenchTranslation: m['fr'] as String?,
        transliteration: m['ph'] as String?,
      );
    }).toList();
  }
}

class _ScoreOutcome {
  final double score;
  final MatchStrategy strategy;
  const _ScoreOutcome(this.score, this.strategy);
}
