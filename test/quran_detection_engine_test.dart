import 'package:flutter_test/flutter_test.dart';
import 'package:quran_shazam/models/quran_models.dart';
import 'package:quran_shazam/services/quran_detection_engine.dart';
import 'package:quran_shazam/services/reciter_fingerprint_service.dart';

void main() {
  late QuranDetectionEngine engine;

  setUp(() {
    engine = QuranDetectionEngine()..loadOfflineCoreCorpus();
  });

  group('QuranDetectionEngine — Arabic & Rasm Normalization', () {
    test('strips diacritics and normalizes alef/hamza/taa marbuta', () {
      expect(
        QuranDetectionEngine.normalizeArabic('بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ'),
        'بسم الله الرحمن الرحيم',
      );
    });

    test('canonicalizes frequent MSA ASR spelling vs Quranic Rasm', () {
      expect(
        QuranDetectionEngine.normalizeArabic('الرحمان الرحيم'),
        'الرحمن الرحيم',
      );
      expect(
        QuranDetectionEngine.normalizeArabic('اهدنا السراط المستقيم'),
        'اهدنا الصرط المستقيم',
      );
    });
  });

  group('QuranDetectionEngine — Detection Accuracy', () {
    test('matches exact verse Al-Ikhlas 112:1 with high confidence', () {
      final matches = engine.search('قل هو الله أحد');
      expect(matches, isNotEmpty);
      expect(matches.first.primaryAyah.surahNumber, 112);
      expect(matches.first.primaryAyah.numberInSurah, 1);
      expect(matches.first.confidence, greaterThanOrEqualTo(0.95));
    });

    test('matches Basmala alone to Al-Fatiha 1:1 instead of stripping it away', () {
      final matches = engine.search('بسم الله الرحمن الرحيم');
      expect(matches, isNotEmpty);
      expect(matches.first.primaryAyah.surahNumber, 1);
      expect(matches.first.primaryAyah.numberInSurah, 1);
    });

    test('strips leading Basmala when followed by another surah verse', () {
      final matches = engine.search('بسم الله الرحمن الرحيم قل هو الله أحد');
      expect(matches, isNotEmpty);
      expect(matches.first.primaryAyah.surahNumber, 112);
      expect(matches.first.primaryAyah.numberInSurah, 1);
    });

    test('tolerates ASR phonetic/orthographic mistakes (الضالين -> الظالين, الصراط -> السراط)', () {
      final matches = engine.search('اهدنا السراط المستقيم');
      expect(matches, isNotEmpty);
      expect(matches.first.primaryAyah.surahNumber, 1);
      expect(matches.first.primaryAyah.numberInSurah, 6);

      final matches2 = engine.search('غير المغضوب عليهم ولا الظالين');
      expect(matches2, isNotEmpty);
      expect(matches2.first.primaryAyah.surahNumber, 1);
      expect(matches2.first.primaryAyah.numberInSurah, 7);
    });

    test('matches partial recitation of long verse (Ayat Al-Kursi 2:255)', () {
      final matches = engine.search('لا تأخذه سنة ولا نوم');
      expect(matches, isNotEmpty);
      expect(matches.first.primaryAyah.surahNumber, 2);
      expect(matches.first.primaryAyah.numberInSurah, 255);
    });

    test('matches multi-verse continuous recitation across verse boundary', () {
      final matches = engine.search('قل هو الله أحد الله الصمد');
      expect(matches, isNotEmpty);
      expect(matches.first.primaryAyah.surahNumber, 112);
      expect(matches.first.primaryAyah.numberInSurah, 1);
      expect(matches.first.nextAyah?.numberInSurah, 2);
      expect(matches.first.strategy, MatchStrategy.multiVerse);
    });
  });

  group('QuranDetectionEngine — Recitation Coach Word-by-Word Evaluation', () {
    test('marks all words correct for accurate recitation', () {
      final eval = QuranDetectionEngine.evaluateRecitation(
        expectedArabic: 'قُلْ هُوَ اللَّهُ أَحَدٌ',
        spokenArabic: 'قل هو الله احد',
      );
      expect(eval.isPerfect, isTrue);
      expect(eval.accuracyPercent, 100);
      expect(eval.wordDiffs.every((d) => d.status == WordDiffStatus.correct), isTrue);
    });

    test('flags missing words accurately', () {
      final eval = QuranDetectionEngine.evaluateRecitation(
        expectedArabic: 'قُلْ هُوَ اللَّهُ أَحَدٌ',
        spokenArabic: 'قل هو احد',
      );
      expect(eval.isPerfect, isFalse);
      expect(eval.wordDiffs[2].status, WordDiffStatus.missing);
      expect(eval.wordDiffs[3].status, WordDiffStatus.correct);
    });
  });

  group('Context Window & Reciter Acoustic Fingerprint', () {
    test('returns surrounding context verses (N-1, N, N+1)', () {
      final match = engine.search('الله الصمد').first;
      final ctx = engine.getContextWindow(match.primaryAyah, radius: 1);
      expect(ctx.map((a) => a.numberInSurah).toList(), [1, 2, 3]);
    });

    test('estimates reciter probability distribution from telemetry', () {
      final pred = ReciterFingerprintService.analyzeTelemetry(
        soundLevels: [0.1, 0.7, 0.8, 0.2, 0.9, 0.6, 0.15, 0.85],
        elapsed: const Duration(seconds: 6),
        wordCount: 7,
      );
      expect(pred, isNotNull);
      expect(pred!.topMatch.probability, greaterThan(0.15));
      expect(pred.alternatives.length, 2);
      expect(pred.wordsPerMinute, greaterThan(30));
    });
  });
}
