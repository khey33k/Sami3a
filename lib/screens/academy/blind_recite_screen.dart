import 'dart:async';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../../models/quran_models.dart';
import '../../services/audio_player_controller.dart';
import '../../services/quran_detection_engine.dart';
import '../../services/quran_repository.dart';
import '../../services/surah_timing_service.dart';
import '../../theme/sami3a_theme.dart';

/// Feature #2: Tarteel-style "Réciter sans regarder" (Hands-free blind vocal Hifz).
///
/// - Every word starts masked behind sleek frosted glass pills.
/// - As the user recites aloud in Arabic, spoken words are matched in real time
///   (exact + phonetic/Levenshtein tolerance) and AUTOMATICALLY REVEALED word by word!
/// - Hesitation / mismatch pulses the next expected word pill in amber/coral with haptic cue.
/// - One-tap "Indice (+1 mot)" or tapping a hidden pill peeks a single word.
class BlindReciteScreen extends StatefulWidget {
  final int initialSurahNumber;
  const BlindReciteScreen({super.key, this.initialSurahNumber = 1});

  @override
  State<BlindReciteScreen> createState() => _BlindReciteScreenState();
}

class _BlindReciteScreenState extends State<BlindReciteScreen> {
  final QuranRepository _repo = QuranRepository.instance;
  final stt.SpeechToText _speech = stt.SpeechToText();
  final AudioPlayer _hintPlayer = AudioPlayer();
  final ScrollController _scrollCtrl = ScrollController();

  List<SurahInfo> _surahs = const [];
  int _selectedSurahNum = 1;
  List<AyahEntry> _ayahs = const [];
  List<List<String>> _spokenWordsPerAyah = const [];
  List<List<String>> _normWordsPerAyah = const [];

  // Sequential word cursor across the Surah: (ayahIdx, wordIdx) = next word to reveal!
  int _cursorAyah = 0;
  int _cursorWord = 0;
  final Set<String> _hintedKeys = {}; // "ayahIdx:wordIdx" peeked via hint
  bool _mistakePulse = false;
  Timer? _mistakePulseTimer;

  bool _isListening = false;
  bool _autoContinueMic = false;
  String _lastHeard = '';
  int _mistakesCount = 0;
  int _revealedTotal = 0;
  int _lastProcessedSpokenCount = 0;

  static const List<int> _quickSurahs = [1, 112, 113, 114, 108, 103, 67, 36, 18];

  SurahInfo? get _surah =>
      _surahs.where((s) => s.number == _selectedSurahNum).firstOrNull;

  @override
  void initState() {
    super.initState();
    _selectedSurahNum = widget.initialSurahNumber;
    _initCorpus();
  }

  Future<void> _initCorpus() async {
    await _repo.ensureFullQuranLoaded();
    final surahs = await _repo.fetchSurahs();
    if (!mounted) return;
    setState(() {
      _surahs = surahs;
    });
    _loadSurah(_selectedSurahNum);
  }

  void _loadSurah(int surahNum) {
    _stopListening();
    _hintPlayer.stop();
    final entries = _repo.engine.ayahsForSurah(surahNum);
    final wordsList = <List<String>>[];
    final normList = <List<String>>[];
    for (final a in entries) {
      final words = QuranSyncTokenizer.tokenizeVerse(
        a.textUthmani,
        surahNumber: surahNum,
        ayahNumber: a.numberInSurah,
      );
      wordsList.add(words);
      normList.add(
        words.map((w) => QuranDetectionEngine.normalizeArabic(w).trim()).toList(),
      );
    }
    setState(() {
      _selectedSurahNum = surahNum;
      _ayahs = entries;
      _spokenWordsPerAyah = wordsList;
      _normWordsPerAyah = normList;
      _cursorAyah = 0;
      _cursorWord = 0;
      _hintedKeys.clear();
      _mistakesCount = 0;
      _revealedTotal = 0;
      _lastHeard = '';
      _lastProcessedSpokenCount = 0;
    });
  }

  bool _isSurahComplete() => _cursorAyah >= _spokenWordsPerAyah.length;

  int get _totalWordsInSurah =>
      _spokenWordsPerAyah.fold<int>(0, (sum, list) => sum + list.length);

