/// Domain models for Sami3a (Quran Shazam).
library;

class SurahInfo {
  final int number;
  final String nameArabic;
  final String englishName;
  final String englishNameTranslation;
  final String revelationType;
  final int numberOfAyahs;

  const SurahInfo({
    required this.number,
    required this.nameArabic,
    required this.englishName,
    this.englishNameTranslation = '',
    this.revelationType = 'Meccan',
    this.numberOfAyahs = 0,
  });

  bool get isMeccan => revelationType.toLowerCase() == 'meccan';
  String get revelationLabelFr => isMeccan ? 'Mecquoise' : 'Médinoise';

  factory SurahInfo.fromJson(Map<String, dynamic> json) {
    final ayahs = json['ayahs'];
    return SurahInfo(
      number: (json['number'] as num?)?.toInt() ?? 1,
      nameArabic: (json['name'] as String?) ?? '',
      englishName: (json['englishName'] as String?) ?? '',
      englishNameTranslation: (json['englishNameTranslation'] as String?) ?? '',
      revelationType: (json['revelationType'] as String?) ?? 'Meccan',
      numberOfAyahs: (json['numberOfAyahs'] as num?)?.toInt() ??
          (ayahs is List ? ayahs.length : 0),
    );
  }
}

class AyahEntry {
  final int globalNumber;
  final int surahNumber;
  final String surahNameArabic;
  final String surahEnglishName;
  final String revelationType;
  final int totalAyahsInSurah;
  final int numberInSurah;
  final String textUthmani;
  final String textSimple;
  final String normalizedText;
  final List<String> normalizedWords;
  final String phoneticSkeleton;
  final List<String> phoneticWords;
  final Set<String> charTrigrams;
  final String? frenchTranslation;
  final String? transliteration;

  const AyahEntry({
    required this.globalNumber,
    required this.surahNumber,
    required this.surahNameArabic,
    required this.surahEnglishName,
    required this.revelationType,
    required this.totalAyahsInSurah,
    required this.numberInSurah,
    required this.textUthmani,
    required this.textSimple,
    required this.normalizedText,
    required this.normalizedWords,
    required this.phoneticSkeleton,
    required this.phoneticWords,
    required this.charTrigrams,
    this.frenchTranslation,
    this.transliteration,
  });

  /// High-quality CORS-enabled verse-by-verse audio URL (EveryAyah CDN — works on iOS Safari, Web & Mobile).
  String get audioUrl => QuranAudioUrl.ayahUrl(
        surahNumber: surahNumber,
        ayahNumber: numberInSurah,
      );

  SurahInfo toSurahInfo() => SurahInfo(
        number: surahNumber,
        nameArabic: surahNameArabic,
        englishName: surahEnglishName,
        revelationType: revelationType,
        numberOfAyahs: totalAyahsInSurah,
      );
}

enum MatchStrategy {
  exact,
  multiVerse,
  fuzzyWord,
  phonetic,
}

enum DetectionSource {
  nativeSpeech,
  whisperQuranAi,
  textSearch,
  autoSami3a,
}

enum DetectionMode {
  hybridNative,
  whisperQuranAi,
}

enum WhisperProvider {
  onDeviceTarteel,
  huggingfaceTarteel,
  openaiWhisper,
  customServer,
}

class DetectionMatch {
  final AyahEntry primaryAyah;
  final AyahEntry? nextAyah;
  final double confidence; // 0.0 .. 1.0
  final MatchStrategy strategy;
  final String matchedQuery;
  final DetectionSource source;
  final ReciterPrediction? reciterPrediction;

  const DetectionMatch({
    required this.primaryAyah,
    this.nextAyah,
    required this.confidence,
    required this.strategy,
    required this.matchedQuery,
    this.source = DetectionSource.nativeSpeech,
    this.reciterPrediction,
  });

  DetectionMatch copyWith({
    DetectionSource? source,
    ReciterPrediction? reciterPrediction,
  }) =>
      DetectionMatch(
        primaryAyah: primaryAyah,
        nextAyah: nextAyah,
        confidence: confidence,
        strategy: strategy,
        matchedQuery: matchedQuery,
        source: source ?? this.source,
        reciterPrediction: reciterPrediction ?? this.reciterPrediction,
      );

