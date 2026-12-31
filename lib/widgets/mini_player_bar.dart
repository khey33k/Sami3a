import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../screens/audio_tab.dart';
import '../services/audio_player_controller.dart';
import '../theme/sami3a_theme.dart';

/// Persistent Shazam / Apple-Music-style floating Mini-Player docked right above
/// the bottom navigation bar whenever a Surah recitation is active.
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

        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              Navigator.push(
                context,
                PageRouteBuilder(
                  pageBuilder: (_, _, _) => FullPlayerScreen(
                    reciter: reciter,
                    moshaf: ctrl.moshaf,
                    surahs: ctrl.surahs,
                    initialIndex: ctrl.currentIndex,
                  ),
                  transitionsBuilder: (_, anim, _, child) {
                    final slide = Tween<Offset>(
                      begin: const Offset(0, 0.2),
                      end: Offset.zero,
                    ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic));
                    return FadeTransition(
                      opacity: anim,
                      child: SlideTransition(position: slide, child: child),
                    );
                  },
                ),
              );
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        const Color(0xFF0E2554).withValues(alpha: 0.92),
                        const Color(0xFF09152E).withValues(alpha: 0.94),
                      ],
                    ),
                    border: Border.all(
                      color: Sami3aColors.shazamBlueBright.withValues(alpha: 0.35),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Sami3aColors.shazamBlue.withValues(alpha: 0.28),
                        blurRadius: 20,
                        offset: const Offset(0, 6),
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
                            // Glowing Mini Artwork Tile
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(13),
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Sami3aColors.shazamBlueBright,
                                    Sami3aColors.shazamBlueDeep,
                                  ],
                                ),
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
                                          level: ctrl.isPlaying ? 0.85 : 0.15,
                                          active: ctrl.isPlaying,
                                          phase: _pulseController.value,
                                          barCount: 5,
                                          color: Colors.white,
                                        ),
                                      ),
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
                                        style: Sami3aTypography.quran(
                                          fontSize: 14,
                                          color: Sami3aColors.goldSoft,
                                          height: 1.15,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    '${reciter.name} · ${_fmt(ctrl.position)}${ctrl.duration > Duration.zero ? ' / ${_fmt(ctrl.duration)}' : ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Sami3aColors.shazamCyan,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Quick Controls: Play/Pause · Next · Close
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: ctrl.isPlaying ? 'Pause' : 'Lire',
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                ctrl.togglePlayPause();
                              },
                              icon: Icon(
                                ctrl.isPlaying
                                    ? Icons.pause_circle_filled_rounded
                                    : Icons.play_circle_filled_rounded,
                                color: Colors.white,
                                size: 32,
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
                                  Icons.skip_next_rounded,
                                  color: Colors.white70,
                                  size: 24,
                                ),
                              ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Fermer le mini lecteur',
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                ctrl.stopAndDismiss();
                              },
                              icon: const Icon(
                                Icons.close_rounded,
                                color: Colors.white38,
                                size: 20,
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
        );
      },
    );
  }
}
