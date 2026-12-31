import 'package:flutter/material.dart';
import '../services/audio_player_controller.dart';
import '../theme/sami3a_theme.dart';
import '../widgets/reciter_avatar.dart';

/// Feature #7A: Apple CarPlay-inspired Driving Mode — OLED black, oversized high-contrast
/// touch targets, giant readable current verse, and zero visual clutter.
class DrivingModeScreen extends StatelessWidget {
  const DrivingModeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = AudioPlayerController.instance;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: ctrl,
          builder: (context, _) {
            final isRadio = ctrl.isLiveRadio;
            final radio = ctrl.activeRadio;
            final surah = ctrl.currentSurah;
            final reciter = ctrl.reciter;

            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Bar: Mode Conduite badge + Giant Exit Button
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          color: Sami3aColors.shazamBlue.withValues(alpha: 0.22),
                          border: Border.all(
                            color: Sami3aColors.shazamBlueBright.withValues(alpha: 0.45),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.directions_car_rounded,
                                color: Sami3aColors.shazamCyan, size: 18),
                            SizedBox(width: 7),
                            Text(
                              'MODE CONDUITE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      AppleTapScale(
                        pressedScale: 0.94,
                        haptic: true,
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            color: Colors.white.withValues(alpha: 0.14),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.close_rounded, color: Colors.white, size: 18),
                              SizedBox(width: 6),
                              Text(
                                'Quitter',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 22),

                  // Track / Live Radio Identity Header
                  Row(
                    children: [
                      if (reciter != null)
                        ReciterAvatar(
                          reciter: reciter,
                          size: 64,
                          borderRadius: BorderRadius.circular(18),
                        )
                      else if (radio != null)
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            gradient: LinearGradient(colors: radio.gradient),
                          ),
                          child: Icon(radio.icon, color: Colors.white, size: 32),
                        ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (isRadio)
                              Container(
                                margin: const EdgeInsets.only(bottom: 4),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(6),
                                  color: Sami3aColors.coral,
                                ),
                                child: const Text(
                                  'RADIO EN DIRECT · 24H/24',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            Text(
                              isRadio
                                  ? (radio?.name ?? 'Radio Coran')
                                  : (surah != null
                                      ? '${surah.number}. ${surah.englishName}'
                                      : 'Aucune lecture en cours'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.4,
                              ),
                            ),
                            Text(
                              isRadio
                                  ? (radio?.subtitle ?? '')
                                  : (reciter?.name ?? 'Lancez une sourate ou une radio'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // GIANT HIGH-CONTRAST LIVE VERSE / RADIO DISPLAY
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        color: const Color(0xFF0C1526),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.14),
                          width: 1.2,
                        ),
                      ),
                      child: isRadio
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  radio?.arabicTitle ?? 'إذاعة القرآن الكريم',
                                  textAlign: TextAlign.center,
                                  textDirection: TextDirection.rtl,
                                  style: Sami3aTypography.quran(
                                    fontSize: 36,
                                    color: Sami3aColors.goldSoft,
                                    height: 1.6,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  ctrl.isPlaying
                                      ? 'Flux continu en cours…'
                                      : 'En pause',
                                  style: const TextStyle(
                                    color: Sami3aColors.shazamCyan,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            )
                          : ValueListenableBuilder<({int ayah, int word})>(
                              valueListenable: ctrl.activeWordNotifier,
                              builder: (_, pointer, _) {
                                final verse = ctrl.currentVerseData;
                                if (verse == null) {
                                  return const Center(
                                    child: Text(
                                      'Touchez Lecture pour démarrer',
                                      style: TextStyle(color: Colors.white54, fontSize: 18),
                                    ),
                                  );
                                }
                                return Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      verse.isBasmala
                                          ? 'BASMALA'
                                          : 'VERSET ${verse.ayahNumber} / ${ctrl.totalVerseCount}',
                                      style: const TextStyle(
                                        color: Sami3aColors.gold,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.5,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Directionality(
                                      textDirection: TextDirection.rtl,
                                      child: RichText(
                                        maxLines: 4,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        text: TextSpan(
                                          children: List.generate(verse.words.length, (wi) {
                                            final isCur = wi == pointer.word;
                                            return TextSpan(
                                              text: '${verse.words[wi]} ',
                                              style: Sami3aTypography.quran(
                                                fontSize: 31,
                                                height: 1.75,
                                                fontWeight: isCur
                                                    ? FontWeight.w700
                                                    : FontWeight.w400,
                                                color: isCur
                                                    ? Sami3aColors.goldSoft
                                                    : (wi < pointer.word
                                                        ? Colors.white
                                                        : Colors.white.withValues(alpha: 0.45)),
                                              ),
                                            );
                                          }),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  // OVERSIZED APPLE CARPLAY TRANSPORT BUTTONS
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _CarButton(
                        icon: Icons.skip_previous_rounded,
                        size: 72,
                        iconSize: 38,
                        onTap: ctrl.hasPrevious ? ctrl.previous : null,
                      ),
                      _CarButton(
                        icon: ctrl.isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: 106,
                        iconSize: 56,
                        primary: true,
                        onTap: ctrl.hasTrack ? ctrl.togglePlayPause : null,
                      ),
                      _CarButton(
                        icon: Icons.skip_next_rounded,
                        size: 72,
                        iconSize: 38,
                        onTap: ctrl.hasNext ? ctrl.next : null,
                      ),
                    ],
                  ),

                  if (!isRadio) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _CarWidePill(
                            icon: Icons.replay_10_rounded,
                            label: '-15 s',
                            onTap: () => ctrl.seekRelative(-15),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _CarWidePill(
                            icon: Icons.forward_10_rounded,
                            label: '+15 s',
                            onTap: () => ctrl.seekRelative(15),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CarButton extends StatelessWidget {
  final IconData icon;
  final double size;
  final double iconSize;
  final bool primary;
  final VoidCallback? onTap;

  const _CarButton({
    required this.icon,
    required this.size,
    required this.iconSize,
    this.primary = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return AppleTapScale(
      pressedScale: 0.90,
      haptic: true,
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: primary
              ? Colors.white
              : Colors.white.withValues(alpha: enabled ? 0.14 : 0.05),
          boxShadow: primary
              ? [
                  BoxShadow(
                    color: Sami3aColors.shazamBlue.withValues(alpha: 0.35),
                    blurRadius: 28,
                  ),
                ]
              : null,
        ),
        child: Icon(
          icon,
          size: iconSize,
          color: primary ? Colors.black : (enabled ? Colors.white : Colors.white24),
        ),
      ),
    );
  }
}

class _CarWidePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _CarWidePill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppleTapScale(
      pressedScale: 0.95,
      haptic: true,
      onTap: onTap,
      child: Container(
        height: 58,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: Colors.white.withValues(alpha: 0.11),
          border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 24),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