  int get confidencePercent => (confidence * 100).round().clamp(1, 100);

  String get referenceLabel {
    if (nextAyah != null) {
      return 'Sourate ${primaryAyah.surahEnglishName} • Versets ${primaryAyah.numberInSurah}–${nextAyah!.numberInSurah}';
    }
    return 'Sourate ${primaryAyah.surahEnglishName} • Verset ${primaryAyah.numberInSurah}';
  }

  String get strategyLabelFr {
    switch (strategy) {
      case MatchStrategy.exact:
        return 'Correspondance exacte';
      case MatchStrategy.multiVerse:
        return 'Suite de versets';
      case MatchStrategy.fuzzyWord:
        return 'Correspondance intelligente';
      case MatchStrategy.phonetic:
        return 'Correspondance phonétique';
    }
  }

  String get sourceLabelFr {
    switch (source) {
      case DetectionSource.nativeSpeech:
        return 'Micro + Phonétique';
      case DetectionSource.whisperQuranAi:
        return 'Whisper Coran IA';
      case DetectionSource.textSearch:
        return 'Recherche texte';
      case DetectionSource.autoSami3a:
        return 'Auto-Sami3a';
    }
  }

  String get combinedArabicText {
    if (nextAyah != null) {
      return '${primaryAyah.textUthmani} ۝ ${nextAyah!.textUthmani}';
    }
    return primaryAyah.textUthmani;
  }
}

class RecognitionHistoryItem {
  final DetectionMatch match;
  final DateTime timestamp;
  final bool isFavorite;

  const RecognitionHistoryItem({
    required this.match,
    required this.timestamp,
    this.isFavorite = false,
  });

  RecognitionHistoryItem copyWith({bool? isFavorite}) => RecognitionHistoryItem(
        match: match,
        timestamp: timestamp,
        isFavorite: isFavorite ?? this.isFavorite,
      );

  Map<String, dynamic> toCompactJson() => {
        'g': match.primaryAyah.globalNumber,
        'ng': match.nextAyah?.globalNumber,
        'c': match.confidence,
        'st': match.strategy.index,
        'src': match.source.index,
        'q': match.matchedQuery,
        'ts': timestamp.millisecondsSinceEpoch,
        'fav': isFavorite,
      };
}

class ReciterMoshaf {
  final int id;
  final String name;
  final String serverUrl;
  final int surahTotal;
  final List<int> availableSurahs;

  const ReciterMoshaf({
    required this.id,
    required this.name,
    required this.serverUrl,
    required this.surahTotal,
    required this.availableSurahs,
  });

  bool get isComplete => surahTotal >= 114;
  bool get isWarsh => name.toLowerCase().contains('warsh');
  bool get isHafs => name.toLowerCase().contains('hafs');
  bool get isMujawwad =>
      name.toLowerCase().contains('mujawwad') || name.toLowerCase().contains('modjaouad');
  bool get isQalun =>
      name.toLowerCase().contains('qalun') || name.toLowerCase().contains('qaloon');

  String surahAudioUrl(int surahNumber) {
    final base = serverUrl.endsWith('/') ? serverUrl : '$serverUrl/';
    final padded = surahNumber.toString().padLeft(3, '0');
    return '$base$padded.mp3';
  }

  factory ReciterMoshaf.fromCompactJson(Map<String, dynamic> j) {
    final list = ((j['s'] as List<dynamic>?) ?? const [])
        .map((e) => (e as num).toInt())
        .toList();
    return ReciterMoshaf(
      id: (j['id'] as num?)?.toInt() ?? 0,
      name: (j['name'] as String?) ?? 'Hafs',
      serverUrl: (j['srv'] as String?) ?? '',
      surahTotal: (j['cnt'] as num?)?.toInt() ?? list.length,
      availableSurahs: list,
    );
  }
}

class ReciterInfo {
  final int id;
  final String key;
  final String name;
  final String nameArabic;
  final String style;
  final String server;
  final String? photoAsset;
  final String? photoUrl;
  final List<ReciterMoshaf> moshafs;
  final double typicalWpm; // average words per minute
  final double typicalDynamicRange; // 0..1 expressive variance
  final double typicalPauseRatio; // 0..1 silence/breath ratio

