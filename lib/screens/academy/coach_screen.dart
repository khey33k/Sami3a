import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../../models/quran_models.dart';
import '../../services/audio_player_controller.dart';
import '../../services/quran_detection_engine.dart';
import '../../services/quran_repository.dart';
import '../../theme/sami3a_theme.dart';

/// Upgraded AI Recitation Coach — supports practicing ANY of the 6,236 Quran verses
/// with real Qari studio audio (Al-Husary / Alafasy), Hide-to-Test mode, word-by-word
/// colored diff, and XP rewards.
class CorrectionScreen extends StatefulWidget {
  const CorrectionScreen({super.key});

  @override
  State<CorrectionScreen> createState() => _CorrectionScreenState();
}

class _CorrectionScreenState extends State<CorrectionScreen> {
  final QuranRepository _repo = QuranRepository.instance;
  final stt.SpeechToText _speech = stt.SpeechToText();
  final AudioPlayer _audioPlayer = AudioPlayer();

  List<SurahInfo> _surahs = const [];
  int _selectedSurahNum = 1;
  List<AyahEntry> _surahAyahs = const [];
  int _ayahIdx = 0;

  bool _isListening = false;
  bool _hideVerseMode = false;
  bool _isPlayingAudio = false;
  String _reciterEdition = 'ar.husary';
  String _recognized = '';
  RecitationEvaluation? _evaluation;
  bool _xpAwardedForCurrent = false;

  AyahEntry? get _target =>
      _surahAyahs.isNotEmpty && _ayahIdx < _surahAyahs.length ? _surahAyahs[_ayahIdx] : null;

  @override
  void initState() {
    super.initState();
    _audioPlayer.onPlayerStateChanged.listen((s) {
      if (mounted) setState(() => _isPlayingAudio = s == PlayerState.playing);
    });
    _loadCorpus();
  }

  Future<void> _loadCorpus() async {
    await _repo.ensureFullQuranLoaded();
    final surahs = await _repo.fetchSurahs();
    if (!mounted) return;
    setState(() {
      _surahs = surahs;
      _surahAyahs = _repo.engine.ayahsForSurah(_selectedSurahNum);
      _ayahIdx = 0;
    });
  }

