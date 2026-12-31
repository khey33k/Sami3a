import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../screens/audio_tab.dart';
import '../screens/driving_mode_screen.dart';
import '../services/audio_player_controller.dart';
import '../theme/sami3a_theme.dart';
import 'reciter_avatar.dart';

/// Persistent Apple-Music-style Floating Mini-Player + Live Current Verse Ribbon.
///
/// Performance-engineered for locked 60/120fps:
/// - Equalizer ticker ONLY runs while actively playing (0 idle GPU frames when paused/hidden)
/// - Progress bar & timestamp listen ONLY to `positionNotifier`
/// - Live Verse Ribbon listens ONLY to `activeWordNotifier` (rebuilds ~1-2x/sec, never 11x/sec)
/// - Wrapped in RepaintBoundary + AppleTapScale spring feedback + AppleSheetRoute presentation.
class MiniPlayerBar extends StatefulWidget {
  const MiniPlayerBar({super.key});

  @override
  State<MiniPlayerBar> createState() => _MiniPlayerBarState();
}

class _MiniPlayerBarState extends State<MiniPlayerBar>
    with SingleTickerProviderStateMixin {
  final AudioPlayerController _ctrl = AudioPlayerController.instance;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _ctrl.addListener(_syncTicker);
    _syncTicker();
  }

  void _syncTicker() {
    if (_ctrl.hasTrack && _ctrl.isPlaying) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat();
      }
    } else if (_pulseController.isAnimating) {
      _pulseController.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.removeListener(_syncTicker);
    _pulseController.dispose();
    super.dispose();
  }

  String _fmt(Duration d) {
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return d.inHours > 0 ? '${d.inHours}:$mins:$secs' : '$mins:$secs';
  }

  void _openRadioSleepTimerSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Sami3aColors.bgNavy,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Minuterie de sommeil · Radio 24h/24',
                style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              const Text(
                'Fondu progressif sur les 15 dernières secondes pour un endormissement paisible.',
                style: TextStyle(color: Sami3aColors.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 12),
              for (final mins in const [15, 30, 45, 60])
                ListTile(
                  leading: const Icon(Icons.bedtime_rounded, color: Sami3aColors.shazamCyan),
                  title: Text('$mins minutes', style: const TextStyle(color: Colors.white)),
                  trailing: const Text('Fondu 15s',
                      style: TextStyle(color: Colors.white38, fontSize: 11)),
                  onTap: () {
                    _ctrl.setSleepTimerMinutes(mins);
                    Navigator.pop(ctx);
                  },
                ),
              if (_ctrl.hasSleepTimer)
                ListTile(
                  leading: const Icon(Icons.close_rounded, color: Sami3aColors.coral),
                  title: const Text('Désactiver la minuterie',
                      style: TextStyle(color: Sami3aColors.coral)),
                  onTap: () {
                    _ctrl.cancelSleepTimer();
                    Navigator.pop(ctx);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _openFullPlayer({bool openLyrics = false}) {
    final reciter = _ctrl.reciter;
    if (!_ctrl.hasTrack || reciter == null) return;
    HapticFeedback.selectionClick();
    Navigator.push(
      context,
      AppleSheetRoute(
        builder: (_) => FullPlayerScreen(
          reciter: reciter,
          moshaf: _ctrl.moshaf,
          surahs: _ctrl.surahs,
          initialIndex: _ctrl.currentIndex,
          initialShowLyrics: openLyrics,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _ctrl,
      builder: (context, _) {
        if (!_ctrl.hasTrack) {
          return const SizedBox.shrink();
        }

        // Special Apple Music Live Radio Mini-Player bar!
        if (_ctrl.isLiveRadio) {
          final radio = _ctrl.activeRadio!;
          final linkedRec = _ctrl.reciter;
          return RepaintBoundary(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(10, 9, 6, 9),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color.lerp(const Color(0xFF142548), radio.gradient.first, 0.28)!
                              .withValues(alpha: 0.94),
                          const Color(0xFF0A1429).withValues(alpha: 0.96),
                        ],
                      ),
                      border: Border.all(color: Sami3aColors.coral.withValues(alpha: 0.45)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.42),
                          blurRadius: 22,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              Navigator.push(
                                context,
                                AppleSheetRoute(builder: (_) => const DrivingModeScreen()),
                              );
                            },
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: linkedRec != null
                                      ? ReciterAvatar(
                                          reciter: linkedRec,
                                          size: 44,
                                          borderRadius: BorderRadius.circular(12),
                                        )
                                      : Container(
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(12),
                                            gradient: LinearGradient(colors: radio.gradient),
                                          ),
                                          child: Icon(radio.icon, color: Colors.white, size: 22),
                                        ),
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(6),
                                              color: Sami3aColors.coral,
                                            ),
                                            child: const Text(
                                              'EN DIRECT',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 9,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 0.6,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              radio.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w800,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _ctrl.isFadingOut
                                            ? 'Fondu doux (${_ctrl.sleepSecondsRemaining}s)…'
                                            : _ctrl.hasSleepTimer
                                                ? 'Sommeil · ${_fmt(Duration(seconds: _ctrl.sleepSecondsRemaining))}'
                                                : '${radio.subtitle} · 24h/24',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: _ctrl.hasSleepTimer
                                              ? Sami3aColors.goldSoft
                                              : Colors.white60,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Minuterie de sommeil (Fondu 15s)',
                          onPressed: _openRadioSleepTimerSheet,
                          icon: Icon(
                            Icons.bedtime_rounded,
                            color: _ctrl.hasSleepTimer ? Sami3aColors.gold : Colors.white54,
                            size: 20,
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            _ctrl.togglePlayPause();
                          },
                          icon: _ctrl.isBuffering
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : Icon(
                                  _ctrl.isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  color: Colors.white,
                                  size: 30,
                                ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            _ctrl.stopAndDismiss();
                          },
                          icon: const Icon(Icons.close_rounded,
                              color: Colors.white38, size: 19),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        final surah = _ctrl.currentSurah;
        final reciter = _ctrl.reciter;
        if (surah == null || reciter == null) {
          return const SizedBox.shrink();
        }

        final totalVerses = _ctrl.totalVerseCount;

        return RepaintBoundary(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ============================================================
                // LIVE CURRENT VERSE RIBBON (updates ONLY when word changes!)
                // ============================================================
                ValueListenableBuilder<({int ayah, int word})>(
                  valueListenable: _ctrl.activeWordNotifier,
                  builder: (_, pointer, _) {
                    final verse = _ctrl.currentVerseData;
                    if (verse == null) return const SizedBox.shrink();
                    final activeWord = pointer.word;

                    return AppleTapScale(
                      pressedScale: 0.98,
                      onTap: () => _openFullPlayer(openLyrics: true),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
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
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10),
                                      color: Sami3aColors.gold.withValues(alpha: 0.18),
                                    ),
                                    child: Text(
                                      verse.isBasmala
                                          ? 'Basmala'
                                          : 'v.${verse.ayahNumber}${totalVerses > 0 ? '/$totalVerses' : ''}',
                                      style: const TextStyle(
                                        color: Sami3aColors.goldSoft,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: AnimatedSwitcher(
                                      duration: const Duration(milliseconds: 200),
                                      child: SingleChildScrollView(
                                        key: ValueKey(
                                            'mini_v_${surah.number}_${verse.ayahNumber}'),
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
                                                            : Colors.white
                                                                .withValues(alpha: 0.45)),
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
                    );
                  },
                ),

                // ============================================================
                // APPLE MUSIC FLOATING MINI-PLAYER BAR
                // ============================================================
                AppleTapScale(
                  pressedScale: 0.982,
                  onTap: () => _openFullPlayer(openLyrics: false),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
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
                              color: Colors.black.withValues(alpha: 0.42),
                              blurRadius: 22,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Thin live progress bar — isolated ValueListenableBuilder!
                            ValueListenableBuilder<Duration>(
                              valueListenable: _ctrl.positionNotifier,
                              builder: (_, _, _) => LinearProgressIndicator(
                                value: _ctrl.isBuffering ? null : _ctrl.progress,
                                minHeight: 2.5,
                                backgroundColor: Colors.white12,
                                color: Sami3aColors.shazamCyan,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
                              child: Row(
                                children: [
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
                                        ),
                                        if (_ctrl.isBuffering || _ctrl.isPlaying)
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(12),
                                            child: Container(
                                              color: Colors.black.withValues(
                                                alpha: _ctrl.isBuffering ? 0.48 : 0.34,
                                              ),
                                              child: Center(
                                                child: _ctrl.isBuffering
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
                                            ValueListenableBuilder<Duration>(
                                              valueListenable: _ctrl.positionNotifier,
                                              builder: (_, pos, _) => Text(
                                                ' · ${_fmt(pos)}',
                                                style: const TextStyle(
                                                  color: Sami3aColors.shazamCyan,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    tooltip: _ctrl.isPlaying ? 'Pause' : 'Lire',
                                    onPressed: () {
                                      HapticFeedback.selectionClick();
                                      _ctrl.togglePlayPause();
                                    },
                                    icon: Icon(
                                      _ctrl.isPlaying
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      color: Colors.white,
                                      size: 30,
                                    ),
                                  ),
                                  if (_ctrl.hasNext)
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      tooltip: 'Sourate suivante',
                                      onPressed: () {
                                        HapticFeedback.selectionClick();
                                        _ctrl.next();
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
                                      _ctrl.stopAndDismiss();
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
          ),
        );
      },
    );
  }
}
