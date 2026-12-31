import 'package:flutter/material.dart';

/// Core Tajwid visual color rules modeled after the standard Mushaf Al-Tajwid.
enum TajwidRule {
  ghunna,   // نّ / مّ — Nasalization (2 counts)
  qalqalah, // ق ط ب ج د with Sukun
  madd,     // ٓ / ٰ — Elongation (2..6 counts)
  ikhfa,    // نْ / Tanwin + Ikhfa/Iqlab letters
  idgham,   // نْ / Tanwin + ي ر م ل و ن
}

class TajwidRuleMeta {
  final TajwidRule rule;
  final String labelFr;
  final String shortFr;
  final String arabic;
  final Color darkColor;
  final Color sepiaColor;

  const TajwidRuleMeta({
    required this.rule,
    required this.labelFr,
    required this.shortFr,
    required this.arabic,
    required this.darkColor,
    required this.sepiaColor,
  });

  Color color({bool isSepia = false}) => isSepia ? sepiaColor : darkColor;
}

const List<TajwidRuleMeta> kTajwidRuleMetas = [
  TajwidRuleMeta(
    rule: TajwidRule.ghunna,
    labelFr: 'Ghunna (نّ / مّ)',
    shortFr: 'Ghunna',
    arabic: 'غُنَّة',
    darkColor: Color(0xFF2EE6A6),
    sepiaColor: Color(0xFF0B8A5C),
  ),
  TajwidRuleMeta(
    rule: TajwidRule.qalqalah,
    labelFr: 'Qalqalah (ق ط ب ج د)',
    shortFr: 'Qalqalah',
    arabic: 'قَلْقَلَة',
    darkColor: Color(0xFF38D4FF),
    sepiaColor: Color(0xFF0B6FA4),
  ),
  TajwidRuleMeta(
    rule: TajwidRule.madd,
    labelFr: 'Madd (Allongement)',
    shortFr: 'Madd',
    arabic: 'مَدّ',
    darkColor: Color(0xFFFF6B8B),
    sepiaColor: Color(0xFFC42B4F),
  ),
  TajwidRuleMeta(
    rule: TajwidRule.ikhfa,
    labelFr: 'Ikhfa & Iqlab',
    shortFr: 'Ikhfa',
    arabic: 'إِخْفَاء',
    darkColor: Color(0xFFB68BFF),
    sepiaColor: Color(0xFF6E35B8),
  ),
  TajwidRuleMeta(
    rule: TajwidRule.idgham,
    labelFr: 'Idgham (Fusion)',
    shortFr: 'Idgham',
    arabic: 'إِدْغَام',
    darkColor: Color(0xFFFFB84D),
    sepiaColor: Color(0xFFB86A00),
  ),
];

/// Fast, rule-based Uthmani Quran Tajwid colorizer producing crisp styled TextSpan runs
/// for both `ReaderScreen` (Lire) and `FullPlayerScreen` (Écouter synced lyrics).
class TajwidHighlighter {
  static const Set<int> _qalqalahLetters = {
    0x0642, // ق
    0x0637, // ط
    0x0628, // ب
    0x062C, // ج
    0x062F, // د
  };

  static const Set<int> _idghamLetters = {
    0x064A, // ي
    0x0631, // ر
    0x0645, // م
    0x0644, // ل
    0x0648, // و
    0x0646, // ن
  };

  static const Set<int> _ikhfaAndIqlabLetters = {
    0x0628, // ب (Iqlab)
    0x062A, // ت
    0x062B, // ث
    0x062C, // ج
    0x062F, // د
    0x0630, // ذ
    0x0632, // ز
    0x0633, // س
    0x0634, // ش
    0x0635, // ص
    0x0636, // ض
    0x0637, // ط
    0x0638, // ظ
    0x0641, // ف
    0x0642, // ق
    0x0643, // ك
  };

  static bool _isCombiningMark(int c) =>
      (c >= 0x064B && c <= 0x065F) ||
      c == 0x0670 ||
      (c >= 0x06D6 && c <= 0x06ED);

  static bool _isSukun(int c) => c == 0x0652 || c == 0x06E1;
  static bool _isTanwin(int c) =>
      c == 0x064B || c == 0x064C || c == 0x064D || c == 0x06F0 || c == 0x08F0 || c == 0x08F1 || c == 0x08F2;
  static bool _isShadda(int c) => c == 0x0651;
  static bool _isMaddMark(int c) => c == 0x0653 || c == 0x0670;

  static Color _colorFor(TajwidRule rule, bool isSepia) {
    for (final m in kTajwidRuleMetas) {
      if (m.rule == rule) return m.color(isSepia: isSepia);
    }
    return Colors.white;
  }

