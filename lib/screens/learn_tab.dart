import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../models/quran_models.dart';
import '../services/quran_detection_engine.dart';
import '../services/quran_repository.dart';
import '../services/tts_helper.dart';
import '../theme/sami3a_theme.dart';

// ============================================================
// ONGLET APPRENDRE — MENU ACADÉMIE AVEC PROGRESSION PERSISTANTE
// ============================================================
class LearnTab extends StatelessWidget {
  const LearnTab({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = QuranRepository.instance;
    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final stats = repo.academyStats;
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 100),
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 14, 20, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Académie',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Coach vocal IA, alphabet, harakats & tajwid',
                        style: TextStyle(color: Sami3aColors.textMuted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                // Persistent Academy Progress Card
                GlassCard(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _StatPill(
                        value: '${stats.totalCorrect}/${stats.totalAnswered}',
                        label: 'Quiz réussis',
                        color: Sami3aColors.shazamCyan,
                      ),
                      _StatPill(
                        value: '🔥 ${stats.bestStreak}',
                        label: 'Meilleure série',
                        color: Sami3aColors.gold,
                      ),
                      _StatPill(
                        value: '${stats.completedLessons.length}/4',
                        label: 'Leçons vues',
                        color: Sami3aColors.emerald,
                      ),
                    ],
                  ),
                ),
            GlassCard(
              isHighlighted: true,
              highlightColor: Sami3aColors.shazamBlueBright,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CorrectionScreen()),
              ),
              child: Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        colors: [Sami3aColors.shazamBlueBright, Sami3aColors.shazamBlueDeep],
                      ),
                    ),
                    child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Coach de Récitation IA',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Analyse mot par mot de votre prononciation',
                          style: TextStyle(color: Sami3aColors.textSecondary, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Colors.white70),
                ],
              ),
            ),
            const _SectionHeader('ALPHABET & LETTRES'),
            _LessonTile(
              icon: Icons.grid_view_rounded,
              color: Sami3aColors.shazamCyan,
              title: "L'Alphabet Arabe",
              subtitle: '28 lettres illustrées avec audio et formes',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AlphabetLessonScreen()),
              ),
            ),
            _LessonTile(
              icon: Icons.quiz_rounded,
              color: Colors.purpleAccent,
              title: 'Quiz — Lettre → Nom',
              subtitle: 'Reconnais la lettre affichée · style Quizlet',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LetterQuizScreen()),
              ),
            ),
            _LessonTile(
              icon: Icons.text_fields_rounded,
              color: Sami3aColors.emerald,
              title: 'Quiz — Nom → Lettre',
              subtitle: 'Retrouve la lettre à partir de son nom',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NameToLetterQuizScreen()),
              ),
            ),
            const _SectionHeader('VOYELLES & SIGNES (HARAKATS)'),
            _LessonTile(
              icon: Icons.water_drop_rounded,
              color: Sami3aColors.shazamBlueBright,
              title: 'Les Harakats',
              subtitle: 'Fatha · Kasra · Damma · Sukun · Shadda · Tanwin',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HarakatLessonScreen()),
              ),
            ),
            _LessonTile(
              icon: Icons.quiz_rounded,
              color: Colors.indigoAccent,
              title: 'Quiz — Harakats',
              subtitle: 'Identifie le signe diacritique sur la lettre',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HarakatQuizScreen()),
              ),
            ),
            const _SectionHeader('LIAISONS & ARTICULATION'),
            _LessonTile(
              icon: Icons.link_rounded,
              color: Colors.orangeAccent,
              title: 'Formes des lettres',
              subtitle: 'Initiale · Médiane · Finale · Isolée',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LetterFormsScreen()),
              ),
            ),
            _LessonTile(
              icon: Icons.merge_type_rounded,
              color: Sami3aColors.emerald,
              title: 'Liaisons (Wasla)',
              subtitle: 'Lam solaire/lunaire · Hamza de liaison · Règles',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const WaslaLessonScreen()),
              ),
            ),
            _LessonTile(
              icon: Icons.record_voice_over_rounded,
              color: Sami3aColors.coral,
              title: 'Makhraj — Organes',
              subtitle: "Lieu d'articulation de chaque lettre",
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MakhrajScreen()),
              ),
            ),
            const _SectionHeader('DÉFI FINAL'),
            _LessonTile(
              icon: Icons.flash_on_rounded,
              color: Sami3aColors.gold,
              title: 'Quiz Maître — Tout mélangé',
              subtitle: 'Lettres + Harakats + Formes + Liaisons',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MasterQuizScreen()),
              ),
            ),
          ],
        ),
      ),
    );
      },
    );
  }
}

class _StatPill extends StatelessWidget {
  final String value, label;
  final Color color;
  const _StatPill({required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(
            value,
            style: TextStyle(color: color, fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ],
      );
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 4),
        child: Text(
          title,
          style: const TextStyle(
            color: Sami3aColors.gold,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.6,
            fontSize: 11.5,
          ),
        ),
      );
}

class _LessonTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _LessonTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GlassCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: color.withValues(alpha: 0.18),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Sami3aColors.textMuted, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.white30),
          ],
        ),
      );
}

// ============================================================
// DATA — ALPHABET ARABE
// ============================================================
class ArabicLetter {
  final String letter, name, transliteration, pronunciation, makhraj;
  final String isolated, initial, medial, final_;
  final bool connects;
  const ArabicLetter({
    required this.letter,
    required this.name,
    required this.transliteration,
    required this.pronunciation,
    required this.makhraj,
    required this.isolated,
    required this.initial,
    required this.medial,
    required this.final_,
    this.connects = true,
  });
}