  const ReciterInfo({
    this.id = 0,
    required this.key,
    required this.name,
    this.nameArabic = '',
    required this.style,
    required this.server,
    this.photoAsset,
    this.photoUrl,
    this.moshafs = const [],
    this.typicalWpm = 72,
    this.typicalDynamicRange = 0.5,
    this.typicalPauseRatio = 0.25,
  });

  bool get hasPhoto =>
      (photoAsset != null && photoAsset!.isNotEmpty) ||
      (photoUrl != null && photoUrl!.isNotEmpty);

  ReciterMoshaf get primaryMoshaf {
    if (moshafs.isNotEmpty) return moshafs.first;
    final base = server.startsWith('http')
        ? (server.endsWith('/') ? server : '$server/')
        : 'https://server$server.mp3quran.net/$key/';
    return ReciterMoshaf(
      id: id,
      name: style,
      serverUrl: base,
      surahTotal: 114,
      availableSurahs: List<int>.generate(114, (i) => i + 1),
    );
  }

  int get maxSurahCount {
    if (moshafs.isEmpty) return 114;
    return moshafs.map((m) => m.surahTotal).reduce((a, b) => a > b ? a : b);
  }

  bool get hasWarsh => moshafs.any((m) => m.isWarsh);
  bool get hasHafs => moshafs.isEmpty || moshafs.any((m) => m.isHafs);
  bool get hasMujawwad => moshafs.any((m) => m.isMujawwad);
  bool get hasCompleteQuran => maxSurahCount >= 114;

  String surahAudioUrl(int surahNumber, {ReciterMoshaf? moshaf}) {
    final target = moshaf ?? primaryMoshaf;
    return target.surahAudioUrl(surahNumber);
  }

  factory ReciterInfo.fromCompactJson(Map<String, dynamic> j) {
    final mList = ((j['m'] as List<dynamic>?) ?? const [])
        .map((e) => ReciterMoshaf.fromCompactJson(e as Map<String, dynamic>))
        .where((m) => m.serverUrl.isNotEmpty)
        .toList()
      ..sort((a, b) {
        final cmp = b.surahTotal.compareTo(a.surahTotal);
        if (cmp != 0) return cmp;
        return (b.isHafs ? 1 : 0).compareTo(a.isHafs ? 1 : 0);
      });
    final id = (j['id'] as num?)?.toInt() ?? 0;
    final first = mList.isNotEmpty ? mList.first : null;
    return ReciterInfo(
      id: id,
      key: 'mp3q_$id',
      name: (j['name'] as String?) ?? '',
      nameArabic: (j['ar'] as String?) ?? '',
      style: first?.name ?? 'Hafs',
      server: first?.serverUrl ?? '',
      photoAsset: j['img'] as String?,
      photoUrl: j['imgUrl'] as String?,
      moshafs: mList,
    );
  }
}

enum ReaderThemeMode {
  shazamDark,
  oledBlack,
  sepiaParchment,
}

class ReaderAudioReciter {
  final String edition;
  final String everyAyahFolder;
  final String name;
  final String shortName;
  final String photoAsset;

  const ReaderAudioReciter({
    required this.edition,
    required this.everyAyahFolder,
    required this.name,
    required this.shortName,
    required this.photoAsset,
  });

  String ayahAudioUrl(int surahNumber, int ayahNumber) {
    final s = surahNumber.toString().padLeft(3, '0');
    final a = ayahNumber.toString().padLeft(3, '0');
    return 'https://everyayah.com/data/$everyAyahFolder/$s$a.mp3';
  }
}

/// CORS-safe verse-by-verse audio URL resolver backed by EveryAyah CDN.
class QuranAudioUrl {
  static String ayahUrl({
    required int surahNumber,
    required int ayahNumber,
    String edition = 'ar.alafasy',
  }) {
    final reciter = kReaderAudioReciters.firstWhere(
      (r) => r.edition == edition,
      orElse: () => kReaderAudioReciters.first,
    );
    return reciter.ayahAudioUrl(surahNumber, ayahNumber);
  }
}

