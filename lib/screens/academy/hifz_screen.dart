import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../../models/quran_models.dart';
import '../../services/audio_player_controller.dart';
import '../../services/quran_detection_engine.dart';
import '../../services/quran_repository.dart';
import '../../theme/sami3a_theme.dart';

/// Atelier Hifz — Guided 3-step Quran Memorization Studio:
/// 1. Listen & Repeat with Qari studio audio (1x / 3x / 5x / 7x loop)
/// 2. Progressive Word Masking (Visible / 50% hidden / 100% hidden) with tap-to-peek
/// 3. Live Voice Check (word-by-word evaluation) & persistent Memorized tracking (+30 XP)
class HifzStudioScreen extends StatefulWidget {
  final int initialSurahNumber;
  const HifzStudioScreen({super.key, this.initialSurahNumber = 112});

  @override
  State<HifzStudioScreen> createState() => _HifzStudioScreenState();
}

class _HifzStudioScreenState extends State<HifzStudioScreen> {
  final QuranRepository _repo = QuranRepository.instance;
  final AudioPlayer _audioPlayer = AudioPlayer();
  final stt.SpeechToText _speech = stt.SpeechToText();

  List<SurahInfo> _surahs = const [];
  int _selectedSurahNum = 112;
  List<AyahEntry> _ayahs = const [];
  int _ayahIndex = 0;

  // Step 1: Loop audio state
  int _repeatTarget = 3;
  int _currentRepeat = 0;
  bool _isPlayingLoop = false;
  String _reciterEdition = 'ar.husary'; // Al-Husary is ideal for Hifz

  // Step 2: Masking level (0 = visible, 1 = 50% masked, 2 = 100% masked)
  int _maskLevel = 0;
  final Set<int> _peekedWordIndices = {};

  // Step 3: Voice check
  bool _isListening = false;
  String _recognized = '';
  RecitationEvaluation? _evaluation;

  static const List<int> _juzAmmaQuick = [1, 112, 113, 114, 108, 103, 105, 106, 67];

  AyahEntry? get _currentAyah =>
      _ayahs.isNotEmpty && _ayahIndex < _ayahs.length ? _ayahs[_ayahIndex] : null;

  @override
  void initState() {
    super.initState();
    _selectedSurahNum = widget.initialSurahNumber;
    _repo.addListener(_onRepoUpdate);
    _audioPlayer.onPlayerComplete.listen((_) {
      if (!mounted || !_isPlayingLoop) return;
      if (_currentRepeat < _repeatTarget) {
        _playOneIteration();
      } else {
        setState(() {
          _isPlayingLoop = false;
          _currentRepeat = 0;
        });
      }
    });
    _initData();
  }

  void _onRepoUpdate() {
    if (mounted) setState(() {});
  }

  Future<void> _initData() async {
    await _repo.ensureFullQuranLoaded();
    final surahs = await _repo.fetchSurahs();
    if (!mounted) return;
    setState(() {
      _surahs = surahs;
      _ayahs = _repo.engine.ayahsForSurah(_selectedSurahNum);
      _ayahIndex = 0;
    });
  }

  void _selectSurah(int surahNum) {
    _stopLoop();
    _speech.stop();
    setState(() {
      _selectedSurahNum = surahNum;
      _ayahs = _repo.engine.ayahsForSurah(surahNum);
      _ayahIndex = 0;
      _peekedWordIndices.clear();
      _recognized = '';
      _evaluation = null;
      _isListening = false;
    });
  }

  void _goToAyah(int newIdx) {
    if (newIdx < 0 || newIdx >= _ayahs.length) return;
    _stopLoop();
    _speech.stop();
    setState(() {
      _ayahIndex = newIdx;
      _peekedWordIndices.clear();
      _recognized = '';
      _evaluation = null;
      _isListening = false;
    });
  }

  Future<void> _toggleLoopPlay() async {
    if (_isPlayingLoop) {
      await _stopLoop();
    await AudioPlayerController.instance.pause();
      return;
    }
    if (_currentAyah == null) return;
    setState(() {
      _isPlayingLoop = true;
      _currentRepeat = 0;
    });
    await _playOneIteration();
  }

