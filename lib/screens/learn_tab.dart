import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/academy_data.dart';
import '../services/audio_player_controller.dart';
import '../services/quran_repository.dart';
import '../services/tts_helper.dart';
import '../theme/sami3a_theme.dart';
import 'academy/blind_recite_screen.dart';
import 'academy/coach_screen.dart';
import 'academy/hifz_screen.dart';
import 'academy/tajwid_and_flashcards_screens.dart';
import 'replay_stats_screen.dart';

export 'academy/blind_recite_screen.dart';
export 'academy/coach_screen.dart';
export 'academy/hifz_screen.dart';
export 'academy/tajwid_and_flashcards_screens.dart';

// ============================================================
// ONGLET APPRENDRE — ACADÉMIE GAMIFIÉE (XP · HIFZ · TAJWID · QUIZ)
// ============================================================
class LearnTab extends StatelessWidget {
  const LearnTab({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = QuranRepository.instance;
    final audioCtrl = AudioPlayerController.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([repo, audioCtrl]),
      builder: (context, _) {
        final stats = repo.academyStats;
        final bottomPad = audioCtrl.hasTrack ? 210.0 : 112.0;
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            bottom: false,
            child: ListView(
              padding: EdgeInsets.only(bottom: bottomPad),
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                  child: Row(
                    children: [
                      const Expanded(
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
                              'Hifz, Tajwid, Coach IA, Flashcards & Quiz',
                              style: TextStyle(color: Sami3aColors.textMuted, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      AppleTapScale(
                        pressedScale: 0.94,
                        haptic: true,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const Sami3aReplayScreen()),
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            color: Sami3aColors.shazamBlue.withValues(alpha: 0.18),
                            border: Border.all(
                                color: Sami3aColors.shazamBlueBright.withValues(alpha: 0.45)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.auto_graph_rounded,
                                  color: Sami3aColors.shazamCyan, size: 15),
                              SizedBox(width: 4),
                              Text(
                                'Replay',
                                style: TextStyle(
                                  color: Sami3aColors.shazamCyan,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          color: Sami3aColors.gold.withValues(alpha: 0.16),
                          border: Border.all(color: Sami3aColors.gold.withValues(alpha: 0.45)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('🔥 ', style: TextStyle(fontSize: 13)),
                            Text(
                              '${stats.dailyStreak} j',
                              style: const TextStyle(
                                color: Sami3aColors.goldSoft,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Gamified XP & Rank Dashboard Card
                GlassCard(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  isHighlighted: true,
                  highlightColor: Sami3aColors.shazamBlueBright,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [Sami3aColors.gold, Color(0xFFB37400)],
                              ),
                            ),
                            child: Center(
                              child: Text(
                                'N${stats.level}',
                                style: const TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  stats.rankTitleFr,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(
                                  '${stats.xp} XP · encore ${stats.xpToNextLevel} XP pour Niv. ${stats.level + 1}',
                                  style: const TextStyle(
                                    color: Sami3aColors.shazamCyan,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: stats.levelProgress,
                        minHeight: 7,
                        backgroundColor: Colors.white12,
                        color: Sami3aColors.gold,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _StatPill(
                            value: '${stats.memorizedAyahs.length}',
                            label: 'Versets Hifz',
                            color: Sami3aColors.emerald,
                          ),
                          _StatPill(
                            value: '${stats.masteredLetters.length}/28',
                            label: 'Lettres',
                            color: Sami3aColors.shazamCyan,
                          ),
                          _StatPill(
                            value: '${stats.completedLessons.length}/6',
                            label: 'Modules',
                            color: Sami3aColors.gold,
                          ),
                          _StatPill(
                            value: '${stats.accuracyPercent}%',
                            label: 'Précision',
                            color: Colors.purpleAccent,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // 2 Spotlight AI / Hifz Studios side-by-side
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: _SpotlightCard(
                          title: 'Coach IA',
                          subtitle: 'Coran complet\nMot par mot',
                          icon: Icons.auto_awesome_rounded,
                          colors: const [Sami3aColors.shazamBlue, Sami3aColors.shazamBlueDeep],
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const CorrectionScreen()),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _SpotlightCard(
                          title: 'Atelier Hifz',
                          subtitle: 'Boucle Qari &\nMasquage 3 étapes',
                          icon: Icons.psychology_alt_rounded,
                          colors: const [Color(0xFF009E7A), Color(0xFF00554B)],
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const HifzStudioScreen()),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Feature #2: Tarteel-style "Réciter sans regarder" Blind Vocal Hifz Banner
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: AppleTapScale(
                    pressedScale: 0.97,
                    haptic: true,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const BlindReciteScreen()),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF5A2EE6), Color(0xFF1E135C), Color(0xFF082D4F)],
                        ),
                        border: Border.all(
                            color: Sami3aColors.shazamCyan.withValues(alpha: 0.42)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF5A2EE6).withValues(alpha: 0.30),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(15),
                              color: Colors.white.withValues(alpha: 0.16),
                            ),
                            child: const Icon(
                              Icons.visibility_off_rounded,
                              color: Sami3aColors.shazamCyan,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(7),
                                        color: Sami3aColors.emerald.withValues(alpha: 0.24),
                                      ),
                                      child: const Text(
                                        'FAÇON TARTEEL · VOCAL',
                                        style: TextStyle(
                                          color: Sami3aColors.emerald,
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0.7,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                const Text(
                                  'Réciter sans regarder',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Mots masqués révélés automatiquement à votre voix + alerte hésitation',
                                  style: TextStyle(
                                    color: Color(0xCCFFFFFF),
                                    fontSize: 11.5,
                                    height: 1.25,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.chevron_right_rounded, color: Colors.white70),
                        ],
                      ),
                    ),
                  ),
                ),

                const _SectionHeader('FONDAMENTAUX & MÉMORISATION'),
                _LessonTile(
                  icon: Icons.grid_view_rounded,
                  color: Sami3aColors.shazamCyan,
                  title: "L'Alphabet Arabe (28 lettres)",
                  subtitle: '${stats.masteredLetters.length}/28 maîtrisées · Audio & exemples coraniques',
                  completed: stats.completedLessons.contains('alphabet'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AlphabetLessonScreen()),
                  ),
                ),
                _LessonTile(
                  icon: Icons.style_rounded,
                  color: Sami3aColors.gold,
                  title: 'Cartes Flash 3D · Révision espacée',
                  subtitle: '24 mots fréquents du Coran · Alphabet · Harakats',
                  completed: stats.completedLessons.contains('flashcards'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const FlashcardsScreen()),
                  ),
                ),
                _LessonTile(
                  icon: Icons.water_drop_rounded,
                  color: Sami3aColors.shazamBlueBright,
                  title: 'Harakats & Atelier Syllabes',
                  subtitle: 'Fatha, Kasra, Damma, Tanwin + générateur audio interactif',
                  completed: stats.completedLessons.contains('harakats'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const HarakatLessonScreen()),
                  ),
                ),

                const _SectionHeader('TAJWID, FORMES & ARTICULATION'),
                _LessonTile(
                  icon: Icons.palette_rounded,
                  color: Sami3aColors.emerald,
                  title: 'Règles de Tajwid (Code couleur)',
                  subtitle: 'Ghunna · Qalqalah · Idgham · Ikhfa · Iqlab · Izhar · Madd',
                  completed: stats.completedLessons.contains('tajwid'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const TajwidLessonScreen()),
                  ),
                ),
                _LessonTile(
                  icon: Icons.link_rounded,
                  color: Colors.orangeAccent,
                  title: 'Formes des lettres',
                  subtitle: 'Initiale · Médiane · Finale · Isolée avec mots du Coran',
                  completed: stats.completedLessons.contains('forms'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LetterFormsScreen()),
                  ),
                ),
                _LessonTile(
                  icon: Icons.merge_type_rounded,
                  color: Colors.tealAccent,
                  title: 'Liaisons (Wasla)',
                  subtitle: 'Lam solaire/lunaire · Hamza de liaison · 6 non-liantes',
                  completed: stats.completedLessons.contains('wasla'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const WaslaLessonScreen()),
                  ),
                ),
                _LessonTile(
                  icon: Icons.record_voice_over_rounded,
                  color: Sami3aColors.coral,
                  title: 'Makhraj — Organes vocaux',
                  subtitle: "Lieu d'articulation · Touchez chaque lettre pour l'écouter",
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const MakhrajScreen()),
                  ),
                ),

                const _SectionHeader('ARÈNE DES QUIZ (+XP & COMBOS)'),
                _LessonTile(
                  icon: Icons.hearing_rounded,
                  color: Sami3aColors.shazamBlueBright,
                  title: 'Quiz Audio — Écoute & Trouve',
                  subtitle: 'Entraînez votre oreille à reconnaître chaque son arabe',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AudioLetterQuizScreen()),
                  ),
                ),
                _LessonTile(
                  icon: Icons.quiz_rounded,
                  color: Colors.purpleAccent,
                  title: 'Quiz — Lettre → Nom',
                  subtitle: 'Reconnais la lettre affichée + audio',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LetterQuizScreen()),
                  ),
                ),
                _LessonTile(
                  icon: Icons.text_fields_rounded,
                  color: Sami3aColors.emerald,
                  title: 'Quiz — Nom → Lettre',
                  subtitle: 'Retrouve la lettre arabe à partir de son nom',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const NameToLetterQuizScreen()),
                  ),
                ),
                _LessonTile(
                  icon: Icons.auto_fix_high_rounded,
                  color: Colors.indigoAccent,
                  title: 'Quiz — Harakats',
                  subtitle: 'Identifie chaque signe diacritique sur la lettre',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const HarakatQuizScreen()),
                  ),
                ),
                _LessonTile(
                  icon: Icons.flash_on_rounded,
                  color: Sami3aColors.gold,
                  title: 'Quiz Maître — Ultime',
                  subtitle: 'Lettres + Harakats + Formes + Tajwid + Vocabulaire Coran',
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

class _SpotlightCard extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  final List<Color> colors;
  final VoidCallback onTap;

  const _SpotlightCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppleTapScale(
      onTap: onTap,
      pressedScale: 0.96,
      haptic: true,
      child: Container(
        height: 128,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
          boxShadow: [
            BoxShadow(
              color: colors.first.withValues(alpha: 0.32),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.white.withValues(alpha: 0.2),
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xD9FFFFFF),
                    fontSize: 11.5,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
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
            style: TextStyle(color: color, fontSize: 16.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 10.5)),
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
            letterSpacing: 1.5,
            fontSize: 11,
          ),
        ),
      );
}