const List<ArabicLetter> kLetters = [
  ArabicLetter(letter: 'ا', name: 'Alef', transliteration: 'ā / a', pronunciation: 'Son "a" long ou support de voyelle', makhraj: 'Vide buccal (Jawf)', isolated: 'ا', initial: 'ا', medial: 'ـا', final_: 'ـا', connects: false),
  ArabicLetter(letter: 'ب', name: 'Ba', transliteration: 'b', pronunciation: 'Son "b" comme dans "bateau"', makhraj: 'Lèvres (Shafatayn)', isolated: 'ب', initial: 'بـ', medial: 'ـبـ', final_: 'ـب'),
  ArabicLetter(letter: 'ت', name: 'Ta', transliteration: 't', pronunciation: 'Son "t" comme dans "table"', makhraj: 'Dents supérieures + langue', isolated: 'ت', initial: 'تـ', medial: 'ـتـ', final_: 'ـت'),
  ArabicLetter(letter: 'ث', name: 'Tha', transliteration: 'th', pronunciation: 'Son "th" anglais de "think"', makhraj: 'Bout de langue + dents', isolated: 'ث', initial: 'ثـ', medial: 'ـثـ', final_: 'ـث'),
  ArabicLetter(letter: 'ج', name: 'Jim', transliteration: 'j', pronunciation: 'Son "dj" comme dans "djinn"', makhraj: 'Milieu langue + palais', isolated: 'ج', initial: 'جـ', medial: 'ـجـ', final_: 'ـج'),
  ArabicLetter(letter: 'ح', name: 'Ha', transliteration: 'ḥ', pronunciation: 'Son "h" soufflé, gorge serrée', makhraj: 'Gorge médiane', isolated: 'ح', initial: 'حـ', medial: 'ـحـ', final_: 'ـح'),
  ArabicLetter(letter: 'خ', name: 'Kha', transliteration: 'kh', pronunciation: 'Son "kh" guttural — comme en espagnol "Juan"', makhraj: 'Fond de la gorge', isolated: 'خ', initial: 'خـ', medial: 'ـخـ', final_: 'ـخ'),
  ArabicLetter(letter: 'د', name: 'Dal', transliteration: 'd', pronunciation: 'Son "d" comme dans "doux"', makhraj: 'Langue + dents sup.', isolated: 'د', initial: 'د', medial: 'ـد', final_: 'ـد', connects: false),
  ArabicLetter(letter: 'ذ', name: 'Dhal', transliteration: 'dh', pronunciation: 'Son "th" anglais voisé de "this"', makhraj: 'Bout de langue + dents', isolated: 'ذ', initial: 'ذ', medial: 'ـذ', final_: 'ـذ', connects: false),
  ArabicLetter(letter: 'ر', name: 'Ra', transliteration: 'r', pronunciation: 'Son "r" roulé', makhraj: 'Bord langue + palais', isolated: 'ر', initial: 'ر', medial: 'ـر', final_: 'ـر', connects: false),
  ArabicLetter(letter: 'ز', name: 'Zay', transliteration: 'z', pronunciation: 'Son "z" comme dans "zèbre"', makhraj: 'Bout langue + dents', isolated: 'ز', initial: 'ز', medial: 'ـز', final_: 'ـز', connects: false),
  ArabicLetter(letter: 'س', name: 'Sin', transliteration: 's', pronunciation: 'Son "s" comme dans "soleil"', makhraj: 'Bout langue + dents', isolated: 'س', initial: 'سـ', medial: 'ـسـ', final_: 'ـس'),
  ArabicLetter(letter: 'ش', name: 'Shin', transliteration: 'sh', pronunciation: 'Son "ch" comme dans "chat"', makhraj: 'Milieu langue + palais', isolated: 'ش', initial: 'شـ', medial: 'ـشـ', final_: 'ـش'),
  ArabicLetter(letter: 'ص', name: 'Sad', transliteration: 'ṣ', pronunciation: '"s" emphatique, bouche plus ouverte', makhraj: 'Bout langue + dents', isolated: 'ص', initial: 'صـ', medial: 'ـصـ', final_: 'ـص'),
  ArabicLetter(letter: 'ض', name: 'Dad', transliteration: 'ḍ', pronunciation: '"d" emphatique, unique à l\'arabe', makhraj: 'Bord latéral langue', isolated: 'ض', initial: 'ضـ', medial: 'ـضـ', final_: 'ـض'),
  ArabicLetter(letter: 'ط', name: 'Ta emphatique', transliteration: 'ṭ', pronunciation: '"t" emphatique, gorge ouverte', makhraj: 'Bout langue + palais', isolated: 'ط', initial: 'طـ', medial: 'ـطـ', final_: 'ـط'),
  ArabicLetter(letter: 'ظ', name: 'Dha emphatique', transliteration: 'ẓ', pronunciation: '"dh" emphatique', makhraj: 'Bout langue + dents', isolated: 'ظ', initial: 'ظـ', medial: 'ـظـ', final_: 'ـظ'),
  ArabicLetter(letter: 'ع', name: 'Ain', transliteration: 'ʿ', pronunciation: 'Contraction pharyngale voisée — unique à l\'arabe', makhraj: 'Pharynx médian', isolated: 'ع', initial: 'عـ', medial: 'ـعـ', final_: 'ـع'),
  ArabicLetter(letter: 'غ', name: 'Ghain', transliteration: 'gh', pronunciation: 'Son "gh" — comme un "r" parisien', makhraj: 'Fond de la gorge', isolated: 'غ', initial: 'غـ', medial: 'ـغـ', final_: 'ـغ'),
  ArabicLetter(letter: 'ف', name: 'Fa', transliteration: 'f', pronunciation: 'Son "f" comme dans "feu"', makhraj: 'Lèvre inf. + dents sup.', isolated: 'ف', initial: 'فـ', medial: 'ـفـ', final_: 'ـف'),
  ArabicLetter(letter: 'ق', name: 'Qaf', transliteration: 'q', pronunciation: '"k" profond du fond de la gorge', makhraj: 'Fond du palais', isolated: 'ق', initial: 'قـ', medial: 'ـقـ', final_: 'ـق'),
  ArabicLetter(letter: 'ك', name: 'Kaf', transliteration: 'k', pronunciation: 'Son "k" comme dans "kilo"', makhraj: 'Milieu du palais', isolated: 'ك', initial: 'كـ', medial: 'ـكـ', final_: 'ـك'),
  ArabicLetter(letter: 'ل', name: 'Lam', transliteration: 'l', pronunciation: 'Son "l" comme dans "lune"', makhraj: 'Bord langue + palais', isolated: 'ل', initial: 'لـ', medial: 'ـلـ', final_: 'ـل'),
  ArabicLetter(letter: 'م', name: 'Meem', transliteration: 'm', pronunciation: 'Son "m" comme dans "maison"', makhraj: 'Lèvres (Shafatayn)', isolated: 'م', initial: 'مـ', medial: 'ـمـ', final_: 'ـم'),
  ArabicLetter(letter: 'ن', name: 'Nun', transliteration: 'n', pronunciation: 'Son "n" comme dans "nuit"', makhraj: 'Bout langue + palais', isolated: 'ن', initial: 'نـ', medial: 'ـنـ', final_: 'ـن'),
  ArabicLetter(letter: 'ه', name: 'Ha (doux)', transliteration: 'h', pronunciation: 'Son "h" aspiré très doux', makhraj: 'Fond de la gorge', isolated: 'ه', initial: 'هـ', medial: 'ـهـ', final_: 'ـه'),
  ArabicLetter(letter: 'و', name: 'Waw', transliteration: 'w / ū', pronunciation: 'Son "w" ou voyelle longue "ou"', makhraj: 'Lèvres (Shafatayn)', isolated: 'و', initial: 'و', medial: 'ـو', final_: 'ـو', connects: false),
  ArabicLetter(letter: 'ي', name: 'Ya', transliteration: 'y / ī', pronunciation: 'Son "y" ou voyelle longue "i"', makhraj: 'Milieu langue + palais', isolated: 'ي', initial: 'يـ', medial: 'ـيـ', final_: 'ـي'),
];

// ============================================================
// LEÇON ALPHABET — AVEC AUDIO
// ============================================================
class AlphabetLessonScreen extends StatefulWidget {
  const AlphabetLessonScreen({super.key});
  @override
  State<AlphabetLessonScreen> createState() => _AlphabetLessonScreenState();
}