  Future<void> _toggleListening() async {
    if (_isListening) {
      _autoContinueMic = false;
      await _stopListening();
      return;
    }
    await _hintPlayer.stop();
    await AudioPlayerController.instance.pause();

    final ok = await _speech.initialize(
      onError: (_) {
        if (!mounted) return;
        if (_autoContinueMic && !_isSurahComplete()) {
          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted && _autoContinueMic) _startSttStream();
          });
        } else {
          setState(() => _isListening = false);
        }
      },
      onStatus: (status) {
        if (!mounted) return;
        if ((status == 'done' || status == 'notListening') &&
            _autoContinueMic &&
            !_isSurahComplete()) {
          Future.delayed(const Duration(milliseconds: 350), () {
            if (mounted && _autoContinueMic) _startSttStream();
          });
        }
      },
    );

    if (!ok) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Micro indisponible ici — vous pouvez tester avec « Indice » ou en touchant les mots masqués.',
            ),
          ),
        );
      }
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() {
      _isListening = true;
      _autoContinueMic = true;
    });
    await _startSttStream();
  }

  Future<void> _startSttStream() async {
    _lastProcessedSpokenCount = 0;
    await _speech.listen(
      localeId: 'ar_SA',
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 5),
      listenOptions: stt.SpeechListenOptions(
        listenMode: stt.ListenMode.dictation,
        partialResults: true,
        cancelOnError: false,
      ),
      onResult: (res) {
        if (!mounted || _isSurahComplete()) return;
        final raw = res.recognizedWords.trim();
        if (raw.isEmpty) return;
        _matchSpokenTranscript(raw);
      },
    );
  }

  Future<void> _stopListening() async {
    _autoContinueMic = false;
    await _speech.stop();
    if (mounted) setState(() => _isListening = false);
  }

  void _matchSpokenTranscript(String transcript) {
    final normTokens = QuranDetectionEngine.normalizeArabic(transcript)
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (normTokens.isEmpty) return;

    // Inspect newly spoken tokens (or tail window if recognizer refined previous partial)
    final startIdx = max(0, _lastProcessedSpokenCount - 1);
    final newTokens = normTokens.sublist(min(startIdx, normTokens.length));

    bool advancedAny = false;
    bool sawMismatch = false;

    for (final spoken in newTokens) {
      if (_isSurahComplete()) break;
      final expectedList = _normWordsPerAyah[_cursorAyah];
      if (_cursorWord >= expectedList.length) {
        _advanceToNextAyah();
        continue;
      }

      // Check current expected word OR 1-word lookahead (handles quick elision/Idgham!)
      if (_wordsMatch(spoken, expectedList[_cursorWord])) {
        _revealCursorAndAdvance();
        advancedAny = true;
      } else if (_cursorWord + 1 < expectedList.length &&
          _wordsMatch(spoken, expectedList[_cursorWord + 1])) {
        _revealCursorAndAdvance();
        _revealCursorAndAdvance();
        advancedAny = true;
      } else if (spoken.length >= 2) {
        sawMismatch = true;
      }
    }

    _lastProcessedSpokenCount = normTokens.length;

    if (!advancedAny && sawMismatch && normTokens.length > _lastProcessedSpokenCount - 1) {
      _triggerMistakeCue();
    }

    setState(() {
      _lastHeard = transcript;
    });
  }

  bool _wordsMatch(String spoken, String expected) {
    if (spoken.isEmpty || expected.isEmpty) return false;
    if (spoken == expected) return true;
    if (spoken.contains(expected) || expected.contains(spoken)) {
      if (min(spoken.length, expected.length) >= 3) return true;
    }
    final dist = _levenshtein(spoken, expected);
    final maxLen = max(spoken.length, expected.length);
    return (1.0 - dist / maxLen) >= 0.62;
  }

  int _levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;
    var prev = List<int>.generate(b.length + 1, (j) => j);
    var curr = List<int>.filled(b.length + 1, 0);
    for (int i = 1; i <= a.length; i++) {
      curr[0] = i;
      for (int j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        curr[j] = min(min(curr[j - 1] + 1, prev[j] + 1), prev[j - 1] + cost);
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[b.length];
  }

  void _revealCursorAndAdvance() {
    if (_isSurahComplete()) return;
    _revealedTotal++;
    _cursorWord++;
    if (_cursorWord >= _spokenWordsPerAyah[_cursorAyah].length) {
      _advanceToNextAyah();
    }
  }

  void _advanceToNextAyah() {
    HapticFeedback.lightImpact();
    _repo.addAcademyXp(25);
    _cursorAyah++;
    _cursorWord = 0;
    if (_isSurahComplete()) {
      HapticFeedback.heavyImpact();
      _stopListening();
    }
  }

  void _triggerMistakeCue() {
    HapticFeedback.vibrate();
    _mistakesCount++;
    _mistakePulseTimer?.cancel();
    setState(() => _mistakePulse = true);
    _mistakePulseTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _mistakePulse = false);
    });
  }

  void _revealHintOneWord() {
    if (_isSurahComplete()) return;
    HapticFeedback.selectionClick();
    _hintedKeys.add('$_cursorAyah:$_cursorWord');
    setState(() {
      _revealCursorAndAdvance();
    });
  }

  Future<void> _playCurrentVerseHintAudio() async {
    if (_isSurahComplete() || _cursorAyah >= _ayahs.length) return;
    final ayah = _ayahs[_cursorAyah];
    await AudioPlayerController.instance.pause();
    final url = QuranAudioUrl.ayahUrl(
      surahNumber: ayah.surahNumber,
      ayahNumber: ayah.numberInSurah,
      edition: 'ar.husary',
    );
    try {
      await _hintPlayer.play(UrlSource(url));
    } catch (_) {}
  }

  void _openSurahPicker() {
    String q = '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Sami3aColors.bgNavy,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final filtered = q.isEmpty
              ? _surahs
              : _surahs
                  .where((s) =>
                      s.englishName.toLowerCase().contains(q) ||
                      s.nameArabic.contains(q) ||
                      '${s.number}' == q)
                  .toList();
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.72,
            builder: (_, scrollCtrl) => Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: TextField(
                    onChanged: (v) => setModalState(() => q = v.trim().toLowerCase()),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Choisir une sourate (1–114)…',
                      hintStyle: const TextStyle(color: Colors.white38),
                      prefixIcon: const Icon(Icons.search_rounded,
                          color: Sami3aColors.shazamBlueBright),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.08),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: scrollCtrl,
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final s = filtered[i];
                      return ListTile(
                        leading: Text('${s.number}',
                            style: const TextStyle(
                                color: Sami3aColors.shazamBlueBright,
                                fontWeight: FontWeight.w800)),
                        title: Text(s.englishName,
                            style: const TextStyle(color: Colors.white)),
                        trailing: Text(
                          s.nameArabic,
                          style: Sami3aTypography.quran(
                            fontSize: 19,
                            color: Sami3aColors.goldSoft,
                            height: 1.3,
                          ),
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          _loadSurah(s.number);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _toArabicIndic(int n) {
    const d = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return '$n'.split('').map((c) => d[int.parse(c)]).join();
  }

  @override
  void dispose() {
    _mistakePulseTimer?.cancel();
    _speech.stop();
    _hintPlayer.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalW = max(1, _totalWordsInSurah);
    final progress = (_revealedTotal / totalW).clamp(0.0, 1.0);
    final done = _isSurahComplete();

    return Scaffold(
      backgroundColor: Sami3aColors.bgDeep,
      appBar: AppBar(
        title: GestureDetector(
          onTap: _openSurahPicker,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _surah?.englishName ?? 'Réciter sans regarder',
                style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.expand_more_rounded, size: 20, color: Sami3aColors.shazamCyan),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Recommencer (masquer tout)',
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: () => _loadSurah(_selectedSurahNum),
          ),
        ],
      ),
      body: Column(
        children: [
          // Progress bar
          LinearProgressIndicator(
            value: progress,
            minHeight: 3,
            backgroundColor: Colors.white12,
            color: done ? Sami3aColors.emerald : Sami3aColors.shazamCyan,
          ),

          // Quick Surah chips
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
              children: [
                for (final sn in _quickSurahs)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        _surahs.where((s) => s.number == sn).firstOrNull?.englishName ??
                            'S.$sn',
                        style: const TextStyle(fontSize: 12),
                      ),
                      selected: _selectedSurahNum == sn,
                      onSelected: (_) => _loadSurah(sn),
                    ),
                  ),
              ],
            ),
          ),

          // Status header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: Sami3aColors.emerald.withValues(alpha: 0.16),
                  ),
                  child: Text(
                    '$_revealedTotal / $totalW mots dévoilés',
                    style: const TextStyle(
                      color: Sami3aColors.emerald,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (_mistakesCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: Sami3aColors.coral.withValues(alpha: 0.16),
                    ),
                    child: Text(
                      '$_mistakesCount hésitation${_mistakesCount > 1 ? 's' : ''}',
                      style: const TextStyle(
                        color: Sami3aColors.coral,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                const Spacer(),
                Text(
                  done ? 'Sourate réussie !' : 'Verset ${_cursorAyah + 1}/${_ayahs.length}',
                  style: const TextStyle(color: Sami3aColors.goldSoft, fontSize: 12),
                ),
              ],
            ),
          ),

          // Blind-Reveal Mushaf Canvas
          Expanded(
            child: _ayahs.isEmpty
                ? const Center(
                    child: CircularProgressIndicator(color: Sami3aColors.shazamBlueBright),
                  )
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                    itemCount: _ayahs.length,
                    itemBuilder: (_, ai) {
                      final ayah = _ayahs[ai];
                      final words = _spokenWordsPerAyah[ai];
                      final isDoneVerse = ai < _cursorAyah;
                      final isActiveVerse = ai == _cursorAyah;

                      return GlassCard(
                        margin: const EdgeInsets.only(bottom: 10),
                        isHighlighted: isActiveVerse || isDoneVerse,
                        highlightColor:
                            isDoneVerse ? Sami3aColors.emerald : Sami3aColors.shazamBlueBright,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Verset ${ayah.numberInSurah}',
                                  style: TextStyle(
                                    color: isDoneVerse
                                        ? Sami3aColors.emerald
                                        : (isActiveVerse
                                            ? Sami3aColors.shazamCyan
                                            : Colors.white38),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const Spacer(),
                                if (isDoneVerse)
                                  const Icon(Icons.check_circle_rounded,
                                      color: Sami3aColors.emerald, size: 18),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Directionality(
                              textDirection: TextDirection.rtl,
                              child: Wrap(
                                alignment: WrapAlignment.start,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 7,
                                runSpacing: 8,
                                children: [
                                  ...List.generate(words.length, (wi) {
                                    final isRevealed =
                                        ai < _cursorAyah || (ai == _cursorAyah && wi < _cursorWord);
                                    final isNextTarget =
                                        ai == _cursorAyah && wi == _cursorWord;
                                    final wasHinted = _hintedKeys.contains('$ai:$wi');

                                    return GestureDetector(
                                      onTap: () {
                                        if (!isRevealed) {
                                          HapticFeedback.selectionClick();
                                          setState(() {
                                            _hintedKeys.add('$ai:$wi');
                                            if (isNextTarget) {
                                              _revealCursorAndAdvance();
                                            }
                                          });
                                        }
                                      },
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 220),
                                        curve: Curves.easeOutCubic,
                                        padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(12),
                                          color: isRevealed
                                              ? (wasHinted
                                                  ? Sami3aColors.gold.withValues(alpha: 0.14)
                                                  : Sami3aColors.emerald.withValues(alpha: 0.14))
                                              : (isNextTarget && _mistakePulse
                                                  ? Sami3aColors.coral.withValues(alpha: 0.34)
                                                  : (isNextTarget
                                                      ? Sami3aColors.shazamBlue
                                                          .withValues(alpha: 0.25)
                                                      : Colors.white.withValues(alpha: 0.08))),
                                          border: Border.all(
                                            color: isNextTarget
                                                ? (_mistakePulse
                                                    ? Sami3aColors.coral
                                                    : Sami3aColors.shazamCyan
                                                        .withValues(alpha: 0.65))
                                                : (isRevealed
                                                    ? (wasHinted
                                                        ? Sami3aColors.gold.withValues(alpha: 0.28)
                                                        : Sami3aColors.emerald
                                                            .withValues(alpha: 0.28))
                                                    : Colors.white.withValues(alpha: 0.08)),
                                          ),
                                        ),
                                        child: Text(
                                          isRevealed || wasHinted
                                              ? words[wi]
                                              : (isNextTarget ? '•••' : '••••'),
                                          style: Sami3aTypography.quran(
                                            fontSize: 25,
                                            height: 1.75,
                                            color: isRevealed
                                                ? (wasHinted
                                                    ? Sami3aColors.goldSoft
                                                    : Colors.white)
                                                : (isNextTarget
                                                    ? Sami3aColors.shazamCyan
                                                    : Colors.white24),
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
                                  Text(
                                    '﴿${_toArabicIndic(ayah.numberInSurah)}﴾',
                                    style: const TextStyle(
                                      fontFamily: Sami3aTypography.arabicUiFontFamily,
                                      color: Sami3aColors.gold,
                                      fontSize: 19,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),

          // Live recognized caption & Hands-free Control Bar
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              decoration: BoxDecoration(
                color: Sami3aColors.bgNavy,
                border: Border(
                  top: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_lastHeard.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '« $_lastHeard »',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(color: Sami3aColors.shazamCyan, fontSize: 13),
                      ),
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      OutlinedButton.icon(
                        onPressed: done ? null : _playCurrentVerseHintAudio,
                        icon: const Icon(Icons.volume_up_rounded, size: 18),
                        label: const Text('Écouter'),
                      ),
                      AppleTapScale(
                        pressedScale: 0.92,
                        onTap: done ? () => _loadSurah(_selectedSurahNum) : _toggleListening,
                        child: Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: _isListening
                                  ? const [Sami3aColors.coral, Color(0xFFB71C3B)]
                                  : const [
                                      Sami3aColors.emerald,
                                      Color(0xFF007A55),
                                    ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: (_isListening
                                        ? Sami3aColors.coral
                                        : Sami3aColors.emerald)
                                    .withValues(alpha: 0.45),
                                blurRadius: 20,
                              ),
                            ],
                          ),
                          child: Icon(
                            done
                                ? Icons.replay_rounded
                                : (_isListening ? Icons.stop_rounded : Icons.mic_rounded),
                            color: Colors.white,
                            size: 32,
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: done ? null : _revealHintOneWord,
                        icon: const Icon(Icons.lightbulb_outline_rounded,
                            size: 18, color: Sami3aColors.gold),
                        label: const Text('Indice',
                            style: TextStyle(color: Sami3aColors.goldSoft)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