const List<ReaderAudioReciter> kReaderAudioReciters = [
  ReaderAudioReciter(
    edition: 'ar.alafasy',
    everyAyahFolder: 'Alafasy_128kbps',
    name: 'Mishary Rashid Alafasy',
    shortName: 'Alafasy',
    photoAsset: 'assets/reciters/123.jpg',
  ),
  ReaderAudioReciter(
    edition: 'ar.husary',
    everyAyahFolder: 'Husary_128kbps',
    name: 'Mahmoud Khalil Al-Husary',
    shortName: 'Al-Husary',
    photoAsset: 'assets/reciters/118.jpg',
  ),
  ReaderAudioReciter(
    edition: 'ar.minshawi',
    everyAyahFolder: 'Minshawy_Murattal_128kbps',
    name: 'Mohamed Siddiq Al-Minshawi',
    shortName: 'Al-Minshawi',
    photoAsset: 'assets/reciters/112.jpg',
  ),
  ReaderAudioReciter(
    edition: 'ar.abdulbasitmurattal',
    everyAyahFolder: 'Abdul_Basit_Murattal_192kbps',
    name: 'Abdul Basit (Murattal)',
    shortName: 'Abdul Basit',
    photoAsset: 'assets/reciters/51.jpg',
  ),
  ReaderAudioReciter(
    edition: 'ar.abdurrahmaansudais',
    everyAyahFolder: 'Abdurrahmaan_As-Sudais_192kbps',
    name: 'Abdul Rahman Al-Sudais',
    shortName: 'Al-Sudais',
    photoAsset: 'assets/reciters/54.jpg',
  ),
  ReaderAudioReciter(
    edition: 'ar.mahermuaiqly',
    everyAyahFolder: 'MaherAlMuaiqly128kbps',
    name: 'Maher Al-Muaiqly',
    shortName: 'Al-Muaiqly',
    photoAsset: 'assets/reciters/102.jpg',
  ),
];

class ReciterCandidate {
  final ReciterInfo reciter;
  final double probability; // 0..1
  const ReciterCandidate({required this.reciter, required this.probability});

  int get percent => (probability * 100).round().clamp(1, 99);
}

class ReciterPrediction {
  final ReciterCandidate topMatch;
  final List<ReciterCandidate> alternatives;
  final int wordsPerMinute;
  final String tempoLabel;
  final String engineLabel;
  final bool isRemoteModel;

  const ReciterPrediction({
    required this.topMatch,
    required this.alternatives,
    required this.wordsPerMinute,
    required this.tempoLabel,
    required this.engineLabel,
    this.isRemoteModel = false,
  });
}

class LastReadPosition {
  final int surahNumber;
  final String surahEnglishName;
  final String surahArabicName;
  final int ayahNumber;
  final DateTime updatedAt;