  @override
  void dispose() {
    _speech.stop();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _selectSurah(int surahNum) {
    _audioPlayer.stop();
    _speech.stop();
    setState(() {
      _selectedSurahNum = surahNum;
      _surahAyahs = _repo.engine.ayahsForSurah(surahNum);
      _ayahIdx = 0;
      _recognized = '';
      _evaluation = null;
      _isListening = false;
      _xpAwardedForCurrent = false;
    });
  }

  void _stepVerse(int delta) {
    final next = _ayahIdx + delta;
    if (next < 0 || next >= _surahAyahs.length) return;
    _audioPlayer.stop();
    _speech.stop();
    setState(() {
      _ayahIdx = next;
      _recognized = '';
      _evaluation = null;
      _isListening = false;
      _xpAwardedForCurrent = false;
    });
  }

  Future<void> _playQariModel() async {
    final target = _target;
    if (target == null) return;
    if (_isPlayingAudio) {
      await _audioPlayer.stop();
    await AudioPlayerController.instance.pause();
      return;
    }
    final url = QuranAudioUrl.ayahUrl(
      surahNumber: target.surahNumber,
      ayahNumber: target.numberInSurah,
      edition: _reciterEdition,
    );
    AudioPlayerController.instance.pause();
    try {
      await _audioPlayer.play(UrlSource(url));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible de charger l\'audio du récitateur')),
        );
      }
    }
  }

  Future<void> _toggleListen() async {
    final target = _target;
    if (target == null) return;

    if (_isListening) {
      setState(() => _isListening = false);
      await _speech.stop();
      return;
    }
    await _audioPlayer.stop();
    await AudioPlayerController.instance.pause();

    final ok = await _speech.initialize(
      onError: (_) {
        if (mounted) setState(() => _isListening = false);
      },
    );
    if (!ok) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reconnaissance vocale indisponible.')),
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
          expectedArabic: target.textUthmani,
          spokenArabic: r.recognizedWords,
        );
        setState(() {
          _recognized = r.recognizedWords;
          _evaluation = eval;
          if (r.finalResult) {
            _isListening = false;
            if (eval.isPerfect) {
              HapticFeedback.heavyImpact();
              if (!_xpAwardedForCurrent) {
                _xpAwardedForCurrent = true;
                _repo.addAcademyXp(20);
              }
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
            builder: (_, ctrl) => Column(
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
                      hintText: 'Choisir une sourate (1 à 114)…',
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
                    controller: ctrl,
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final s = filtered[i];
                      return ListTile(
                        leading: Text('${s.number}',
                            style: const TextStyle(
                                color: Sami3aColors.shazamBlueBright,
                                fontWeight: FontWeight.w800)),
                        title:
                            Text(s.englishName, style: const TextStyle(color: Colors.white)),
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final target = _target;
    final eval = _evaluation;

    return Scaffold(
      backgroundColor: Sami3aColors.bgDeep,
      appBar: AppBar(
        title: const Text('Coach Récitation IA'),
        actions: [
          IconButton(
            tooltip: _hideVerseMode ? 'Afficher le verset' : 'Masquer (Mode Hifz)',
            icon: Icon(
              _hideVerseMode ? Icons.visibility_off_rounded : Icons.visibility_rounded,
              color: _hideVerseMode ? Sami3aColors.gold : Colors.white70,
            ),
            onPressed: () => setState(() => _hideVerseMode = !_hideVerseMode),
          ),
          TextButton(
            onPressed: _openSurahPicker,
            child: const Text('Sourate', style: TextStyle(color: Sami3aColors.gold)),
          ),
        ],
      ),
      body: SafeArea(
        child: target == null
            ? const Center(
                child: CircularProgressIndicator(color: Sami3aColors.shazamBlueBright),
              )
            : Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      child: Column(
                        children: [
                          // Verse selector row
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                onPressed: _ayahIdx > 0 ? () => _stepVerse(-1) : null,
                                icon: const Icon(Icons.chevron_left_rounded, size: 30),
                              ),
                              Column(
                                children: [
                                  Text(
                                    '${target.surahEnglishName} · Verset ${target.numberInSurah}/${_surahAyahs.length}',
                                    style: const TextStyle(
                                      color: Sami3aColors.shazamCyan,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    target.surahNameArabic,
                                    style: Sami3aTypography.quran(
                                      fontSize: 18,
                                      color: Sami3aColors.goldSoft,
                                      height: 1.3,
                                    ),
                                  ),
                                ],
                              ),
                              IconButton(
                                onPressed: _ayahIdx + 1 < _surahAyahs.length
                                    ? () => _stepVerse(1)
                                    : null,
                                icon: const Icon(Icons.chevron_right_rounded, size: 30),
                              ),
                            ],
                          ),

                          const SizedBox(height: 10),

                          GlassCard(
                            margin: EdgeInsets.zero,
                            isHighlighted: true,
                            highlightColor: Sami3aColors.shazamBlueBright,
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              children: [
                                if (eval != null)
                                  Directionality(
                                    textDirection: TextDirection.rtl,
                                    child: Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: 10,
                                      runSpacing: 8,
                                      children: eval.wordDiffs.map((w) {
                                        final color = switch (w.status) {
                                          WordDiffStatus.correct => Sami3aColors.emerald,
                                          WordDiffStatus.close => Sami3aColors.gold,
                                          WordDiffStatus.missing => Sami3aColors.coral,
                                        };
                                        return Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(10),
                                            color: color.withValues(alpha: 0.14),
                                          ),
                                          child: Text(
                                            w.expectedWord,
                                            style: Sami3aTypography.quran(
                                              fontSize: 32,
                                              color: color,
                                              fontWeight: FontWeight.bold,
                                              height: 1.6,
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  )
                                else if (_hideVerseMode)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 22),
                                    child: Column(
                                      children: [
                                        Icon(Icons.visibility_off_rounded,
                                            color: Sami3aColors.gold, size: 34),
                                        SizedBox(height: 8),
                                        Text(
                                          'Mode Hifz actif — récitez de mémoire !',
                                          style: TextStyle(
                                              color: Colors.white70,
                                              fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                  )
                                else
                                  Text(
                                    target.textUthmani,
                                    textDirection: TextDirection.rtl,
                                    textAlign: TextAlign.center,
                                    style: Sami3aTypography.quran(
                                      fontSize: 32,
                                      color: Sami3aColors.goldSoft,
                                      fontWeight: FontWeight.bold,
                                      height: 1.9,
                                    ),
                                  ),
                                if ((target.frenchTranslation ?? '').isNotEmpty &&
                                    !_hideVerseMode) ...[
                                  const Divider(color: Colors.white12, height: 22),
                                  Text(
                                    target.frenchTranslation!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13.5,
                                      fontStyle: FontStyle.italic,
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 14),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: _playQariModel,
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Sami3aColors.shazamCyan,
                                        side: BorderSide(
                                          color: Sami3aColors.shazamCyan.withValues(alpha: 0.45),
                                        ),
                                      ),
                                      icon: Icon(
                                        _isPlayingAudio
                                            ? Icons.stop_rounded
                                            : Icons.volume_up_rounded,
                                        size: 19,
                                      ),
                                      label: Text(_isPlayingAudio
                                          ? 'Arrêter'
                                          : 'Modèle Qari (${_reciterEdition == 'ar.husary' ? 'Al-Husary' : 'Alafasy'})'),
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton(
                                      tooltip: 'Changer de Qari (Husary / Alafasy)',
                                      onPressed: () => setState(() {
                                        _reciterEdition = _reciterEdition == 'ar.husary'
                                            ? 'ar.alafasy'
                                            : 'ar.husary';
                                      }),
                                      icon: const Icon(Icons.swap_horiz_rounded,
                                          color: Sami3aColors.gold),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),

                          if (eval != null)
                            GlassCard(
                              margin: EdgeInsets.zero,
                              isHighlighted: eval.isPerfect,
                              highlightColor:
                                  eval.isPerfect ? Sami3aColors.emerald : Sami3aColors.gold,
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        eval.isPerfect
                                            ? Icons.verified_rounded
                                            : Icons.tune_rounded,
                                        color: eval.isPerfect
                                            ? Sami3aColors.emerald
                                            : Sami3aColors.gold,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        eval.isPerfect
                                            ? 'Maîtrisé ! · ${eval.accuracyPercent}% (+20 XP)'
                                            : 'Précision : ${eval.accuracyPercent}% — continuez !',
                                        style: TextStyle(
                                          color: eval.isPerfect
                                              ? Sami3aColors.emerald
                                              : Sami3aColors.gold,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Vert = juste · Jaune = proche · Rouge = mot manqué',
                                    style: TextStyle(color: Colors.white54, fontSize: 11.5),
                                  ),
                                ],
                              ),
                            )
                          else
                            Text(
                              _isListening
                                  ? 'Sami3a écoute votre récitation…'
                                  : 'Appuyez sur le micro ci-dessous et récitez le verset',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white60, fontSize: 14),
                            ),

                          if (_recognized.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            const Text('Transcription détectée :',
                                style: TextStyle(color: Colors.white38, fontSize: 11.5)),
                            const SizedBox(height: 4),
                            Text(
                              _recognized,
                              textAlign: TextAlign.center,
                              textDirection: TextDirection.rtl,
                              style: Sami3aTypography.quran(fontSize: 22, height: 1.5),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  // Fixed Bottom Mic Button
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: GestureDetector(
                      onTap: _toggleListen,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: 82,
                        height: 82,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _isListening ? Sami3aColors.coral : Sami3aColors.shazamBlue,
                          boxShadow: [
                            BoxShadow(
                              color: (_isListening ? Sami3aColors.coral : Sami3aColors.shazamBlue)
                                  .withValues(alpha: 0.45),
                              blurRadius: 24,
                            ),
                          ],
                        ),
                        child: Icon(
                          _isListening ? Icons.stop_rounded : Icons.mic_rounded,
                          size: 38,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