class _LessonTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final bool completed;
  final VoidCallback onTap;

  const _LessonTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.completed = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GlassCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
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
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      if (completed) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.check_circle_rounded,
                            color: Sami3aColors.emerald, size: 16),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Sami3aColors.textMuted, fontSize: 12),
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
// LEÇON ALPHABET — AMIRI + AUDIO + SUIVI DE MAÎTRISE (X/28)
// ============================================================
class AlphabetLessonScreen extends StatefulWidget {
  const AlphabetLessonScreen({super.key});
  @override
  State<AlphabetLessonScreen> createState() => _AlphabetLessonScreenState();
}

class _AlphabetLessonScreenState extends State<AlphabetLessonScreen> {
  int? _selected;
  final AudioPlayer _audioPlayer = AudioPlayer();
  final QuranRepository _repo = QuranRepository.instance;

  @override
  void initState() {
    super.initState();
    _repo.addListener(_onUpdate);
    _repo.markLessonCompleted('alphabet');
  }

  void _onUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _repo.removeListener(_onUpdate);
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mastered = _repo.academyStats.masteredLetters;
    return Scaffold(
      backgroundColor: Sami3aColors.bgDeep,
      appBar: AppBar(
        title: const Text("L'Alphabet Arabe"),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '${mastered.length}/28 ✓',
                style: const TextStyle(
                  color: Sami3aColors.emerald,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: LinearProgressIndicator(
                value: mastered.length / kLetters.length,
                color: Sami3aColors.emerald,
                backgroundColor: Colors.white12,
                minHeight: 5,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(12),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  childAspectRatio: 0.98,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: kLetters.length,
                itemBuilder: (ctx, i) {
                  final l = kLetters[i];
                  final sel = _selected == i;
                  final isMastered = mastered.contains(l.letter);
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selected = _selected == i ? null : i);
                      playTextToSpeech(l.letter, _audioPlayer);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: sel
                            ? Sami3aColors.shazamBlue.withValues(alpha: 0.3)
                            : (isMastered
                                ? Sami3aColors.emerald.withValues(alpha: 0.12)
                                : Colors.white.withValues(alpha: 0.05)),
                        border: Border.all(
                          color: sel
                              ? Sami3aColors.shazamBlueBright
                              : (isMastered
                                  ? Sami3aColors.emerald.withValues(alpha: 0.5)
                                  : Colors.white.withValues(alpha: 0.14)),
                          width: sel ? 2 : 1,
                        ),
                      ),
                      child: Stack(
                        children: [
                          if (isMastered)
                            const Positioned(
                              right: 5,
                              top: 5,
                              child: Icon(Icons.check_circle,
                                  color: Sami3aColors.emerald, size: 13),
                            ),
                          Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  l.letter,
                                  style: Sami3aTypography.quran(
                                    fontSize: 30,
                                    color: sel ? Sami3aColors.goldSoft : Colors.white,
                                    fontWeight: FontWeight.bold,
                                    height: 1.3,
                                  ),
                                ),
                                Text(
                                  l.name,
                                  style: const TextStyle(fontSize: 10, color: Colors.white60),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            if (_selected != null)
              _LetterDetail(
                letter: kLetters[_selected!],
                isMastered: mastered.contains(kLetters[_selected!].letter),
                onToggleMastered: () =>
                    _repo.toggleMasteredLetter(kLetters[_selected!].letter),
                onSpeakExample: () =>
                    playTextToSpeech(kLetters[_selected!].quranExample, _audioPlayer),
              ),
          ],
        ),
      ),
    );
  }
}