  const LastReadPosition({
    required this.surahNumber,
    required this.surahEnglishName,
    required this.surahArabicName,
    required this.ayahNumber,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        's': surahNumber,
        'en': surahEnglishName,
        'ar': surahArabicName,
        'a': ayahNumber,
        'ts': updatedAt.millisecondsSinceEpoch,
      };

  factory LastReadPosition.fromJson(Map<String, dynamic> j) => LastReadPosition(
        surahNumber: (j['s'] as num).toInt(),
        surahEnglishName: (j['en'] as String?) ?? '',
        surahArabicName: (j['ar'] as String?) ?? '',
        ayahNumber: (j['a'] as num?)?.toInt() ?? 1,
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
          (j['ts'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
        ),
      );
}

/// Persistent Khatma reading plan (604 Madina Mushaf pages over N days).
class KhatmaPlan {
  final bool isActive;
  final int targetDays;
  final Set<int> completedPages;
  final int startEpochMs;

  const KhatmaPlan({
    this.isActive = false,
    this.targetDays = 30,
    this.completedPages = const {},
    this.startEpochMs = 0,
  });

  static const int totalPages = 604;

  int get pagesReadCount => completedPages.length.clamp(0, totalPages);
  double get progress => (pagesReadCount / totalPages).clamp(0.0, 1.0);
  int get percent => (progress * 100).round();
  int get pagesPerDay => (totalPages / (targetDays < 1 ? 30 : targetDays)).ceil();

  int get nextUnreadPage {
    for (int p = 1; p <= totalPages; p++) {
      if (!completedPages.contains(p)) return p;
    }
    return totalPages;
  }

  int get daysElapsed {
    if (startEpochMs <= 0) return 1;
    final diff = DateTime.now()
        .difference(DateTime.fromMillisecondsSinceEpoch(startEpochMs))
        .inDays;
    return (diff + 1).clamp(1, targetDays < 1 ? 30 : targetDays);
  }

  int get expectedPagesByToday => (daysElapsed * pagesPerDay).clamp(0, totalPages);
  int get remainingToday =>
      (expectedPagesByToday - pagesReadCount).clamp(0, totalPages);

  KhatmaPlan copyWith({
    bool? isActive,
    int? targetDays,
    Set<int>? completedPages,
    int? startEpochMs,
  }) =>
      KhatmaPlan(
        isActive: isActive ?? this.isActive,
        targetDays: targetDays ?? this.targetDays,
        completedPages: completedPages ?? this.completedPages,
        startEpochMs: startEpochMs ?? this.startEpochMs,
      );

  Map<String, dynamic> toJson() => {
        'act': isActive,
        'days': targetDays,
        'pgs': completedPages.toList(),
        'st': startEpochMs,
      };

  factory KhatmaPlan.fromJson(Map<String, dynamic> j) => KhatmaPlan(
        isActive: (j['act'] as bool?) ?? false,
        targetDays: (j['days'] as num?)?.toInt() ?? 30,
        completedPages: ((j['pgs'] as List<dynamic>?) ?? const [])
            .map((e) => (e as num).toInt())
            .toSet(),
        startEpochMs: (j['st'] as num?)?.toInt() ?? 0,
      );
}

/// Persistent Apple-Music-Replay-style listening & spiritual activity telemetry.
class ListeningReplayStats {
  final int totalSeconds;
  final int totalSessions;
  final Map<int, int> surahPlayCounts; // surahNumber -> sessions
  final Map<int, int> reciterSeconds; // reciterId -> listened seconds
  final Map<String, int> dailySeconds; // YYYY-MM-DD -> listened seconds

  const ListeningReplayStats({
    this.totalSeconds = 0,
    this.totalSessions = 0,
    this.surahPlayCounts = const {},
    this.reciterSeconds = const {},
    this.dailySeconds = const {},
  });

  int get totalMinutes => (totalSeconds / 60).round();

  int get activeDaysLast30 {
    final now = DateTime.now();
    int count = 0;
    for (int d = 0; d < 30; d++) {
      final dt = now.subtract(Duration(days: d));
      final key =
          '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
      if ((dailySeconds[key] ?? 0) >= 5) count++;
    }
    return count;
  }

  Map<String, dynamic> toJson() => {
        'sec': totalSeconds,
        'ses': totalSessions,
        'sc': surahPlayCounts.map((k, v) => MapEntry('$k', v)),
        'rs': reciterSeconds.map((k, v) => MapEntry('$k', v)),
        'ds': dailySeconds,
      };

  factory ListeningReplayStats.fromJson(Map<String, dynamic> j) {
    Map<int, int> parseIntMap(dynamic raw) {
      if (raw is! Map) return const {};
      final out = <int, int>{};
      raw.forEach((k, v) {
        final ik = int.tryParse('$k');
        if (ik != null && v is num) out[ik] = v.toInt();
      });
      return out;
    }

    Map<String, int> parseStrMap(dynamic raw) {
      if (raw is! Map) return const {};
      final out = <String, int>{};
      raw.forEach((k, v) {
        if (v is num) out['$k'] = v.toInt();
      });
      return out;
    }

    return ListeningReplayStats(
      totalSeconds: (j['sec'] as num?)?.toInt() ?? 0,
      totalSessions: (j['ses'] as num?)?.toInt() ?? 0,
      surahPlayCounts: parseIntMap(j['sc']),
      reciterSeconds: parseIntMap(j['rs']),
      dailySeconds: parseStrMap(j['ds']),
    );
  }
}

class AcademyStats {
  final int totalAnswered;
  final int totalCorrect;
  final int bestStreak;
  final int xp;
  final int dailyStreak;
  final String lastActiveDay; // YYYY-MM-DD
  final Set<String> completedLessons;
  final Set<String> masteredLetters;
  final Set<int> memorizedAyahs;

  const AcademyStats({
    this.totalAnswered = 0,
    this.totalCorrect = 0,
    this.bestStreak = 0,
    this.xp = 0,
    this.dailyStreak = 0,
    this.lastActiveDay = '',
    this.completedLessons = const {},
    this.masteredLetters = const {},
    this.memorizedAyahs = const {},
  });

  int get accuracyPercent =>
      totalAnswered == 0 ? 0 : ((totalCorrect / totalAnswered) * 100).round();

  int get level => (xp ~/ 150) + 1;
  double get levelProgress => (xp % 150) / 150.0;
  int get xpToNextLevel => 150 - (xp % 150);

  String get rankTitleFr {
    if (level >= 10) return 'Hafiz · الحافظ';
    if (level >= 7) return 'Maître Tajwid · المتقن';
    if (level >= 4) return 'Récitateur · المرتّل';
    if (level >= 2) return 'Lecteur · القارئ';
    return 'Débutant · المبتدئ';
  }

  AcademyStats copyWith({
    int? totalAnswered,
    int? totalCorrect,
    int? bestStreak,
    int? xp,
    int? dailyStreak,
    String? lastActiveDay,
    Set<String>? completedLessons,
    Set<String>? masteredLetters,
    Set<int>? memorizedAyahs,
  }) =>
      AcademyStats(
        totalAnswered: totalAnswered ?? this.totalAnswered,
        totalCorrect: totalCorrect ?? this.totalCorrect,
        bestStreak: bestStreak ?? this.bestStreak,
        xp: xp ?? this.xp,
        dailyStreak: dailyStreak ?? this.dailyStreak,
        lastActiveDay: lastActiveDay ?? this.lastActiveDay,
        completedLessons: completedLessons ?? this.completedLessons,
        masteredLetters: masteredLetters ?? this.masteredLetters,
        memorizedAyahs: memorizedAyahs ?? this.memorizedAyahs,
      );

  Map<String, dynamic> toJson() => {
        'ans': totalAnswered,
        'cor': totalCorrect,
        'stk': bestStreak,
        'xp': xp,
        'dstk': dailyStreak,
        'day': lastActiveDay,
        'les': completedLessons.toList(),
        'let': masteredLetters.toList(),
        'mem': memorizedAyahs.toList(),
      };

  factory AcademyStats.fromJson(Map<String, dynamic> j) => AcademyStats(
        totalAnswered: (j['ans'] as num?)?.toInt() ?? 0,
        totalCorrect: (j['cor'] as num?)?.toInt() ?? 0,
        bestStreak: (j['stk'] as num?)?.toInt() ?? 0,
        xp: (j['xp'] as num?)?.toInt() ?? 0,
        dailyStreak: (j['dstk'] as num?)?.toInt() ?? 0,
        lastActiveDay: (j['day'] as String?) ?? '',
        completedLessons:
            ((j['les'] as List<dynamic>?) ?? const []).map((e) => '$e').toSet(),
        masteredLetters:
            ((j['let'] as List<dynamic>?) ?? const []).map((e) => '$e').toSet(),
        memorizedAyahs: ((j['mem'] as List<dynamic>?) ?? const [])
            .map((e) => (e as num).toInt())
            .toSet(),
      );
}

class TafsirInfo {
  final String arabicMuyassar;
  final String frenchTranslation;
  final String revelationNote;
  final bool isFromCacheOrOffline;

  const TafsirInfo({
    required this.arabicMuyassar,
    required this.frenchTranslation,
    required this.revelationNote,
    this.isFromCacheOrOffline = false,
  });
}

enum WordDiffStatus { correct, close, missing }

class RecitationWordDiff {
  final String expectedWord;
  final WordDiffStatus status;

  const RecitationWordDiff({
    required this.expectedWord,
    required this.status,
  });
}

class RecitationEvaluation {
  final List<RecitationWordDiff> wordDiffs;
  final double accuracy; // 0..1
  final bool isPerfect;

  const RecitationEvaluation({
    required this.wordDiffs,
    required this.accuracy,
    required this.isPerfect,
  });

  int get accuracyPercent => (accuracy * 100).round().clamp(0, 100);
}
