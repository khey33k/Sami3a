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

  /// High-quality verse-by-verse audio URL (Mishary Alafasy 128kbps).
  String get audioUrl =>
      'https://cdn.islamic.network/quran/audio/128/ar.alafasy/$globalNumber.mp3';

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

class DetectionMatch {
  final AyahEntry primaryAyah;
  final AyahEntry? nextAyah;
  final double confidence; // 0.0 .. 1.0
  final MatchStrategy strategy;
  final String matchedQuery;

  const DetectionMatch({
    required this.primaryAyah,
    this.nextAyah,
    required this.confidence,
    required this.strategy,
    required this.matchedQuery,
  });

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
}

class ReciterInfo {
  final String key;
  final String name;
  final String style;
  final String server;

  const ReciterInfo({
    required this.key,
    required this.name,
    required this.style,
    required this.server,
  });

  String surahAudioUrl(int surahNumber) {
    final padded = surahNumber.toString().padLeft(3, '0');
    return 'https://server$server.mp3quran.net/$key/$padded.mp3';
  }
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