class _AlphabetLessonScreenState extends State<AlphabetLessonScreen> {
  int? _selected;
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    QuranRepository.instance.markLessonCompleted('alphabet');
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Sami3aColors.bgDeep,
      appBar: AppBar(title: const Text("L'Alphabet Arabe")),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(12),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  childAspectRatio: 1.02,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: kLetters.length,
                itemBuilder: (ctx, i) {
                  final sel = _selected == i;
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selected = _selected == i ? null : i);
                      playTextToSpeech(kLetters[i].letter, _audioPlayer);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: sel
                            ? Sami3aColors.shazamBlue.withValues(alpha: 0.28)
                            : Colors.white.withValues(alpha: 0.05),
                        border: Border.all(
                          color: sel
                              ? Sami3aColors.shazamBlueBright
                              : Colors.white.withValues(alpha: 0.14),
                          width: sel ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            kLetters[i].letter,
                            style: TextStyle(
                              fontSize: 28,
                              color: sel ? Sami3aColors.goldSoft : Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            kLetters[i].name,
                            style: const TextStyle(fontSize: 10, color: Colors.white60),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            if (_selected != null) _LetterDetail(letter: kLetters[_selected!]),
          ],
        ),
      ),
    );
  }
}

class _LetterDetail extends StatelessWidget {
  final ArabicLetter letter;
  const _LetterDetail({required this.letter});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      isHighlighted: true,
      highlightColor: Sami3aColors.shazamBlueBright,
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                letter.letter,
                style: const TextStyle(
                  fontSize: 42,
                  color: Sami3aColors.gold,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    letter.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    letter.transliteration,
                    style: const TextStyle(color: Sami3aColors.shazamCyan, fontSize: 15),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                children: [
                  Icon(
                    letter.connects ? Icons.link : Icons.link_off,
                    color: letter.connects ? Sami3aColors.emerald : Sami3aColors.coral,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    letter.connects ? 'se lie' : 'non-liante',
                    style: TextStyle(
                      color: letter.connects ? Sami3aColors.emerald : Sami3aColors.coral,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('🔊 ${letter.pronunciation}',
              style: const TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 4),
          Text('📍 ${letter.makhraj}',
              style: const TextStyle(color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _FormChip('Isolée', letter.isolated),
              _FormChip('Initiale', letter.initial),
              _FormChip('Médiane', letter.medial),
              _FormChip('Finale', letter.final_),
            ],
          ),
        ],
      ),
    );
  }
}

class _FormChip extends StatelessWidget {
  final String label, form;
  const _FormChip(this.label, this.form);
  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(form,
              style: const TextStyle(fontSize: 20, color: Colors.white, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 9.5, color: Colors.white38)),
        ],
      );
}

// ============================================================
// QUIZ 1 — LETTRE → NOM
// ============================================================
class LetterQuizScreen extends StatefulWidget {
  const LetterQuizScreen({super.key});
  @override
  State<LetterQuizScreen> createState() => _LetterQuizScreenState();
}

class _LetterQuizScreenState extends State<LetterQuizScreen> {
  final _rng = Random();
  late List<ArabicLetter> _deck;
  int _idx = 0, _score = 0, _streak = 0, _best = 0;
  int? _chosen;
  List<ArabicLetter> _options = [];
  bool _answered = false;

  @override
  void initState() {
    super.initState();
    _deck = [...kLetters]..shuffle(_rng);
    _build();
  }

  void _build() {
    final correct = _deck[_idx];
    final wrongs = ([...kLetters]..shuffle(_rng))
        .where((l) => l.letter != correct.letter)
        .take(3)
        .toList();
    _options = [...wrongs, correct]..shuffle(_rng);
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
        _best = max(_best, _streak);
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
    final screenWidth = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: Sami3aColors.bgDeep,
      appBar: AppBar(
        title: const Text('Quiz — Lettres'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('⭐ $_score',
                    style: const TextStyle(
                        color: Sami3aColors.gold, fontWeight: FontWeight.bold, fontSize: 17)),
                Text('🔥 $_streak (max $_best)',
                    style: const TextStyle(color: Colors.orangeAccent, fontSize: 10)),
              ],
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
                    LinearProgressIndicator(
                      value: (_idx + 1) / kLetters.length,
                      color: Sami3aColors.shazamBlueBright,
                      backgroundColor: Colors.white12,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    const SizedBox(height: 16),
                    const Text('Quel est le nom de cette lettre ?',
                        style: TextStyle(color: Colors.white54, fontSize: 16)),
                    const SizedBox(height: 16),
                    Container(
                      width: (screenWidth * 0.35).clamp(110, 150),
                      height: (screenWidth * 0.35).clamp(110, 150),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Sami3aColors.shazamBlue.withValues(alpha: 0.35),
                            Colors.transparent,
                          ],
                        ),
                        border: Border.all(
                          color: Sami3aColors.shazamBlueBright.withValues(alpha: 0.6),
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          correct.letter,
                          style: const TextStyle(
                            fontSize: 56,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ...List.generate(4, (i) {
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
                          margin: const EdgeInsets.symmetric(vertical: 5),
                          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: bg,
                            border: Border.all(color: bc, width: 1.8),
                          ),
                          child: Row(
                            children: [
                              Text(
                                String.fromCharCode(65 + i),
                                style: TextStyle(
                                  color: _answered && _options[i].letter == correct.letter
                                      ? Sami3aColors.emerald
                                      : Colors.white54,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(_options[i].name,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 17,
                                            fontWeight: FontWeight.bold)),
                                    Text(_options[i].transliteration,
                                        style: const TextStyle(color: Colors.white38, fontSize: 12)),
                                  ],
                                ),
                              ),
                              if (_answered && _options[i].letter == correct.letter)
                                const Icon(Icons.check_circle, color: Sami3aColors.emerald),
                              if (_answered &&
                                  _chosen == i &&
                                  _options[i].letter != correct.letter)
                                const Icon(Icons.cancel, color: Sami3aColors.coral),
                            ],
                          ),
                        ),
                      );
                    }),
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
                          ? '✅ ${correct.name} — ${correct.transliteration}'
                          : '❌ C\'était : ${correct.name}',
                      style: TextStyle(
                        color: _options[_chosen!].letter == correct.letter
                            ? Sami3aColors.emerald
                            : Sami3aColors.coral,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(correct.pronunciation,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white54, fontSize: 13)),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Sami3aColors.shazamBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                      ),
                      onPressed: _next,
                      child: const Text('Suivant →', style: TextStyle(fontWeight: FontWeight.bold)),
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
// QUIZ 2 — NOM → LETTRE
// ============================================================
class NameToLetterQuizScreen extends StatefulWidget {
  const NameToLetterQuizScreen({super.key});
  @override
  State<NameToLetterQuizScreen> createState() => _NameToLetterQuizScreenState();
}

class _NameToLetterQuizScreenState extends State<NameToLetterQuizScreen> {
  final _rng = Random();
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

