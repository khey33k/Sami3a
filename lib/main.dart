import 'dart:ui';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/audio_tab.dart';
import 'screens/learn_tab.dart';
import 'screens/read_tab.dart';
import 'screens/sami3a_tab.dart';
import 'theme/sami3a_theme.dart';
import 'widgets/mini_player_bar.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Force audio playback on iPhone even when silent switch is active (mobile only)
  if (!kIsWeb) {
    await AudioPlayer.global.setAudioContext(
      AudioContextConfig(respectSilence: false).build(),
    );
  }

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Sami3aColors.bgDeep,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const Sami3aApp());
}

class Sami3aApp extends StatelessWidget {
  const Sami3aApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Sami3a',
      theme: Sami3aTheme.darkTheme,
      home: const MainNavigator(),
    );
  }
}

class MainNavigator extends StatefulWidget {
  const MainNavigator({super.key});

  @override
  State<MainNavigator> createState() => _MainNavigatorState();
}

class _MainNavigatorState extends State<MainNavigator> {
  int _currentIndex = 0;

  static const List<Widget> _pages = [
    Sami3aTab(),
    ReadTab(),
    AudioTab(),
    LearnTab(),
  ];

  static const List<_NavTabItem> _tabs = [
    _NavTabItem(icon: Icons.graphic_eq_rounded, label: 'Sami3a'),
    _NavTabItem(icon: Icons.auto_stories_rounded, label: 'Lire'),
    _NavTabItem(icon: Icons.headphones_rounded, label: 'Écouter'),
    _NavTabItem(icon: Icons.school_rounded, label: 'Académie'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      backgroundColor: Sami3aColors.bgDeep,
      body: Stack(
        children: [
          // Ambient deep blue + subtle gold glow for non-hero tabs
          if (_currentIndex != 0) ...[
            Positioned(
              top: -120,
              right: -100,
              child: _ambientGlow(Sami3aColors.shazamBlue, 0.14),
            ),
            Positioned(
              bottom: -100,
              left: -100,
              child: _ambientGlow(Sami3aColors.gold, 0.06),
            ),
          ],
          IndexedStack(index: _currentIndex, children: _pages),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MiniPlayerBar(),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: Container(
                    height: 66,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      color: const Color(0xFF0A162F).withValues(alpha: 0.82),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: List.generate(_tabs.length, (i) {
                        final selected = _currentIndex == i;
                        final tab = _tabs[i];
                        return Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _currentIndex = i);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(22),
                                color: selected
                                    ? Sami3aColors.shazamBlue.withValues(alpha: 0.24)
                                    : Colors.transparent,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    tab.icon,
                                    size: 22,
                                    color: selected
                                        ? Sami3aColors.shazamBlueBright
                                        : Colors.white38,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    tab.label,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight:
                                          selected ? FontWeight.w700 : FontWeight.w500,
                                      color: selected ? Colors.white : Colors.white38,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ambientGlow(Color color, double alpha) => Container(
        width: 300,
        height: 300,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: alpha),
              blurRadius: 150,
              spreadRadius: 50,
            ),
          ],
        ),
      );
}

class _NavTabItem {
  final IconData icon;
  final String label;
  const _NavTabItem({required this.icon, required this.label});
}
