import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../screens/audio_tab.dart';
import '../services/audio_player_controller.dart';
import '../theme/sami3a_theme.dart';
import 'reciter_avatar.dart';

/// Persistent Apple-Music-style Floating Mini-Player + Live Current Verse Ribbon
/// docked right above the bottom navigation bar across all tabs.
class MiniPlayerBar extends StatefulWidget {
  const MiniPlayerBar({super.key});

  @override
  State<MiniPlayerBar> createState() => _MiniPlayerBarState();
}

class _MiniPlayerBarState extends State<MiniPlayerBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  String _fmt(Duration d) {
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return d.inHours > 0 ? '${d.inHours}:$mins:$secs' : '$mins:$secs';
  }

  void _openFullPlayer({bool openLyrics = false}) {
    final ctrl = AudioPlayerController.instance;
    final reciter = ctrl.reciter;
    if (!ctrl.hasTrack || reciter == null) return;
    HapticFeedback.selectionClick();
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, _, _) => FullPlayerScreen(
          reciter: reciter,
          moshaf: ctrl.moshaf,
          surahs: ctrl.surahs,
          initialIndex: ctrl.currentIndex,
          initialShowLyrics: openLyrics,
        ),
        transitionsBuilder: (_, anim, _, child) {
          final slide = Tween<Offset>(
            begin: const Offset(0, 0.22),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic));
          return FadeTransition(
            opacity: anim,
            child: SlideTransition(position: slide, child: child),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = AudioPlayerController.instance;

    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final surah = ctrl.currentSurah;
        final reciter = ctrl.reciter;
        if (!ctrl.hasTrack || surah == null || reciter == null) {
          return const SizedBox.shrink();
        }

        final verse = ctrl.currentVerseData;
        final activeWord = ctrl.activeWordIndex;
        final totalVerses = ctrl.verses.length;

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ============================================================
              // LIVE CURRENT VERSE RIBBON (RIGHT ABOVE THE MINI-PLAYER)
              // Word-by-word glowing progression in AmiriQuran calligraphy!
              // ============================================================
              if (verse != null)
                GestureDetector(
                  onTap: () => _openFullPlayer(openLyrics: true),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            gradient: LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [
                                const Color(0xFF0C1E45).withValues(alpha: 0.90),
                                const Color(0xFF142B5E).withValues(alpha: 0.88),
                              ],
                            ),
                            border: Border.all(
                              color: Sami3aColors.gold.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            children: [
                              // Verse indicator badge
                              Container(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  color: Sami3aColors.gold.withValues(alpha: 0.18),
                                ),
                                child: Text(
                                  'v.${verse.ayahNumber}${totalVerses > 0 ? '/$totalVerses' : ''}',
                                  style: const TextStyle(
                                    color: Sami3aColors.goldSoft,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              // Live Word-by-Word Highlighted Arabic Verse
                              Expanded(
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 220),
                                  child: SingleChildScrollView(
                                    key: ValueKey('mini_v_${surah.number}_${verse.ayahNumber}'),
                                    scrollDirection: Axis.horizontal,
                                    reverse: true,
                                    child: Directionality(
                                      textDirection: TextDirection.rtl,
                                      child: RichText(
                                        maxLines: 1,
                                        text: TextSpan(
                                          children: List.generate(verse.words.length, (wi) {
                                            final isCurrent = wi == activeWord;
                                            final isSpoken = wi < activeWord;
                                            return TextSpan(
                                              text: '${verse.words[wi]} ',
                                              style: Sami3aTypography.quran(
                                                fontSize: isCurrent ? 19.5 : 17.5,
                                                fontWeight: isCurrent
                                                    ? FontWeight.w700
                                                    : FontWeight.w400,
                                                height: 1.45,
                                                color: isCurrent
                                                    ? Sami3aColors.gold
                                                    : (isSpoken
                                                        ? Colors.white
                                                        : Colors.white.withValues(alpha: 0.45)),
                                              ),
                                            );
                                          }),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.format_quote_rounded,
                                color: Sami3aColors.shazamCyan,
                                size: 16,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

              // ============================================================
              // APPLE MUSIC FLOATING MINI-PLAYER BAR
              // ============================================================
              GestureDetector(
                onTap: () => _openFullPlayer(openLyrics: false),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            const Color(0xFF142548).withValues(alpha: 0.94),
                            const Color(0xFF0A1429).withValues(alpha: 0.96),
                          ],
                        ),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.45),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Thin live progress bar along the top edge
                          LinearProgressIndicator(
                            value: ctrl.isBuffering ? null : ctrl.progress,
                            minHeight: 2.5,
                            backgroundColor: Colors.white12,
                            color: Sami3aColors.shazamCyan,
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
                            child: Row(
                              children: [
                                // Apple Music Mini Cover Tile with Reciter Portrait
                                SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      ReciterAvatar(
                                        reciter: reciter,
                                        size: 44,
                                        borderRadius: BorderRadius.circular(12),
                                        shadows: [
                                          BoxShadow(
                                            color: surahPalette(surah.number)
                                                .first
                                                .withValues(alpha: 0.4),
                                            blurRadius: 10,
                                          ),
                                        ],
                                      ),
                                      if (ctrl.isBuffering || ctrl.isPlaying)
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(12),
                                          child: Container(
                                            color: Colors.black.withValues(
                                              alpha: ctrl.isBuffering ? 0.48 : 0.34,
                                            ),
                                            child: Center(
                                              child: ctrl.isBuffering
                                                  ? const SizedBox(
                                                      width: 18,
                                                      height: 18,
                                                      child: CircularProgressIndicator(
                                                        color: Colors.white,
                                                        strokeWidth: 2,
                                                      ),
                                                    )
                                                  : AnimatedBuilder(
                                                      animation: _pulseController,
                                                      builder: (_, _) => AudioEqualizerBars(
                                                        level: 0.85,
                                                        active: true,
                                                        phase: _pulseController.value,
                                                        barCount: 4,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 11),
                                // Surah + Reciter metadata
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              '${surah.number}. ${surah.englishName}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w800,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            surah.nameArabic,
                                            style: const TextStyle(
                                              fontFamily: Sami3aTypography.arabicUiFontFamily,
                                              fontSize: 14,
                                              color: Sami3aColors.goldSoft,
                                              height: 1.15,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 1),
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              reciter.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Colors.white60,
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            ' · ${_fmt(ctrl.position)}',
                                            style: const TextStyle(
                                              color: Sami3aColors.shazamCyan,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                // Controls: Play/Pause · Next · Close
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: ctrl.isPlaying ? 'Pause' : 'Lire',
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    ctrl.togglePlayPause();
                                  },
                                  icon: Icon(
                                    ctrl.isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    color: Colors.white,
                                    size: 30,
                                  ),
                                ),
                                if (ctrl.hasNext)
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    tooltip: 'Sourate suivante',
                                    onPressed: () {
                                      HapticFeedback.selectionClick();
                                      ctrl.next();
                                    },
                                    icon: const Icon(
                                      Icons.fast_forward_rounded,
                                      color: Colors.white70,
                                      size: 24,
                                    ),
                                  ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: 'Fermer',
                                  onPressed: () {
                                    HapticFeedback.lightImpact();
                                    ctrl.stopAndDismiss();
                                  },
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    color: Colors.white38,
                                    size: 19,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