  /// Splits [text] into Uthmani grapheme clusters (base char + its following Arabic diacritics)
  /// and colors clusters matching core Tajwid rules.
  static List<TextSpan> buildSpans(
    String text, {
    required TextStyle baseStyle,
    bool isSepia = false,
  }) {
    if (text.isEmpty) return const [];

    // 1. Group base letters + trailing combining diacritics into clusters
    final clusters = <({String text, int base, bool hasSukun, bool hasShadda, bool hasTanwin, bool hasMadd})>[];
    int i = 0;
    while (i < text.length) {
      final start = i;
      final base = text.codeUnitAt(i);
      i++;
      bool hasSukun = false;
      bool hasShadda = false;
      bool hasTanwin = false;
      bool hasMadd = _isMaddMark(base);
      while (i < text.length && _isCombiningMark(text.codeUnitAt(i))) {
        final m = text.codeUnitAt(i);
        if (_isSukun(m)) hasSukun = true;
        if (_isShadda(m)) hasShadda = true;
        if (_isTanwin(m)) hasTanwin = true;
        if (_isMaddMark(m)) hasMadd = true;
        i++;
      }
      clusters.add((
        text: text.substring(start, i),
        base: base,
        hasSukun: hasSukun,
        hasShadda: hasShadda,
        hasTanwin: hasTanwin,
        hasMadd: hasMadd,
      ));
    }

    int? nextArabicLetterBase(int idx) {
      for (int k = idx + 1; k < clusters.length; k++) {
        final b = clusters[k].base;
        if (b >= 0x0621 && b <= 0x064A) return b;
        // Skip spaces & Alif Wasla (0x0671)
        if (b == 0x0020 || b == 0x0671 || (b >= 0x06D6 && b <= 0x06ED)) continue;
        break;
      }
      return null;
    }

    // 2. Assign rule color per cluster & coalesce adjacent same-color spans for max GPU speed
    final spans = <TextSpan>[];
    final buf = StringBuffer();
    Color? currentColor;

    void flush() {
      if (buf.isEmpty) return;
      spans.add(TextSpan(
        text: buf.toString(),
        style: currentColor == null ? baseStyle : baseStyle.copyWith(color: currentColor),
      ));
      buf.clear();
    }

    for (int idx = 0; idx < clusters.length; idx++) {
      final cl = clusters[idx];
      TajwidRule? rule;

      if (cl.hasMadd) {
        rule = TajwidRule.madd;
      } else if (cl.hasShadda && (cl.base == 0x0646 || cl.base == 0x0645)) {
        // نّ or مّ -> Ghunna Mushaddadah
        rule = TajwidRule.ghunna;
      } else if (_qalqalahLetters.contains(cl.base) && cl.hasSukun) {
        // ق ط ب ج د with Sukun -> Qalqalah
        rule = TajwidRule.qalqalah;
      } else if (cl.hasTanwin || (cl.base == 0x0646 && (cl.hasSukun || cl.text.length == 1))) {
        // Nun Sakinah / bare Uthmani Nun / Tanwin -> check following letter!
        final nextB = nextArabicLetterBase(idx);
        if (nextB != null) {
          if (_idghamLetters.contains(nextB)) {
            rule = TajwidRule.idgham;
          } else if (_ikhfaAndIqlabLetters.contains(nextB)) {
            rule = TajwidRule.ikhfa;
          }
        }
      } else if (cl.base == 0x0645 && cl.hasSukun) {
        // Mim Sakinah before ب (Ikhfa Shafawi) or م (Idgham Shafawi)
        final nextB = nextArabicLetterBase(idx);
        if (nextB == 0x0628) {
          rule = TajwidRule.ikhfa;
        } else if (nextB == 0x0645) {
          rule = TajwidRule.ghunna;
        }
      }

      final nextColor = rule != null ? _colorFor(rule, isSepia) : null;
      if (nextColor != currentColor) {
        flush();
        currentColor = nextColor;
      }
      buf.write(cl.text);
    }
    flush();

    return spans;
  }
}

/// Compact horizontal Tajwid color key strip shown when Mushaf Tajwid mode is enabled.
class TajwidLegendStrip extends StatelessWidget {
  final bool isSepia;
  const TajwidLegendStrip({super.key, this.isSepia = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 30,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: kTajwidRuleMetas.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final m = kTajwidRuleMetas[i];
          final col = m.color(isSepia: isSepia);
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: col.withValues(alpha: isSepia ? 0.14 : 0.16),
              border: Border.all(color: col.withValues(alpha: 0.42), width: 0.8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: col),
                ),
                const SizedBox(width: 6),
                Text(
                  m.shortFr,
                  style: TextStyle(
                    color: isSepia ? col : Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
