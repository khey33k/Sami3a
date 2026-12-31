import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/academy_data.dart';
import '../../services/quran_repository.dart';
import '../../services/tts_helper.dart';
import '../../theme/sami3a_theme.dart';

// ============================================================
// 1. RÈGLES DE TAJWID ESSENTIELLES (CODE COULEUR MUSHAF + AUDIO)
// ============================================================
class TajwidLessonScreen extends StatefulWidget {
  const TajwidLessonScreen({super.key});

  @override
  State<TajwidLessonScreen> createState() => _TajwidLessonScreenState();
}

class _TajwidLessonScreenState extends State<TajwidLessonScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  int _selected = 0;

  @override
  void initState() {
    super.initState();
    QuranRepository.instance.markLessonCompleted('tajwid');
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rule = kTajwidRules[_selected];

    return Scaffold(
      backgroundColor: Sami3aColors.bgDeep,
      appBar: AppBar(title: const Text('Règles de Tajwid')),
      body: SafeArea(
        child: Column(
          children: [
            // Horizontal color-coded rule pills
            SizedBox(
              height: 46,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                itemCount: kTajwidRules.length,
                itemBuilder: (_, i) {
                  final r = kTajwidRules[i];
                  final sel = i == _selected;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selected = i);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          color: sel ? r.color.withValues(alpha: 0.28) : Colors.white.withValues(alpha: 0.06),
                          border: Border.all(
                            color: sel ? r.color : Colors.white.withValues(alpha: 0.12),
                            width: sel ? 1.6 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(shape: BoxShape.circle, color: r.color),
                            ),
                            const SizedBox(width: 7),
                            Text(
                              r.arabicTitle,
                              style: Sami3aTypography.quran(
                                fontSize: 15,
                                color: sel ? Colors.white : Colors.white70,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GlassCard(
                      margin: EdgeInsets.zero,
                      isHighlighted: true,
                      highlightColor: rule.color,
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        children: [
                          Text(
                            rule.arabicTitle,
                            style: Sami3aTypography.quran(
                              fontSize: 38,
                              color: rule.color,
                              fontWeight: FontWeight.bold,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            rule.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            alignment: WrapAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  color: rule.color.withValues(alpha: 0.18),
                                ),
                                child: Text(
                                  '⏱ ${rule.timing}',
                                  style: TextStyle(
                                    color: rule.color,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            rule.lettersSummary,
                            textAlign: TextAlign.center,
                            style: Sami3aTypography.quran(
                              fontSize: 22,
                              color: Sami3aColors.goldSoft,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    GlassCard(
                      margin: EdgeInsets.zero,
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'LA RÈGLE',
                            style: TextStyle(
                              color: Sami3aColors.shazamCyan,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.3,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            rule.rule,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              height: 1.65,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Color-coded Quranic example card
                    GlassCard(
                      margin: EdgeInsets.zero,
                      isHighlighted: true,
                      highlightColor: rule.color,
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'EXEMPLE · ${rule.surahRef.toUpperCase()}',
                                style: TextStyle(
                                  color: rule.color,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () =>
                                    playTextToSpeech(rule.fullExample, _audioPlayer),
                                icon: Icon(Icons.volume_up_rounded, color: rule.color),
                                tooltip: 'Écouter l\'exemple',
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Directionality(
                            textDirection: TextDirection.rtl,
                            child: RichText(
                              textAlign: TextAlign.center,
                              text: TextSpan(
                                style: Sami3aTypography.quran(
                                  fontSize: 36,
                                  color: Colors.white,
                                  height: 1.8,
                                ),
                                children: [
                                  TextSpan(text: rule.exampleBefore),
                                  TextSpan(
                                    text: rule.exampleHighlight,
                                    style: Sami3aTypography.quran(
                                      fontSize: 38,
                                      color: rule.color,
                                      fontWeight: FontWeight.bold,
                                      height: 1.8,
                                    ),
                                  ),
                                  TextSpan(text: rule.exampleAfter),
                                ],
                              ),
                            ),
                          ),
                          const Divider(color: Colors.white12, height: 22),
                          Text(
                            rule.exampleReading,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Sami3aColors.shazamCyan,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: Sami3aColors.gold.withValues(alpha: 0.09),
                        border: Border.all(color: Sami3aColors.gold.withValues(alpha: 0.35)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.lightbulb_rounded, color: Sami3aColors.gold, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              rule.tip,
                              style: const TextStyle(
                                color: Sami3aColors.goldSoft,
                                fontSize: 13.5,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (_selected > 0)
                    OutlinedButton(
                      onPressed: () => setState(() => _selected--),
                      child: const Text('← Précédente'),
                    )
                  else
                    const SizedBox(),
                  if (_selected < kTajwidRules.length - 1)
                    ElevatedButton(
                      onPressed: () => setState(() => _selected++),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Sami3aColors.shazamBlue,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Règle suivante →'),
                    )
                  else
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Sami3aColors.emerald,
                        foregroundColor: Colors.black,
                      ),
                      child: const Text('Terminé (+25 XP) ✓'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 2. CARTES FLASH 3D (RÉVISION ESPACÉE : LETTRES / HARAKATS / VOCABULAIRE CORANIQUE)
// ============================================================
class _FlashCardData {
  final String frontArabic, frontHint, backTitle, backSubtitle, backDetail, badge;
  const _FlashCardData({
    required this.frontArabic,
    required this.frontHint,
    required this.backTitle,
    required this.backSubtitle,
    required this.backDetail,
    required this.badge,
  });
}

class FlashcardsScreen extends StatefulWidget {
  const FlashcardsScreen({super.key});

  @override
  State<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends State<FlashcardsScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  int _deckIdx = 2; // 0 = Alphabet, 1 = Harakats, 2 = Vocabulaire Coranique
  late List<_FlashCardData> _queue;
  int _masteredCount = 0;
  bool _isFlipped = false;

  @override
  void initState() {
    super.initState();
    QuranRepository.instance.markLessonCompleted('flashcards');
    _buildDeck();
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  void _buildDeck() {
    final List<_FlashCardData> cards;
    if (_deckIdx == 0) {
      cards = kLetters
          .map((l) => _FlashCardData(
                frontArabic: l.letter,
                frontHint: 'Touchez la carte pour révéler',
                backTitle: '${l.name} (${l.transliteration})',
                backSubtitle: l.pronunciation,
                backDetail: 'Exemple : ${l.quranExample} (${l.quranExampleMeaning})',
                badge: l.connects ? 'Liante' : 'Non-liante',
              ))
          .toList();
    } else if (_deckIdx == 1) {
      cards = kHarakats
          .map((h) => _FlashCardData(
                frontArabic: h.onLetter,
                frontHint: 'Identifiez le signe diacritique',
                backTitle: '${h.name} · son "${h.soundHint}"',
                backSubtitle: h.description.replaceAll('\n', ' '),
                backDetail: '${h.example} — ${h.exampleMeaning}',
                badge: 'Harakat',
              ))
          .toList();
    } else {
      cards = kQuranVocab
          .map((v) => _FlashCardData(
                frontArabic: v.arabic,
                frontHint: 'Mot coranique (${v.occurrences}× dans le Coran)',
                backTitle: v.french,
                backSubtitle: 'Prononciation : ${v.transliteration}',
                backDetail: 'Catégorie : ${v.category}',
                badge: '${v.occurrences}× dans le Coran',
              ))
          .toList();
    }
    cards.shuffle(Random());
    _queue = cards;
    _masteredCount = 0;
    _isFlipped = false;
  }

  void _reviewAgain() {
    if (_queue.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      final card = _queue.removeAt(0);
      final insertPos = min(3, _queue.length);
      _queue.insert(insertPos, card); // Spaced repetition: re-ask in 3 cards
      _isFlipped = false;
    });
  }

  void _markKnown() {
    if (_queue.isEmpty) return;
    HapticFeedback.mediumImpact();
    QuranRepository.instance.addAcademyXp(5);
    setState(() {
      _queue.removeAt(0);
      _masteredCount++;
      _isFlipped = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = _masteredCount + _queue.length;
    final card = _queue.isNotEmpty ? _queue.first : null;

    return Scaffold(
      backgroundColor: Sami3aColors.bgDeep,
      appBar: AppBar(title: const Text('Cartes Flash · Révision')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              // Deck Picker
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final d in const [
                    (2, 'Mots Coran (24)'),
                    (0, 'Alphabet (28)'),
                    (1, 'Harakats (8)'),
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(d.$2),
                        selected: _deckIdx == d.$1,
                        onSelected: (_) => setState(() {
                          _deckIdx = d.$1;
                          _buildDeck();
                        }),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              LinearProgressIndicator(
                value: total == 0 ? 1 : _masteredCount / total,
                color: Sami3aColors.emerald,
                backgroundColor: Colors.white12,
                minHeight: 6,
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 6),
              Text(
                '$_masteredCount / $total maîtrisées · ${_queue.length} restantes',
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),

              Expanded(
                child: Center(
                  child: card == null
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.emoji_events_rounded,
                                color: Sami3aColors.gold, size: 70),
                            const SizedBox(height: 14),
                            const Text(
                              'Paquet terminé ! MachaAllah !',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: () => setState(_buildDeck),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Sami3aColors.shazamBlue,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Recommencer le paquet'),
                            ),
                          ],
                        )
                      : GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _isFlipped = !_isFlipped);
                          },
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 280),
                            transitionBuilder: (child, anim) => ScaleTransition(
                              scale: Tween<double>(begin: 0.94, end: 1.0).animate(anim),
                              child: FadeTransition(opacity: anim, child: child),
                            ),
                            child: _isFlipped
                                ? _buildCardBack(card)
                                : _buildCardFront(card),
                          ),
                        ),
                ),
              ),

              if (card != null)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _reviewAgain,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Sami3aColors.gold,
                          side: BorderSide(color: Sami3aColors.gold.withValues(alpha: 0.5)),
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18)),
                        ),
                        icon: const Icon(Icons.replay_rounded),
                        label: const Text('À revoir'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _markKnown,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Sami3aColors.emerald,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18)),
                        ),
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('Je maîtrise (+5 XP)',
                            style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCardFront(_FlashCardData card) {
    return GlassCard(
      key: ValueKey('front_${card.frontArabic}'),
      margin: EdgeInsets.zero,
      isHighlighted: true,
      highlightColor: Sami3aColors.shazamBlueBright,
      padding: const EdgeInsets.all(28),
      child: SizedBox(
        width: double.infinity,
        height: 280,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: Sami3aColors.shazamBlue.withValues(alpha: 0.25),
                  ),
                  child: Text(
                    card.badge,
                    style: const TextStyle(
                        color: Sami3aColors.shazamCyan,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.volume_up_rounded, color: Sami3aColors.shazamCyan),
                  onPressed: () => playTextToSpeech(card.frontArabic, _audioPlayer),
                ),
              ],
            ),
            Text(
              card.frontArabic,
              textDirection: TextDirection.rtl,
              style: Sami3aTypography.quran(
                fontSize: 66,
                color: Colors.white,
                fontWeight: FontWeight.bold,
                height: 1.4,
              ),
            ),
            Text(
              card.frontHint,
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardBack(_FlashCardData card) {
    return GlassCard(
      key: ValueKey('back_${card.frontArabic}'),
      margin: EdgeInsets.zero,
      isHighlighted: true,
      highlightColor: Sami3aColors.gold,
      padding: const EdgeInsets.all(26),
      child: SizedBox(
        width: double.infinity,
        height: 280,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              card.frontArabic,
              textDirection: TextDirection.rtl,
              style: Sami3aTypography.quran(
                fontSize: 38,
                color: Sami3aColors.goldSoft,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              card.backTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              card.backSubtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Sami3aColors.shazamCyan, fontSize: 14, height: 1.45),
            ),
            const SizedBox(height: 10),
            Text(
              card.backDetail,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white60, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 3. QUIZ AUDIO — ÉCOUTE ET RETROUVE LA LETTRE
// ============================================================
class AudioLetterQuizScreen extends StatefulWidget {
  const AudioLetterQuizScreen({super.key});

  @override
  State<AudioLetterQuizScreen> createState() => _AudioLetterQuizScreenState();
}

class _AudioLetterQuizScreenState extends State<AudioLetterQuizScreen> {
  final _rng = Random();
  final AudioPlayer _audioPlayer = AudioPlayer();
  late List<ArabicLetter> _deck;
  int _idx = 0, _score = 0, _streak = 0;
  int? _chosen;
  List<ArabicLetter> _options = [];
  bool _answered = false;

  @override
  void initState() {
    super.initState();
    _deck = [...kLetters]..shuffle(_rng);
    _build();
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  void _build() {
    final c = _deck[_idx];
    final w = ([...kLetters]..shuffle(_rng)).where((l) => l.letter != c.letter).take(3).toList();
    _options = [...w, c]..shuffle(_rng);
    playTextToSpeech(c.letter, _audioPlayer);
  }

  void _answer(int i) {
    if (_answered) return;
    HapticFeedback.selectionClick();
    final isRight = _options[i].letter == _deck[_idx].letter;
    setState(() {
      _answered = true;
      _chosen = i;
      if (isRight) {
        _score++;
        _streak++;
      } else {
        _streak = 0;
      }
    });
    QuranRepository.instance.recordQuizAnswer(correct: isRight, currentStreak: _streak);
  }

  void _next() {
    _idx = (_idx + 1) % _deck.length;
    if (_idx == 0) _deck.shuffle(_rng);
    setState(() {
      _answered = false;
      _chosen = null;
      _build();
    });
  }

  @override
  Widget build(BuildContext context) {
    final correct = _deck[_idx];
    return Scaffold(
      backgroundColor: Sami3aColors.bgDeep,
      appBar: AppBar(
        title: const Text('Quiz Audio · Écoute'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text('⭐ $_score  🔥 $_streak',
                  style: const TextStyle(color: Sami3aColors.gold, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Text(
                      'Écoutez le son et sélectionnez la bonne lettre',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white60, fontSize: 15),
                    ),
                    const SizedBox(height: 22),
                    GestureDetector(
                      onTap: () => playTextToSpeech(correct.letter, _audioPlayer),
                      child: Container(
                        width: 132,
                        height: 132,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [Sami3aColors.shazamBlueBright, Sami3aColors.shazamBlueDeep],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Sami3aColors.shazamBlue.withValues(alpha: 0.45),
                              blurRadius: 28,
                            ),
                          ],
                        ),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.volume_up_rounded, color: Colors.white, size: 46),
                            SizedBox(height: 4),
                            Text('Réécouter',
                                style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.9,
                      children: List.generate(4, (i) {
                        Color bc = Colors.white24;
                        Color bg = Colors.white.withValues(alpha: 0.04);
                        if (_answered) {
                          if (_options[i].letter == correct.letter) {
                            bc = Sami3aColors.emerald;
                            bg = Sami3aColors.emerald.withValues(alpha: 0.16);
                          } else if (_chosen == i) {
                            bc = Sami3aColors.coral;
                            bg = Sami3aColors.coral.withValues(alpha: 0.16);
                          }
                        }
                        return GestureDetector(
                          onTap: () => _answer(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              color: bg,
                              border: Border.all(color: bc, width: 1.8),
                            ),
                            child: Center(
                              child: Text(
                                _options[i].letter,
                                style: Sami3aTypography.quran(
                                  fontSize: 44,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ),
            if (_answered)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _options[_chosen!].letter == correct.letter
                          ? '✅ Exact ! ${correct.name} (${correct.transliteration})'
                          : '❌ C\'était : ${correct.letter} — ${correct.name}',
                      style: TextStyle(
                        color: _options[_chosen!].letter == correct.letter
                            ? Sami3aColors.emerald
                            : Sami3aColors.coral,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Sami3aColors.shazamBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                      ),
                      onPressed: _next,
                      child: const Text('Suivant →'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