  Future<void> _playOneIteration() async {
    final ayah = _currentAyah;
    if (ayah == null || !_isPlayingLoop) return;
    setState(() => _currentRepeat++);
    final url = QuranAudioUrl.ayahUrl(
      surahNumber: ayah.surahNumber,
      ayahNumber: ayah.numberInSurah,
      edition: _reciterEdition,
    );
    AudioPlayerController.instance.pause();
    try {
      await _audioPlayer.play(UrlSource(url));
    } catch (_) {
      if (mounted) {
        setState(() => _isPlayingLoop = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible de lire l\'audio du récitateur.')),
        );
      }
    }
  }

  Future<void> _stopLoop() async {
    await _audioPlayer.stop();
    if (mounted) {
      setState(() {
        _isPlayingLoop = false;
        _currentRepeat = 0;
      });
    }
  }

  Future<void> _toggleVoiceTest() async {
    final ayah = _currentAyah;
    if (ayah == null) return;

    if (_isListening) {
      setState(() => _isListening = false);
      await _speech.stop();
      return;
    }
    await _stopLoop();
    await AudioPlayerController.instance.pause();

    final ok = await _speech.initialize(
      onError: (_) {
        if (mounted) setState(() => _isListening = false);
      },
    );
    if (!ok) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Micro indisponible sur cet appareil.')),
        );
      }
      return;
    }

    setState(() {
      _isListening = true;
      _recognized = '';
      _evaluation = null;
    });

    await _speech.listen(
      localeId: 'ar_SA',
      listenOptions: stt.SpeechListenOptions(
        listenMode: stt.ListenMode.dictation,
        partialResults: true,
      ),
      onResult: (r) {
        if (!mounted) return;
        final eval = QuranDetectionEngine.evaluateRecitation(
          expectedArabic: ayah.textUthmani,
          spokenArabic: r.recognizedWords,
        );
        setState(() {
          _recognized = r.recognizedWords;
          _evaluation = eval;
          if (r.finalResult) {
            _isListening = false;
            if (eval.isPerfect) {
              HapticFeedback.heavyImpact();
              _repo.addAcademyXp(15);
            }
          }
        });
      },
    );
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
      builder: (ctx) {
        return StatefulBuilder(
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
              maxChildSize: 0.92,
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
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    child: TextField(
                      onChanged: (v) => setModalState(() => q = v.trim().toLowerCase()),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Choisir parmi les 114 sourates…',
                        hintStyle: const TextStyle(color: Colors.white38),
                        prefixIcon: const Icon(Icons.search_rounded,
                            color: Sami3aColors.shazamBlueBright),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.07),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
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
                          leading: CircleAvatar(
                            backgroundColor: Sami3aColors.shazamBlue.withValues(alpha: 0.2),
                            child: Text('${s.number}',
                                style: const TextStyle(color: Colors.white, fontSize: 12)),
                          ),
                          title: Text(s.englishName,
                              style: const TextStyle(color: Colors.white)),
                          subtitle: Text('${s.numberOfAyahs} versets',
                              style: const TextStyle(color: Colors.white54, fontSize: 12)),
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
                            _selectSurah(s.number);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _repo.removeListener(_onRepoUpdate);
    _audioPlayer.dispose();
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ayah = _currentAyah;
    final memorizedSet = _repo.academyStats.memorizedAyahs;
    final isMemorized = ayah != null && memorizedSet.contains(ayah.globalNumber);
    final memorizedInSurah =
        _ayahs.where((a) => memorizedSet.contains(a.globalNumber)).length;
    final words = ayah?.textUthmani.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList() ??
        const <String>[];

    return Scaffold(
      backgroundColor: Sami3aColors.bgDeep,
      appBar: AppBar(
        title: const Text('Atelier Hifz · Mémorisation'),
        actions: [
          TextButton.icon(
            onPressed: _openSurahPicker,
            icon: const Icon(Icons.menu_book_rounded, color: Sami3aColors.gold, size: 18),
            label: const Text('Sourate', style: TextStyle(color: Sami3aColors.gold)),
          ),
        ],
      ),
      body: SafeArea(
        child: ayah == null
            ? const Center(
                child: CircularProgressIndicator(color: Sami3aColors.shazamBlueBright),
              )
            : Column(
                children: [
                  // Quick Juz Amma selector chips
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      children: _juzAmmaQuick.map((surahNum) {
                        final s = _surahs.where((x) => x.number == surahNum).firstOrNull;
                        final sel = _selectedSurahNum == surahNum;
                        return Padding(
                          padding: const EdgeInsets.only(right: 7),
                          child: ChoiceChip(
                            label: Text(s?.englishName ?? 'S.$surahNum'),
                            selected: sel,
                            onSelected: (_) => _selectSurah(surahNum),
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  // Surah Memorization Progress Bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                    child: Row(
                      children: [
                        Text(
                          '${ayah.surahEnglishName} (${ayah.surahNameArabic})',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '$memorizedInSurah / ${_ayahs.length} mémorisés',
                          style: const TextStyle(
                            color: Sami3aColors.emerald,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: LinearProgressIndicator(
                      value: _ayahs.isEmpty ? 0 : memorizedInSurah / _ayahs.length,
                      color: Sami3aColors.emerald,
                      backgroundColor: Colors.white12,
                      minHeight: 5,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),

                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Verse Navigation & Mask Level
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                onPressed:
                                    _ayahIndex > 0 ? () => _goToAyah(_ayahIndex - 1) : null,
                                icon: const Icon(Icons.chevron_left_rounded, size: 30),
                              ),
                              Column(
                                children: [
                                  Text(
                                    'Verset ${ayah.numberInSurah} sur ${_ayahs.length}',
                                    style: const TextStyle(
                                      color: Sami3aColors.gold,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                  if (isMemorized)
                                    const Text(
                                      '✓ Mémorisé',
                                      style: TextStyle(
                                        color: Sami3aColors.emerald,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                ],
                              ),
                              IconButton(
                                onPressed: _ayahIndex + 1 < _ayahs.length
                                    ? () => _goToAyah(_ayahIndex + 1)
                                    : null,
                                icon: const Icon(Icons.chevron_right_rounded, size: 30),
                              ),
                            ],
                          ),

                          const SizedBox(height: 6),

                          // Step 2: Masking Level Pills
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              for (final entry in const [
                                (0, 'Visible'),
                                (1, '50 % caché'),
                                (2, '100 % caché'),
                              ])
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  child: ChoiceChip(
                                    label: Text(entry.$2),
                                    selected: _maskLevel == entry.$1,
                                    onSelected: (_) => setState(() {
                                      _maskLevel = entry.$1;
                                      _peekedWordIndices.clear();
                                    }),
                                  ),
                                ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          // Interactive Verse Card (supports progressive word hiding + tap-to-peek)
                          GlassCard(
                            margin: EdgeInsets.zero,
                            isHighlighted: isMemorized || (_evaluation?.isPerfect ?? false),
                            highlightColor: isMemorized
                                ? Sami3aColors.emerald
                                : Sami3aColors.shazamBlueBright,
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              children: [
                                if (_evaluation != null)
                                  Directionality(
                                    textDirection: TextDirection.rtl,
                                    child: Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: _evaluation!.wordDiffs.map((w) {
                                        final c = switch (w.status) {
                                          WordDiffStatus.correct => Sami3aColors.emerald,
                                          WordDiffStatus.close => Sami3aColors.gold,
                                          WordDiffStatus.missing => Sami3aColors.coral,
                                        };
                                        return Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(10),
                                            color: c.withValues(alpha: 0.16),
                                          ),
                                          child: Text(
                                            w.expectedWord,
                                            style: Sami3aTypography.quran(
                                              fontSize: 30,
                                              color: c,
                                              height: 1.6,
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  )
                                else
                                  Directionality(
                                    textDirection: TextDirection.rtl,
                                    child: Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: List.generate(words.length, (i) {
                                        final shouldHide = (_maskLevel == 2 ||
                                                (_maskLevel == 1 && i.isOdd)) &&
                                            !_peekedWordIndices.contains(i);
                                        return GestureDetector(
                                          onTap: shouldHide
                                              ? () {
                                                  HapticFeedback.selectionClick();
                                                  setState(() => _peekedWordIndices.add(i));
                                                }
                                              : null,
                                          child: AnimatedContainer(
                                            duration: const Duration(milliseconds: 200),
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(10),
                                              color: shouldHide
                                                  ? Sami3aColors.shazamBlue
                                                      .withValues(alpha: 0.28)
                                                  : Colors.transparent,
                                              border: shouldHide
                                                  ? Border.all(
                                                      color: Sami3aColors.shazamBlueBright
                                                          .withValues(alpha: 0.45),
                                                    )
                                                  : null,
                                            ),
                                            child: Text(
                                              shouldHide ? '••••' : words[i],
                                              style: Sami3aTypography.quran(
                                                fontSize: 30,
                                                color: shouldHide
                                                    ? Sami3aColors.shazamCyan
                                                    : Colors.white,
                                                height: 1.7,
                                              ),
                                            ),
                                          ),
                                        );
                                      }),
                                    ),
                                  ),
                                if (_maskLevel > 0 && _evaluation == null) ...[
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Touchez un mot masqué pour obtenir un indice',
                                    style: TextStyle(color: Colors.white54, fontSize: 11.5),
                                  ),
                                ],
                                if ((ayah.frenchTranslation ?? '').isNotEmpty) ...[
                                  const Divider(color: Colors.white12, height: 22),
                                  Text(
                                    ayah.frenchTranslation!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Sami3aColors.textSecondary,
                                      fontSize: 13.5,
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),

                          const SizedBox(height: 14),

                          // Step 1: Qari Loop Controls Card
                          GlassCard(
                            margin: EdgeInsets.zero,
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.repeat_rounded,
                                        color: Sami3aColors.shazamCyan, size: 18),
                                    const SizedBox(width: 8),
                                    const Text(
                                      'ÉTAPE 1 · ÉCOUTER EN BOUCLE',
                                      style: TextStyle(
                                        color: Sami3aColors.shazamCyan,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.2,
                                      ),
                                    ),
                                    const Spacer(),
                                    DropdownButton<String>(
                                      value: _reciterEdition,
                                      dropdownColor: Sami3aColors.bgCard,
                                      underline: const SizedBox.shrink(),
                                      style: const TextStyle(
                                          color: Sami3aColors.goldSoft, fontSize: 12),
                                      items: const [
                                        DropdownMenuItem(
                                            value: 'ar.husary', child: Text('Al-Husary')),
                                        DropdownMenuItem(
                                            value: 'ar.alafasy', child: Text('Alafasy')),
                                        DropdownMenuItem(
                                            value: 'ar.minshawi', child: Text('Al-Minshawi')),
                                      ],
                                      onChanged: (v) {
                                        if (v != null) setState(() => _reciterEdition = v);
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    for (final rep in const [1, 3, 5, 7])
                                      Padding(
                                        padding: const EdgeInsets.only(right: 6),
                                        child: ChoiceChip(
                                          label: Text('$rep×'),
                                          selected: _repeatTarget == rep,
                                          onSelected: (_) =>
                                              setState(() => _repeatTarget = rep),
                                        ),
                                      ),
                                    const Spacer(),
                                    ElevatedButton.icon(
                                      onPressed: _toggleLoopPlay,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: _isPlayingLoop
                                            ? Sami3aColors.coral
                                            : Sami3aColors.shazamBlue,
                                        foregroundColor: Colors.white,
                                      ),
                                      icon: Icon(
                                        _isPlayingLoop
                                            ? Icons.stop_rounded
                                            : Icons.play_arrow_rounded,
                                        size: 18,
                                      ),
                                      label: Text(_isPlayingLoop
                                          ? '$_currentRepeat / $_repeatTarget'
                                          : 'Écouter'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 12),

                          // Step 3: Voice Check + Memorized Toggle
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: _toggleVoiceTest,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _isListening
                                        ? Sami3aColors.coral
                                        : Sami3aColors.shazamBlue,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(18)),
                                  ),
                                  icon: Icon(_isListening ? Icons.stop_rounded : Icons.mic_rounded),
                                  label: Text(_isListening
                                      ? 'Arrêter l\'écoute'
                                      : 'Tester de mémoire'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    HapticFeedback.mediumImpact();
                                    _repo.toggleMemorizedAyah(ayah.globalNumber);
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isMemorized
                                        ? Sami3aColors.emerald
                                        : Colors.white.withValues(alpha: 0.1),
                                    foregroundColor:
                                        isMemorized ? Colors.black : Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(18)),
                                  ),
                                  icon: Icon(isMemorized
                                      ? Icons.check_circle_rounded
                                      : Icons.bookmark_add_outlined),
                                  label: Text(isMemorized ? 'Mémorisé ✓' : 'Valider (+30 XP)'),
                                ),
                              ),
                            ],
                          ),

                          if (_evaluation != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              'Précision vocale : ${_evaluation!.accuracyPercent}% · Transcription : $_recognized',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _evaluation!.isPerfect
                                    ? Sami3aColors.emerald
                                    : Sami3aColors.gold,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