  void _build() {
    final c = _deck[_idx];
    final w = ([...kLetters]..shuffle(_rng)).where((l) => l.letter != c.letter).take(3).toList();
    _options = [...w, c]..shuffle(_rng);
  }

  void _answer(int i) {
    if (_answered) return;
    setState(() {
      _answered = true;
      _chosen = i;
      if (_options[i].letter == _deck[_idx].letter) {
        _score++;
        _streak++;
      } else {
        _streak = 0;
      }
    });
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
        title: const Text('Quiz — Écriture'),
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
                    const SizedBox(height: 12),
                    const Text('Quelle est la lettre correspondante ?',
                        style: TextStyle(color: Colors.white54, fontSize: 16)),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: Colors.purpleAccent.withValues(alpha: 0.5), width: 2),
                        color: Colors.purpleAccent.withValues(alpha: 0.1),
                      ),
                      child: Column(
                        children: [
                          Text(correct.name,
                              style: const TextStyle(
                                  fontSize: 30, color: Colors.white, fontWeight: FontWeight.bold)),
                          Text(correct.transliteration,
                              style: const TextStyle(
                                  fontSize: 16, color: Sami3aColors.shazamCyan)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 2.2,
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
                              borderRadius: BorderRadius.circular(16),
                              color: bg,
                              border: Border.all(color: bc, width: 1.8),
                            ),
                            child: Center(
                              child: Text(_options[i].letter,
                                  style: const TextStyle(
                                      fontSize: 38,
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold)),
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
                          ? '✅ Bravo !'
                          : '❌ C\'était : ${correct.letter} (${correct.name})',
                      style: TextStyle(
                        color: _options[_chosen!].letter == correct.letter
                            ? Sami3aColors.emerald
                            : Sami3aColors.coral,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(correct.pronunciation,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white54, fontSize: 13)),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Sami3aColors.shazamBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                      ),
                      onPressed: _next,
                      child: const Text('Suivant →', style: TextStyle(fontWeight: FontWeight.bold)),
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
// DATA — HARAKATS
// ============================================================
class Harakat {
  final String sign, name, onLetter, description, example, exampleMeaning;
  const Harakat({
    required this.sign,
    required this.name,
    required this.onLetter,
    required this.description,
    required this.example,
    required this.exampleMeaning,
  });
}

const List<Harakat> kHarakats = [
  Harakat(sign: 'َ', name: 'Fatha', onLetter: 'بَ', description: 'Voyelle courte "a"\nSe prononce comme "a" dans "patte". Placée AU-DESSUS de la lettre.', example: 'كَتَبَ', exampleMeaning: 'kataba — il a écrit'),
  Harakat(sign: 'ِ', name: 'Kasra', onLetter: 'بِ', description: 'Voyelle courte "i"\nSe prononce comme "i" dans "lit". Placée EN-DESSOUS de la lettre.', example: 'بِسْمِ', exampleMeaning: 'bismi — au nom de'),
  Harakat(sign: 'ُ', name: 'Damma', onLetter: 'بُ', description: 'Voyelle courte "u"\nSe prononce comme "ou" dans "loup". Placée AU-DESSUS de la lettre.', example: 'كُتُبٌ', exampleMeaning: 'kutubun — des livres'),
  Harakat(sign: 'ْ', name: 'Sukun', onLetter: 'بْ', description: 'Absence de voyelle (consonne fermée)\nLa lettre est prononcée sans son vocalique qui suit.', example: 'قُلْ', exampleMeaning: 'qul — dis'),
  Harakat(sign: 'ّ', name: 'Shadda', onLetter: 'بّ', description: 'Doublement de la consonne\nLa lettre est prononcée deux fois (géminée).', example: 'اللَّهُ', exampleMeaning: 'Allāhu — Dieu'),
  Harakat(sign: 'ً', name: 'Tanwin Fath', onLetter: 'بً', description: 'Nunation fatha\nProduit le son "an" à la fin du mot.', example: 'كِتَابًا', exampleMeaning: 'kitāban — un livre'),
  Harakat(sign: 'ٍ', name: 'Tanwin Kasr', onLetter: 'بٍ', description: 'Nunation kasra\nProduit le son "in" à la fin du mot.', example: 'بِبَيْتٍ', exampleMeaning: 'bi baytin — dans une maison'),
  Harakat(sign: 'ٌ', name: 'Tanwin Damm', onLetter: 'بٌ', description: 'Nunation damma\nProduit le son "un" à la fin du mot.', example: 'بَيْتٌ', exampleMeaning: 'baytun — une maison'),
];

class HarakatLessonScreen extends StatefulWidget {
  const HarakatLessonScreen({super.key});
  @override
  State<HarakatLessonScreen> createState() => _HarakatLessonScreenState();
}

class _HarakatLessonScreenState extends State<HarakatLessonScreen> {
  int _page = 0;

  @override
  void initState() {
    super.initState();
    QuranRepository.instance.markLessonCompleted('harakats');
  }

  @override
  Widget build(BuildContext context) {
    final h = kHarakats[_page];
    return Scaffold(
      backgroundColor: Sami3aColors.bgDeep,
      appBar: AppBar(title: const Text('Les Harakats (الحركات)')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  kHarakats.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: _page == i ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: _page == i ? Sami3aColors.shazamBlueBright : Colors.white24,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Sami3aColors.shazamBlue.withValues(alpha: 0.35),
                            Colors.transparent,
                          ],
                        ),
                        border: Border.all(
                          color: Sami3aColors.shazamBlueBright.withValues(alpha: 0.55),
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: Text(h.onLetter,
                            style: const TextStyle(
                                fontSize: 56, color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(h.name,
                        style: const TextStyle(
                            fontSize: 28, color: Sami3aColors.gold, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        color: Sami3aColors.shazamBlue.withValues(alpha: 0.18),
                        border: Border.all(
                            color: Sami3aColors.shazamBlueBright.withValues(alpha: 0.4)),
                      ),
                      child: Text('Signe : ${h.sign}',
                          style: const TextStyle(
                              fontSize: 16,
                              color: Sami3aColors.shazamCyan,
                              fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(height: 20),
                    GlassCard(
                      margin: EdgeInsets.zero,
                      child: Text(h.description,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white70, fontSize: 15, height: 1.7)),
                    ),
                    const SizedBox(height: 14),
                    GlassCard(
                      margin: EdgeInsets.zero,
                      isHighlighted: true,
                      highlightColor: Sami3aColors.gold,
                      child: Column(
                        children: [
                          const Text('EXEMPLE CORANIQUE',
                              style: TextStyle(
                                  color: Sami3aColors.gold,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.2)),
                          const SizedBox(height: 8),
                          Text(h.example,
                              textDirection: TextDirection.rtl,
                              style: const TextStyle(
                                  fontSize: 36, color: Colors.white, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text(h.exampleMeaning,
                              style: const TextStyle(color: Colors.white60, fontSize: 14)),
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
                  if (_page > 0)
                    OutlinedButton(
                      onPressed: () => setState(() => _page--),
                      child: const Text('← Précédent'),
                    )
                  else
                    const SizedBox(),
                  if (_page < kHarakats.length - 1)
                    ElevatedButton(
                      onPressed: () => setState(() => _page++),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Sami3aColors.shazamBlue,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Suivant →'),
                    )
                  else
                    ElevatedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const HarakatQuizScreen()),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Sami3aColors.emerald,
                        foregroundColor: Colors.black,
                      ),
                      child: const Text('Passer le Quiz ✓'),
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

class HarakatQuizScreen extends StatefulWidget {
  const HarakatQuizScreen({super.key});
  @override
  State<HarakatQuizScreen> createState() => _HarakatQuizScreenState();
}

class _HarakatQuizScreenState extends State<HarakatQuizScreen> {
  final _rng = Random();
  late List<Harakat> _deck;
  int _idx = 0, _score = 0, _streak = 0;
  int? _chosen;
  List<Harakat> _options = [];
  bool _answered = false;

  @override
  void initState() {
    super.initState();
    _deck = [...kHarakats]..shuffle(_rng);
    _build();
  }

  void _build() {
    final c = _deck[_idx];
    final w = ([...kHarakats]..shuffle(_rng)).where((h) => h.name != c.name).take(3).toList();
    _options = [...w, c]..shuffle(_rng);
  }

  void _answer(int i) {
    if (_answered) return;
    setState(() {
      _answered = true;
      _chosen = i;
      if (_options[i].name == _deck[_idx].name) {
        _score++;
        _streak++;
      } else {
        _streak = 0;
      }
    });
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
        title: const Text('Quiz — Harakats'),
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
                    const Text('Quel est ce signe diacritique ?',
                        style: TextStyle(color: Colors.white54, fontSize: 16)),
                    const SizedBox(height: 16),
                    Container(
                      width: 130,
                      height: 130,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Colors.indigoAccent.withValues(alpha: 0.3),
                            Colors.transparent,
                          ],
                        ),
                        border: Border.all(
                            color: Colors.indigoAccent.withValues(alpha: 0.5), width: 2),
                      ),
                      child: Center(
                        child: Text(correct.onLetter,
                            style: const TextStyle(
                                fontSize: 52, color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ...List.generate(4, (i) {
                      Color bc = Colors.white24;
                      Color bg = Colors.white.withValues(alpha: 0.04);
                      if (_answered) {
                        if (_options[i].name == correct.name) {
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
                          margin: const EdgeInsets.symmetric(vertical: 5),
                          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: bg,
                            border: Border.all(color: bc, width: 1.8),
                          ),
                          child: Row(
                            children: [
                              Text(_options[i].name,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold)),
                              const Spacer(),
                              if (_answered && _options[i].name == correct.name)
                                const Icon(Icons.check_circle, color: Sami3aColors.emerald),
                              if (_answered && _chosen == i && _options[i].name != correct.name)
                                const Icon(Icons.cancel, color: Sami3aColors.coral),
                            ],
                          ),
                        ),
                      );
                    }),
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
                      _options[_chosen!].name == correct.name
                          ? '✅ ${correct.name} !'
                          : '❌ C\'était : ${correct.name}',
                      style: TextStyle(
                        color: _options[_chosen!].name == correct.name
                            ? Sami3aColors.emerald
                            : Sami3aColors.coral,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(correct.exampleMeaning,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white54, fontSize: 13)),
                    const SizedBox(height: 14),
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

// ============================================================
// FORMES DES LETTRES — AVEC AUDIO
// ============================================================
class LetterFormsScreen extends StatefulWidget {
  const LetterFormsScreen({super.key});
  @override
  State<LetterFormsScreen> createState() => _LetterFormsScreenState();
}

class _LetterFormsScreenState extends State<LetterFormsScreen> {
  int _sel = 0;
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    QuranRepository.instance.markLessonCompleted('forms');
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = kLetters[_sel];
    return Scaffold(
      backgroundColor: Sami3aColors.bgDeep,
      appBar: AppBar(title: const Text('Formes des lettres')),
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 68,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                itemCount: kLetters.length,
                itemBuilder: (_, i) => GestureDetector(
                  onTap: () {
                    setState(() => _sel = i);
                    playTextToSpeech(kLetters[i].letter, _audioPlayer);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: _sel == i
                          ? Sami3aColors.shazamBlue.withValues(alpha: 0.28)
                          : Colors.white.withValues(alpha: 0.05),
                      border: Border.all(
                        color: _sel == i ? Sami3aColors.shazamBlueBright : Colors.white12,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        kLetters[i].letter,
                        style: TextStyle(
                          fontSize: 22,
                          color: _sel == i ? Sami3aColors.goldSoft : Colors.white70,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(l.name,
                        style: const TextStyle(
                            fontSize: 26, color: Sami3aColors.gold, fontWeight: FontWeight.bold)),
                    Text(l.transliteration,
                        style: const TextStyle(fontSize: 15, color: Sami3aColors.shazamCyan)),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        _FormsCard('Isolée\nمعزولة', l.isolated, Sami3aColors.shazamCyan),
                        _FormsCard('Initiale\nأول', l.initial, Sami3aColors.emerald),
                        _FormsCard('Médiane\nوسط', l.medial, Colors.orangeAccent),
                        _FormsCard('Finale\nآخر', l.final_, Colors.purpleAccent),
                      ],
                    ),
                    const SizedBox(height: 20),
                    GlassCard(
                      margin: EdgeInsets.zero,
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                l.connects ? Icons.link_rounded : Icons.link_off_rounded,
                                color: l.connects ? Sami3aColors.emerald : Sami3aColors.coral,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  l.connects
                                      ? 'Se lie à la lettre suivante'
                                      : 'Ne se lie PAS à la lettre suivante — 6 lettres non-liantes : ا د ذ ر ز و',
                                  style: TextStyle(
                                    color: l.connects ? Sami3aColors.emerald : Sami3aColors.coral,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text('🔊 ${l.pronunciation}',
                              style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.5)),
                          const SizedBox(height: 8),
                          Text('📍 Makhraj : ${l.makhraj}',
                              style: const TextStyle(color: Sami3aColors.gold, fontSize: 13)),
                        ],
                      ),
                    ),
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

class _FormsCard extends StatelessWidget {
  final String label, form;
  final Color color;
  const _FormsCard(this.label, this.form, this.color);

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: color.withValues(alpha: 0.09),
            border: Border.all(color: color.withValues(alpha: 0.4)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(form,
                  style: const TextStyle(
                      fontSize: 26, color: Colors.white, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 9.5, color: color)),
            ],
          ),
        ),
      );
}

// ============================================================
// LEÇON WASLA
// ============================================================
class WaslaLesson {
  final String title, rule, example, explanation, tip;
  const WaslaLesson({
    required this.title,
    required this.rule,
    required this.example,
    required this.explanation,
    required this.tip,
  });
}

const List<WaslaLesson> kWasla = [
  WaslaLesson(title: "Direction de l'écriture", rule: "L'arabe s'écrit et se lit DE DROITE À GAUCHE. Les lettres se lient entre elles pour former des mots.", example: 'بسم الله', explanation: 'On lit : bismi-llāh — de droite à gauche', tip: '💡 Commence toujours par le côté droit'),
  WaslaLesson(title: 'Les 6 lettres non-liantes', rule: 'Ces 6 lettres ne se lient JAMAIS à la lettre qui les suit : Alef (ا), Dal (د), Dhal (ذ), Ra (ر), Zay (ز), Waw (و).', example: 'وَلَد · زَيْد', explanation: 'Elles créent une pause visuelle.', tip: '💡 "Adore Zora" → أ د ذ ر ز و'),
  WaslaLesson(title: 'La Hamza de liaison (ٱ)', rule: "Lorsqu'un mot commence par une Hamza de liaison (ٱ) et que le mot précédent se termine par une voyelle, la Hamza disparaît à l'oral.", example: 'بِسْمِ ٱللَّهِ → bismillāh', explanation: "Le 'mi' se lie directement au 'llā'", tip: '💡 Se dit en un souffle'),
  WaslaLesson(title: 'Lam solaire (شمسي) ☀️', rule: "Quand l'article 'ال' précède une lettre solaire, le Lam disparaît et la lettre suivante est doublée (Shadda).", example: 'الشَّمْس → ash-shams', explanation: 'Le L de ال disparaît.', tip: '💡 14 lettres solaires'),
  WaslaLesson(title: 'Lam lunaire (قمري) 🌙', rule: "Quand l'article 'ال' précède une lettre lunaire, le Lam est prononcé normalement.", example: 'الْقَمَر → al-qamar', explanation: 'Le L de ال se prononce clairement.', tip: '💡 14 lettres lunaires'),
];

class WaslaLessonScreen extends StatefulWidget {
  const WaslaLessonScreen({super.key});
  @override
  State<WaslaLessonScreen> createState() => _WaslaLessonScreenState();
}

class _WaslaLessonScreenState extends State<WaslaLessonScreen> {
  int _page = 0;

  @override
  void initState() {
    super.initState();
    QuranRepository.instance.markLessonCompleted('wasla');
  }

  @override
  Widget build(BuildContext context) {
    final w = kWasla[_page];
    return Scaffold(
      backgroundColor: Sami3aColors.bgDeep,
      appBar: AppBar(title: const Text('Liaisons (Wasla)')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  kWasla.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: _page == i ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: _page == i ? Colors.orangeAccent : Colors.white24,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${_page + 1} / ${kWasla.length}',
                        style: const TextStyle(color: Colors.white38, fontSize: 12)),
                    const SizedBox(height: 6),
                    Text(w.title,
                        style: const TextStyle(
                            color: Colors.orangeAccent, fontSize: 24, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 14),
                    GlassCard(
                      margin: EdgeInsets.zero,
                      child: Text(w.rule,
                          style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.7)),
                    ),
                    const SizedBox(height: 14),
                    GlassCard(
                      margin: EdgeInsets.zero,
                      isHighlighted: true,
                      highlightColor: Colors.orangeAccent,
                      child: Column(
                        children: [
                          Text(w.example,
                              textDirection: TextDirection.rtl,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 28,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  height: 1.6)),
                          const Divider(color: Colors.white10, height: 20),
                          Text(w.explanation,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 14, height: 1.5)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: Sami3aColors.gold.withValues(alpha: 0.08),
                        border: Border.all(color: Sami3aColors.gold.withValues(alpha: 0.3)),
                      ),
                      child: Text(w.tip,
                          style: const TextStyle(
                              color: Sami3aColors.gold, fontSize: 14, height: 1.5)),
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
                  if (_page > 0)
                    OutlinedButton(
                      onPressed: () => setState(() => _page--),
                      child: const Text('← Retour'),
                    )
                  else
                    const SizedBox(),
                  if (_page < kWasla.length - 1)
                    ElevatedButton(
                      onPressed: () => setState(() => _page++),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Sami3aColors.shazamBlue,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Suivant →'),
                    )
                  else
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Sami3aColors.emerald,
                        foregroundColor: Colors.black,
                      ),
                      child: const Text('Terminé ✓'),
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
// LEÇON MAKHRAJ
// ============================================================
class MakhrajGroup {
  final String zone, description;
  final Color color;
  final List<String> letters;
  const MakhrajGroup({
    required this.zone,
    required this.description,
    required this.color,
    required this.letters,
  });
}

const List<MakhrajGroup> kMakhrajGroups = [
  MakhrajGroup(zone: 'Vide buccal — الجوف', description: "Sons des voyelles longues. L'air circule librement dans la bouche.", color: Sami3aColors.gold, letters: ['ا', 'و', 'ي']),
  MakhrajGroup(zone: 'Gorge — الحلق', description: 'Sons produits dans la gorge. Souvent difficiles pour les non-arabophones.', color: Sami3aColors.coral, letters: ['ء', 'ه', 'ع', 'ح', 'غ', 'خ']),
  MakhrajGroup(zone: 'Langue — اللسان', description: 'La majorité des lettres arabes (palais, milieu, bord, bout de langue).', color: Sami3aColors.shazamBlueBright, letters: ['ق', 'ك', 'ج', 'ش', 'ي', 'ض', 'ل', 'ن', 'ر', 'ط', 'د', 'ت', 'ص', 'ز', 'س', 'ظ', 'ذ', 'ث']),
  MakhrajGroup(zone: 'Lèvres — الشفتان', description: 'Sons produits avec les lèvres ensemble ou avec les dents.', color: Sami3aColors.emerald, letters: ['ب', 'م', 'و', 'ف']),
  MakhrajGroup(zone: 'Nasale — الخيشوم', description: 'Son nasal (Ghunna) pour le Nun et le Meem.', color: Colors.purpleAccent, letters: ['نّ', 'مّ']),
];

class MakhrajScreen extends StatefulWidget {
  const MakhrajScreen({super.key});
  @override
  State<MakhrajScreen> createState() => _MakhrajScreenState();
}

class _MakhrajScreenState extends State<MakhrajScreen> {
  int? _open;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Sami3aColors.bgDeep,
      appBar: AppBar(title: const Text('Makhraj — Articulation')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text(
                "Le Makhraj (مخرج) désigne le lieu précis d'où est émis le son de chaque lettre. C'est la base du Tajwid.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54, fontSize: 14, height: 1.7),
              ),
            ),
            ...List.generate(kMakhrajGroups.length, (i) {
              final g = kMakhrajGroups[i];
              final isOpen = _open == i;
              return GestureDetector(
                onTap: () => setState(() => _open = isOpen ? null : i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: g.color.withValues(alpha: isOpen ? 0.13 : 0.06),
                    border: Border.all(
                      color: g.color.withValues(alpha: isOpen ? 0.6 : 0.25),
                      width: isOpen ? 1.8 : 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: g.color.withValues(alpha: 0.2),
                              child: Text('${i + 1}',
                                  style: TextStyle(
                                      color: g.color, fontWeight: FontWeight.bold, fontSize: 12)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(g.zone,
                                  style: TextStyle(
                                      color: g.color, fontSize: 16, fontWeight: FontWeight.bold)),
                            ),
                            Icon(isOpen ? Icons.expand_less : Icons.expand_more, color: g.color),
                          ],
                        ),
                      ),
                      if (isOpen)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(g.description,
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 13, height: 1.6)),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: g.letters
                                    .map((l) => Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 6),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(10),
                                            color: g.color.withValues(alpha: 0.16),
                                            border: Border.all(
                                                color: g.color.withValues(alpha: 0.5)),
                                          ),
                                          child: Text(l,
                                              style: TextStyle(
                                                  fontSize: 22,
                                                  color: g.color,
                                                  fontWeight: FontWeight.bold)),
                                        ))
                                    .toList(),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// QUIZ MAÎTRE
// ============================================================
enum _QType { letterToName, nameToLetter, harakatToName, formQuestion }

class MasterQuizScreen extends StatefulWidget {
  const MasterQuizScreen({super.key});
  @override
  State<MasterQuizScreen> createState() => _MasterQuizScreenState();
}

class _MasterQuizScreenState extends State<MasterQuizScreen> {
  final _rng = Random();
  int _score = 0, _total = 0, _streak = 0, _best = 0;
  int? _chosen;
  bool _answered = false;
  late _QuizQuestion _q;

  @override
  void initState() {
    super.initState();
    _q = _generate();
  }

  _QuizQuestion _generate() {
    final type = _QType.values[_rng.nextInt(_QType.values.length)];
    switch (type) {
      case _QType.letterToName:
        final deck = [...kLetters]..shuffle(_rng);
        final c = deck.first;
        final opts = ([...kLetters]..shuffle(_rng))
            .where((l) => l.letter != c.letter)
            .take(3)
            .map((l) => l.name)
            .toList()
          ..add(c.name);
        opts.shuffle(_rng);
        return _QuizQuestion(
          type: type,
          displayBig: c.letter,
          prompt: 'Quel est le nom de cette lettre ?',
          correct: c.name,
          options: opts,
          badge: 'Lettre → Nom',
        );
      case _QType.nameToLetter:
        final deck = [...kLetters]..shuffle(_rng);
        final c = deck.first;
        final opts = ([...kLetters]..shuffle(_rng))
            .where((l) => l.letter != c.letter)
            .take(3)
            .map((l) => l.letter)
            .toList()
          ..add(c.letter);
        opts.shuffle(_rng);
        return _QuizQuestion(
          type: type,
          displayBig: '${c.name}\n${c.transliteration}',
          prompt: 'Quelle est la lettre correspondante ?',
          correct: c.letter,
          options: opts,
          badge: 'Nom → Lettre',
          bigOptions: true,
        );
      case _QType.harakatToName:
        final deck = [...kHarakats]..shuffle(_rng);
        final c = deck.first;
        final opts = ([...kHarakats]..shuffle(_rng))
            .where((h) => h.name != c.name)
            .take(3)
            .map((h) => h.name)
            .toList()
          ..add(c.name);
        opts.shuffle(_rng);
        return _QuizQuestion(
          type: type,
          displayBig: c.onLetter,
          prompt: 'Quel est ce signe diacritique ?',
          correct: c.name,
          options: opts,
          badge: 'Harakat',
        );
      case _QType.formQuestion:
        final deck = [...kLetters]..shuffle(_rng);
        final c = deck.first;
        final forms = [c.isolated, c.initial, c.medial, c.final_];
        const formNames = ['Isolée', 'Initiale', 'Médiane', 'Finale'];
        final fi = _rng.nextInt(4);
        final correct = forms[fi];
        final otherLetters =
            ([...kLetters]..shuffle(_rng)).where((l) => l.letter != c.letter).take(3).toList();
        final opts = otherLetters
            .map((l) => [l.isolated, l.initial, l.medial, l.final_][fi])
            .toList()
          ..add(correct);
        opts.shuffle(_rng);
        return _QuizQuestion(
          type: type,
          displayBig: c.name,
          prompt: 'Quelle est la forme ${formNames[fi]} de cette lettre ?',
          correct: correct,
          options: opts,
          badge: 'Forme',
          bigOptions: true,
        );
    }
  }

  void _answer(int i) {
    if (_answered) return;
    _total++;
    final isRight = _q.options[i] == _q.correct;
    setState(() {
      _answered = true;
      _chosen = i;
      if (isRight) {
        _score++;
        _streak++;
        _best = max(_best, _streak);
      } else {
        _streak = 0;
      }
    });
    QuranRepository.instance.recordQuizAnswer(correct: isRight, currentStreak: _streak);
  }

  void _next() => setState(() {
        _answered = false;
        _chosen = null;
        _q = _generate();
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Sami3aColors.bgDeep,
      appBar: AppBar(
        title: const Text('Quiz Maître'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('⭐ $_score / $_total',
                    style: const TextStyle(
                        color: Sami3aColors.gold, fontWeight: FontWeight.bold, fontSize: 15)),
                Text('🔥 $_streak (max $_best)',
                    style: const TextStyle(color: Colors.orangeAccent, fontSize: 10)),
              ],
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Chip(
                      label: Text(_q.badge,
                          style: const TextStyle(
                              color: Colors.black, fontWeight: FontWeight.bold, fontSize: 11)),
                      backgroundColor: Sami3aColors.gold,
                    ),
                    const SizedBox(height: 12),
                    Text(_q.prompt, style: const TextStyle(color: Colors.white54, fontSize: 15)),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        gradient: RadialGradient(
                          colors: [
                            Sami3aColors.shazamBlue.withValues(alpha: 0.2),
                            Colors.transparent,
                          ],
                        ),
                        border: Border.all(
                            color: Sami3aColors.shazamBlueBright.withValues(alpha: 0.45), width: 2),
                      ),
                      child: Text(
                        _q.displayBig,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontSize: _q.bigOptions ? 26 : 50,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (_q.bigOptions)
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 2.3,
                        children: List.generate(4, (i) {
                          Color bc = Colors.white24;
                          Color bg = Colors.white.withValues(alpha: 0.04);
                          if (_answered) {
                            if (_q.options[i] == _q.correct) {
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
                                borderRadius: BorderRadius.circular(16),
                                color: bg,
                                border: Border.all(color: bc, width: 1.8),
                              ),
                              child: Center(
                                child: Text(_q.options[i],
                                    style: const TextStyle(
                                        fontSize: 30,
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold)),
                              ),
                            ),
                          );
                        }),
                      )
                    else
                      ...List.generate(4, (i) {
                        Color bc = Colors.white24;
                        Color bg = Colors.white.withValues(alpha: 0.04);
                        if (_answered) {
                          if (_q.options[i] == _q.correct) {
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
                            margin: const EdgeInsets.symmetric(vertical: 5),
                            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              color: bg,
                              border: Border.all(color: bc, width: 1.8),
                            ),
                            child: Row(
                              children: [
                                Text(_q.options[i],
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold)),
                                const Spacer(),
                                if (_answered && _q.options[i] == _q.correct)
                                  const Icon(Icons.check_circle, color: Sami3aColors.emerald),
                                if (_answered && _chosen == i && _q.options[i] != _q.correct)
                                  const Icon(Icons.cancel, color: Sami3aColors.coral),
                              ],
                            ),
                          ),
                        );
                      }),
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
                    if (_streak >= 3)
                      Text('🔥 Série de $_streak !',
                          style: const TextStyle(
                              color: Colors.orangeAccent,
                              fontSize: 16,
                              fontWeight: FontWeight.bold)),
                    Text(
                      _q.options[_chosen!] == _q.correct
                          ? '✅ Excellent !'
                          : '❌ Réponse : ${_q.correct}',
                      style: TextStyle(
                        color: _q.options[_chosen!] == _q.correct
                            ? Sami3aColors.emerald
                            : Sami3aColors.coral,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Sami3aColors.shazamBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 42, vertical: 14),
                      ),
                      onPressed: _next,
                      child: const Text('Question suivante →'),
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

class _QuizQuestion {
  final _QType type;
  final String displayBig, prompt, correct, badge;
  final List<String> options;
  final bool bigOptions;
  const _QuizQuestion({
    required this.type,
    required this.displayBig,
    required this.prompt,
    required this.correct,
    required this.options,
    required this.badge,
    this.bigOptions = false,
  });
}

// ============================================================
// COACH RÉCITATION IA — ANALYSE MOT PAR MOT
// ============================================================
class CorrectionScreen extends StatefulWidget {
  const CorrectionScreen({super.key});
  @override
  State<CorrectionScreen> createState() => _CorrectionScreenState();
}

class _CorrectionScreenState extends State<CorrectionScreen> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isListening = false;

  static const List<Map<String, String>> _targets = [
    {'ar': 'قُلْ هُوَ اللَّهُ أَحَدٌ', 'ph': 'Qul huwa Allahu ahad', 'fr': "Dis : Il est Allah, l'Unique"},
    {'ar': 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ', 'ph': 'Bismillahi rahmani raheem', 'fr': "Au nom d'Allah, le Tout Miséricordieux"},
    {'ar': 'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ', 'ph': "Alhamdu lillahi rabbil 'alameen", 'fr': 'Louange à Allah, Seigneur des mondes'},
    {'ar': 'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ', 'ph': "Iyyaka na'budu wa iyyaka nasta'een", 'fr': "C'est Toi que nous adorons et Toi dont nous implorons le secours"},
    {'ar': 'اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ', 'ph': 'Ihdina as-sirata al-mustaqim', 'fr': 'Guide-nous dans le droit chemin'},
    {'ar': 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ', 'ph': 'Subhanallahi wa bihamdihi', 'fr': 'Gloire à Allah et par Sa louange'},
  ];

  int _targetIdx = 0;
  String _recognized = '';
  RecitationEvaluation? _evaluation;

  @override
  void dispose() {
    _speech.stop();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_isListening) {
      setState(() => _isListening = false);
      _speech.stop();
      return;
    }
    final ok = await _speech.initialize(
      onError: (_) {
        if (mounted) setState(() => _isListening = false);
      },
    );
    if (ok) {
      setState(() {
        _isListening = true;
        _recognized = '';
        _evaluation = null;
      });
      _speech.listen(
        localeId: 'ar_SA',
        listenOptions: stt.SpeechListenOptions(
          listenMode: stt.ListenMode.dictation,
          partialResults: true,
        ),
        onResult: (r) {
          if (!mounted) return;
          final eval = QuranDetectionEngine.evaluateRecitation(
            expectedArabic: _targets[_targetIdx]['ar']!,
            spokenArabic: r.recognizedWords,
          );
          setState(() {
            _recognized = r.recognizedWords;
            _evaluation = eval;
            if (r.finalResult) {
              _isListening = false;
              if (eval.isPerfect) HapticFeedback.heavyImpact();
            }
          });
        },
      );
    }
  }

  void _nextTarget() {
    setState(() {
      _targetIdx = (_targetIdx + 1) % _targets.length;
      _recognized = '';
      _evaluation = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final target = _targets[_targetIdx];
    final eval = _evaluation;

    return Scaffold(
      backgroundColor: Sami3aColors.bgDeep,
      appBar: AppBar(
        title: const Text('Coach Récitation IA'),
        actions: [
          IconButton(
            icon: const Icon(Icons.shuffle_rounded, color: Sami3aColors.gold),
            tooltip: 'Verset suivant',
            onPressed: _nextTarget,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  children: [
                    Text(
                      'VERSET ${_targetIdx + 1} / ${_targets.length}',
                      style: const TextStyle(
                        color: Sami3aColors.shazamCyan,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 14),
                    GlassCard(
                      margin: EdgeInsets.zero,
                      isHighlighted: true,
                      highlightColor: Sami3aColors.shazamBlueBright,
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        children: [
                          // Word-by-word colored Arabic display when evaluated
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
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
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
                                        height: 1.5,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            )
                          else
                            Text(
                              target['ar']!,
                              textDirection: TextDirection.rtl,
                              textAlign: TextAlign.center,
                              style: Sami3aTypography.quran(
                                fontSize: 34,
                                color: Sami3aColors.goldSoft,
                                fontWeight: FontWeight.bold,
                                height: 1.8,
                              ),
                            ),
                          const SizedBox(height: 14),
                          Text(
                            target['ph']!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Sami3aColors.shazamCyan,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            target['fr']!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 13.5,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            onPressed: () => playTextToSpeech(target['ar']!, _audioPlayer),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Sami3aColors.shazamCyan,
                              side: BorderSide(
                                  color: Sami3aColors.shazamCyan.withValues(alpha: 0.4)),
                            ),
                            icon: const Icon(Icons.volume_up_rounded, size: 20),
                            label: const Text('Écouter le modèle'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (eval != null)
                      GlassCard(
                        margin: EdgeInsets.zero,
                        isHighlighted: eval.isPerfect,
                        highlightColor: eval.isPerfect ? Sami3aColors.emerald : Sami3aColors.gold,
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
                                      ? 'Excellente récitation · ${eval.accuracyPercent}%'
                                      : 'Précision : ${eval.accuracyPercent}% — continuez !',
                                  style: TextStyle(
                                    color: eval.isPerfect
                                        ? Sami3aColors.emerald
                                        : Sami3aColors.gold,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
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
                        style: const TextStyle(color: Colors.white60, fontSize: 14.5),
                      ),
                    if (_recognized.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text('Transcription détectée :',
                          style: TextStyle(color: Colors.white38, fontSize: 12)),
                      const SizedBox(height: 4),
                      Text(
                        _recognized,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: GestureDetector(
                onTap: _toggle,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 84,
                  height: 84,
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
                    size: 40,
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