class _LetterDetail extends StatelessWidget {
  final ArabicLetter letter;
  final bool isMastered;
  final VoidCallback onToggleMastered;
  final VoidCallback onSpeakExample;

  const _LetterDetail({
    required this.letter,
    required this.isMastered,
    required this.onToggleMastered,
    required this.onSpeakExample,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      isHighlighted: true,
      highlightColor: isMastered ? Sami3aColors.emerald : Sami3aColors.shazamBlueBright,
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                letter.letter,
                style: Sami3aTypography.quran(
                  fontSize: 44,
                  color: Sami3aColors.gold,
                  fontWeight: FontWeight.bold,
                  height: 1.2,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${letter.name} (${letter.transliteration})',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      letter.makhraj,
                      style: const TextStyle(color: Sami3aColors.shazamCyan, fontSize: 12),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: onToggleMastered,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isMastered
                      ? Sami3aColors.emerald
                      : Colors.white.withValues(alpha: 0.12),
                  foregroundColor: isMastered ? Colors.black : Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                icon: Icon(
                  isMastered ? Icons.check_circle_rounded : Icons.check_circle_outline,
                  size: 16,
                ),
                label: Text(isMastered ? 'Maîtrisée' : 'Valider',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('🔊 ${letter.pronunciation}',
              style: const TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: onSpeakExample,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Sami3aColors.gold.withValues(alpha: 0.1),
              ),
              child: Row(
                children: [
                  const Icon(Icons.volume_up_rounded, color: Sami3aColors.gold, size: 17),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      letter.quranExampleMeaning,
                      style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                    ),
                  ),
                  Text(
                    letter.quranExample,
                    textDirection: TextDirection.rtl,
                    style: Sami3aTypography.quran(
                      fontSize: 22,
                      color: Sami3aColors.goldSoft,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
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
              style: Sami3aTypography.quran(
                  fontSize: 22, color: Colors.white, fontWeight: FontWeight.bold, height: 1.3)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 9.5, color: Colors.white38)),
        ],
      );
}

// ============================================================
// HARAKATS + ATELIER SYLLABES INTERACTIF (FATHA/KASRA/DAMMA/MADD)
// ============================================================
class HarakatLessonScreen extends StatefulWidget {
  const HarakatLessonScreen({super.key});
  @override
  State<HarakatLessonScreen> createState() => _HarakatLessonScreenState();
}

class _HarakatLessonScreenState extends State<HarakatLessonScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  int _tab = 0; // 0 = Cours Harakats, 1 = Atelier Syllabes
  int _page = 0;

  // Interactive Syllable Lab state
  int _labLetterIdx = 1; // Ba by default
  int _labHarakatIdx = 0; // Fatha by default
  bool _labLongVowel = false;

  @override
  void initState() {
    super.initState();
    QuranRepository.instance.markLessonCompleted('harakats');
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  String _composeSyllable(ArabicLetter l, Harakat h, bool longVowel) {
    final base = '${l.letter}${h.sign}';
    if (!longVowel) return base;
    if (h.name == 'Fatha') return '${l.letter}َا';
    if (h.name == 'Kasra') return '${l.letter}ِي';
    if (h.name == 'Damma') return '${l.letter}ُو';
    return base;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Sami3aColors.bgDeep,
      appBar: AppBar(title: const Text('Harakats & Syllabes')),
      body: SafeArea(
        child: Column(
          children: [
            // Mode Switcher: Cours vs Atelier Syllabes
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Cours (8 signes)')),
                      selected: _tab == 0,
                      onSelected: (_) => setState(() => _tab = 0),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Atelier Syllabes 🔊')),
                      selected: _tab == 1,
                      onSelected: (_) => setState(() => _tab = 1),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _tab == 0 ? _buildCourseView() : _buildSyllableLabView(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCourseView() {
    final h = kHarakats[_page];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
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
                GestureDetector(
                  onTap: () => playTextToSpeech(h.onLetter, _audioPlayer),
                  child: Container(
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
                      child: Text(
                        h.onLetter,
                        style: Sami3aTypography.quran(
                          fontSize: 60,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(h.name,
                    style: const TextStyle(
                        fontSize: 28, color: Sami3aColors.gold, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: Sami3aColors.shazamBlue.withValues(alpha: 0.18),
                  ),
                  child: Text('Son : "${h.soundHint}" · Signe ${h.sign}',
                      style: const TextStyle(
                          fontSize: 14,
                          color: Sami3aColors.shazamCyan,
                          fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 18),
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
                  onTap: () => playTextToSpeech(h.example, _audioPlayer),
                  child: Column(
                    children: [
                      const Text('EXEMPLE CORANIQUE (TOUCHER POUR ÉCOUTER)',
                          style: TextStyle(
                              color: Sami3aColors.gold,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2)),
                      const SizedBox(height: 8),
                      Text(
                        h.example,
                        textDirection: TextDirection.rtl,
                        style: Sami3aTypography.quran(
                            fontSize: 40, color: Colors.white, fontWeight: FontWeight.bold, height: 1.4),
                      ),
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
    );
  }

  Widget _buildSyllableLabView() {
    final letter = kLetters[_labLetterIdx];
    final harakat = kHarakats[_labHarakatIdx];
    final canLengthen =
        harakat.name == 'Fatha' || harakat.name == 'Kasra' || harakat.name == 'Damma';
    final composed = _composeSyllable(letter, harakat, canLengthen && _labLongVowel);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          const Text(
            'Combinez n\'importe quelle lettre avec une voyelle courte ou longue (Madd) pour l\'entendre !',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white60, fontSize: 13),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () => playTextToSpeech(composed, _audioPlayer),
            child: GlassCard(
              margin: EdgeInsets.zero,
              isHighlighted: true,
              highlightColor: Sami3aColors.shazamBlueBright,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
              child: Column(
                children: [
                  Text(
                    composed,
                    textDirection: TextDirection.rtl,
                    style: Sami3aTypography.quran(
                      fontSize: 76,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${letter.name} + ${harakat.name}${canLengthen && _labLongVowel ? ' (Voyelle longue · 2 temps)' : ''}',
                    style: const TextStyle(
                      color: Sami3aColors.goldSoft,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.volume_up_rounded, color: Sami3aColors.shazamCyan, size: 18),
                      SizedBox(width: 6),
                      Text('Toucher pour écouter',
                          style: TextStyle(color: Sami3aColors.shazamCyan, fontSize: 12.5)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (canLengthen)
            SwitchListTile(
              title: const Text('Voyelle longue (Madd : ا / و / ي)',
                  style: TextStyle(color: Colors.white, fontSize: 14)),
              value: _labLongVowel,
              activeThumbColor: Sami3aColors.gold,
              onChanged: (v) {
                setState(() => _labLongVowel = v);
                playTextToSpeech(_composeSyllable(letter, harakat, v), _audioPlayer);
              },
            ),
          const SizedBox(height: 8),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text('CHOISIR LE SIGNE (HARAKAT)',
                style: TextStyle(
                    color: Sami3aColors.gold,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.3)),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(kHarakats.length, (i) {
              final h = kHarakats[i];
              return ChoiceChip(
                label: Text('${h.name} (${h.soundHint})'),
                selected: _labHarakatIdx == i,
                onSelected: (_) {
                  setState(() => _labHarakatIdx = i);
                  final s = _composeSyllable(
                      letter,
                      h,
                      _labLongVowel &&
                          (h.name == 'Fatha' || h.name == 'Kasra' || h.name == 'Damma'));
                  playTextToSpeech(s, _audioPlayer);
                },
              );
            }),
          ),
          const SizedBox(height: 16),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text('CHOISIR LA LETTRE',
                style: TextStyle(
                    color: Sami3aColors.shazamCyan,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.3)),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: List.generate(kLetters.length, (i) {
              final l = kLetters[i];
              final sel = _labLetterIdx == i;
              return GestureDetector(
                onTap: () {
                  setState(() => _labLetterIdx = i);
                  playTextToSpeech(
                      _composeSyllable(l, harakat, canLengthen && _labLongVowel), _audioPlayer);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: sel
                        ? Sami3aColors.shazamBlue
                        : Colors.white.withValues(alpha: 0.06),
                    border: Border.all(
                      color: sel ? Sami3aColors.shazamBlueBright : Colors.white12,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      l.letter,
                      style: Sami3aTypography.quran(
                        fontSize: 22,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// FORMES DES LETTRES — AMIRI + AUDIO + EXEMPLES CORANIQUES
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
                        style: Sami3aTypography.quran(
                          fontSize: 24,
                          color: _sel == i ? Sami3aColors.goldSoft : Colors.white70,
                          fontWeight: FontWeight.bold,
                          height: 1.2,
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
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        _FormsCard('Isolée\nمعزولة', l.isolated, Sami3aColors.shazamCyan),
                        _FormsCard('Initiale\nأول', l.initial, Sami3aColors.emerald),
                        _FormsCard('Médiane\nوسط', l.medial, Colors.orangeAccent),
                        _FormsCard('Finale\nآخر', l.final_, Colors.purpleAccent),
                      ],
                    ),
                    const SizedBox(height: 16),
                    GlassCard(
                      margin: EdgeInsets.zero,
                      isHighlighted: true,
                      highlightColor: Sami3aColors.gold,
                      onTap: () => playTextToSpeech(l.quranExample, _audioPlayer),
                      child: Row(
                        children: [
                          const Icon(Icons.volume_up_rounded, color: Sami3aColors.gold),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('MOT CORANIQUE',
                                    style: TextStyle(
                                        color: Sami3aColors.gold,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.2)),
                                Text(l.quranExampleMeaning,
                                    style: const TextStyle(color: Colors.white70, fontSize: 13.5)),
                              ],
                            ),
                          ),
                          Text(
                            l.quranExample,
                            textDirection: TextDirection.rtl,
                            style: Sami3aTypography.quran(
                                fontSize: 30, color: Colors.white, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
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
                          const SizedBox(height: 10),
                          Text('🔊 ${l.pronunciation}',
                              style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.5)),
                          const SizedBox(height: 6),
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
                  style: Sami3aTypography.quran(
                      fontSize: 28, color: Colors.white, fontWeight: FontWeight.bold, height: 1.3)),
              const SizedBox(height: 4),
              Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 9.5, color: color)),
            ],
          ),
        ),
      );
}

// ============================================================
// LEÇON WASLA & MAKHRAJ (AVEC AUDIO PAR LETTRE)
// ============================================================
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
                              style: Sami3aTypography.quran(
                                  fontSize: 30,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  height: 1.7)),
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

class MakhrajScreen extends StatefulWidget {
  const MakhrajScreen({super.key});
  @override
  State<MakhrajScreen> createState() => _MakhrajScreenState();
}

class _MakhrajScreenState extends State<MakhrajScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  int? _open = 0;

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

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
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                "Le Makhraj (مخرج) est le point d'articulation de chaque lettre. Touchez n'importe quelle lettre pour l'écouter.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60, fontSize: 13.5, height: 1.6),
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
                                      color: g.color, fontSize: 15.5, fontWeight: FontWeight.bold)),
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
                                    .map((l) => GestureDetector(
                                          onTap: () {
                                            HapticFeedback.selectionClick();
                                            playTextToSpeech(l, _audioPlayer);
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 13, vertical: 6),
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(12),
                                              color: g.color.withValues(alpha: 0.16),
                                              border: Border.all(
                                                  color: g.color.withValues(alpha: 0.5)),
                                            ),
                                            child: Text(
                                              l,
                                              style: Sami3aTypography.quran(
                                                fontSize: 24,
                                                color: g.color,
                                                fontWeight: FontWeight.bold,
                                                height: 1.3,
                                              ),
                                            ),
                                          ),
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
// QUIZ 1 — LETTRE → NOM
// ============================================================
class LetterQuizScreen extends StatefulWidget {
  const LetterQuizScreen({super.key});
  @override
  State<LetterQuizScreen> createState() => _LetterQuizScreenState();
}

class _LetterQuizScreenState extends State<LetterQuizScreen> {
  final _rng = Random();
  final AudioPlayer _audioPlayer = AudioPlayer();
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

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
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
                        style: TextStyle(color: Colors.white54, fontSize: 15.5)),
                    const SizedBox(height: 16),
                    GestureDetector(
                      onTap: () => playTextToSpeech(correct.letter, _audioPlayer),
                      child: Container(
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
                            color: Sami3aColors.shazamBlueBright.withValues(alpha: 0.6),
                            width: 2,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            correct.letter,
                            style: Sami3aTypography.quran(
                              fontSize: 64,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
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
                          ? '✅ ${correct.name} (+10 XP)'
                          : '❌ C\'était : ${correct.name}',
                      style: TextStyle(
                        color: _options[_chosen!].letter == correct.letter
                            ? Sami3aColors.emerald
                            : Sami3aColors.coral,
                        fontSize: 17,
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
                      childAspectRatio: 2.0,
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
                              child: Text(
                                _options[i].letter,
                                style: Sami3aTypography.quran(
                                  fontSize: 42,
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
                          ? '✅ Bravo ! (+10 XP)'
                          : '❌ C\'était : ${correct.letter} (${correct.name})',
                      style: TextStyle(
                        color: _options[_chosen!].letter == correct.letter
                            ? Sami3aColors.emerald
                            : Sami3aColors.coral,
                        fontSize: 19,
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

// ============================================================
// QUIZ 3 — HARAKATS
// ============================================================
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
    final isRight = _options[i].name == _deck[_idx].name;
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
                        child: Text(
                          correct.onLetter,
                          style: Sami3aTypography.quran(
                              fontSize: 58, color: Colors.white, fontWeight: FontWeight.bold, height: 1.3),
                        ),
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
                          ? '✅ ${correct.name} ! (+10 XP)'
                          : '❌ C\'était : ${correct.name}',
                      style: TextStyle(
                        color: _options[_chosen!].name == correct.name
                            ? Sami3aColors.emerald
                            : Sami3aColors.coral,
                        fontSize: 19,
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

// ============================================================
// QUIZ MAÎTRE — ULTIME (LETTRES + HARAKATS + FORMES + TAJWID + VOCABULAIRE CORAN)
// ============================================================
enum _QType { letterToName, nameToLetter, harakatToName, formQuestion, tajwidRule, quranVocab }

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
          displayBig: c.name,
          prompt: 'Quelle est la forme ${formNames[fi]} de cette lettre ?',
          correct: correct,
          options: opts,
          badge: 'Forme',
          bigOptions: true,
        );
      case _QType.tajwidRule:
        final deck = [...kTajwidRules]..shuffle(_rng);
        final c = deck.first;
        final opts = ([...kTajwidRules]..shuffle(_rng))
            .where((r) => r.id != c.id)
            .take(3)
            .map((r) => r.title)
            .toList()
          ..add(c.title);
        opts.shuffle(_rng);
        return _QuizQuestion(
          displayBig: c.fullExample,
          prompt: 'Quelle règle de Tajwid s\'applique ici (${c.surahRef}) ?',
          correct: c.title,
          options: opts,
          badge: 'Tajwid',
          isArabicPrompt: true,
        );
      case _QType.quranVocab:
        final deck = [...kQuranVocab]..shuffle(_rng);
        final c = deck.first;
        final opts = ([...kQuranVocab]..shuffle(_rng))
            .where((v) => v.arabic != c.arabic)
            .take(3)
            .map((v) => v.french)
            .toList()
          ..add(c.french);
        opts.shuffle(_rng);
        return _QuizQuestion(
          displayBig: c.arabic,
          prompt: 'Que signifie ce mot coranique (${c.transliteration}) ?',
          correct: c.french,
          options: opts,
          badge: 'Vocabulaire Coran',
          isArabicPrompt: true,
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
        title: const Text('Quiz Maître · Ultime'),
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
                    Text(_q.prompt,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white60, fontSize: 15)),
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
                        style: _q.isArabicPrompt || !_q.bigOptions
                            ? Sami3aTypography.quran(
                                fontSize: _q.isArabicPrompt ? 38 : 54,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                height: 1.5,
                              )
                            : const TextStyle(
                                fontSize: 26,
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
                        childAspectRatio: 2.0,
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
                                    style: Sami3aTypography.quran(
                                        fontSize: 32,
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        height: 1.3)),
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
                            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              color: bg,
                              border: Border.all(color: bc, width: 1.8),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(_q.options[i],
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.bold)),
                                ),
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
                      Text('🔥 Combo ×$_streak ! (+15 XP)',
                          style: const TextStyle(
                              color: Colors.orangeAccent,
                              fontSize: 15,
                              fontWeight: FontWeight.bold)),
                    Text(
                      _q.options[_chosen!] == _q.correct
                          ? '✅ Excellent !'
                          : '❌ Réponse : ${_q.correct}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _q.options[_chosen!] == _q.correct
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
  final String displayBig, prompt, correct, badge;
  final List<String> options;
  final bool bigOptions;
  final bool isArabicPrompt;
  const _QuizQuestion({
    required this.displayBig,
    required this.prompt,
    required this.correct,
    required this.options,
    required this.badge,
    this.bigOptions = false,
    this.isArabicPrompt = false,
  });
}
