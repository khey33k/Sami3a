import 'dart:ui';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/audio_tab.dart';
import 'screens/learn_tab.dart';
import 'screens/prayers_tab.dart';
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
      scrollBehavior: const AppleScrollBehavior(),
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
    PrayersTab(),
    LearnTab(),
  ];

  static const List<_NavTabItem> _tabs = [
    _NavTabItem(icon: Icons.graphic_eq_rounded, label: 'Sami3a'),
    _NavTabItem(icon: Icons.auto_stories_rounded, label: 'Lire'),
    _NavTabItem(icon: Icons.headphones_rounded, label: 'Écouter'),
    _NavTabItem(icon: Icons.mosque_rounded, label: 'Prières'),
    _NavTabItem(icon: Icons.school_rounded, label: 'Académie'),
  ];

  void _selectTab(int index) {
    if (index == _currentIndex) return;
    HapticFeedback.selectionClick();
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final pillAlignX = -1.0 + (2.0 * _currentIndex / (_tabs.length - 1));

    return Scaffold(
      extendBody: true,
      backgroundColor: Sami3aColors.bgDeep,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Ultra-lightweight radial ambient glow (no expensive GPU BoxShadow blur!)
          if (_currentIndex != 0)
            RepaintBoundary(
              child: IgnorePointer(
                child: Stack(
                  children: [
                    Positioned(
                      top: -160,
                      right: -130,
                      child: _radialGlow(Sami3aColors.shazamBlue, 0.22, 420),
                    ),
                    Positioned(
                      bottom: -140,
                      left: -130,
                      child: _radialGlow(Sami3aColors.gold, 0.10, 380),
                    ),
                  ],
                ),
              ),
            ),

          // State-preserving tabs with Apple silky cross-fade + TickerMode pausing offscreen animations!
          for (int i = 0; i < _pages.length; i++)
            _AnimatedKeepAliveTab(
              isActive: _currentIndex == i,
              child: _pages[i],
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MiniPlayerBar(),
            RepaintBoundary(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                    child: Container(
                      height: 66,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        color: const Color(0xFF0A162F).withValues(alpha: 0.84),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.13),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.36),
                            blurRadius: 22,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Stack(
                        children: [
                          // Apple Liquid Glass sliding active pill indicator
                          AnimatedAlign(
                            duration: const Duration(milliseconds: 280),
                            curve: Curves.easeOutExpo,
                            alignment: Alignment(pillAlignX, 0),
                            child: FractionallySizedBox(
                              widthFactor: 1 / _tabs.length,
                              heightFactor: 1.0,
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 2),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(22),
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Sami3aColors.shazamBlueBright.withValues(alpha: 0.30),
                                      Sami3aColors.shazamBlue.withValues(alpha: 0.16),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: Sami3aColors.shazamBlueBright.withValues(alpha: 0.28),
                                    width: 0.8,
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // Tab buttons with subtle spring pop
                          Row(
                            children: List.generate(_tabs.length, (i) {
                              final selected = _currentIndex == i;
                              final tab = _tabs[i];
                              return Expanded(
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => _selectTab(i),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      AnimatedScale(
                                        scale: selected ? 1.10 : 1.0,
                                        duration: const Duration(milliseconds: 240),
                                        curve: Curves.easeOutBack,
                                        child: Icon(
                                          tab.icon,
                                          size: 22,
                                          color: selected
                                              ? Sami3aColors.shazamBlueBright
                                              : Colors.white38,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      AnimatedDefaultTextStyle(
                                        duration: const Duration(milliseconds: 200),
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight:
                                              selected ? FontWeight.w700 : FontWeight.w500,
                                          color: selected ? Colors.white : Colors.white38,
                                        ),
                                        child: Text(tab.label),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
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

  Widget _radialGlow(Color color, double alpha, double diameter) => SizedBox(
        width: diameter,
        height: diameter,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                color.withValues(alpha: alpha),
                color.withValues(alpha: alpha * 0.35),
                Colors.transparent,
              ],
              stops: const [0.0, 0.45, 1.0],
            ),
          ),
        ),
      );
}

/// Preserves scroll state across tabs while pausing offscreen AnimationControllers via TickerMode
/// and running a smooth 210ms Apple cross-fade + scale transition on switch.
/// Once faded out, sets Offstage=true so inactive tabs incur ZERO paint/GPU cost!
class _AnimatedKeepAliveTab extends StatefulWidget {
  final bool isActive;
  final Widget child;

  const _AnimatedKeepAliveTab({
    required this.isActive,
    required this.child,
  });

  @override
  State<_AnimatedKeepAliveTab> createState() => _AnimatedKeepAliveTabState();
}

class _AnimatedKeepAliveTabState extends State<_AnimatedKeepAliveTab> {
  late bool _visible;

  @override
  void initState() {
    super.initState();
    _visible = widget.isActive;
  }

  @override
  void didUpdateWidget(covariant _AnimatedKeepAliveTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !_visible) {
      _visible = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Offstage(
      offstage: !_visible && !widget.isActive,
      child: IgnorePointer(
        ignoring: !widget.isActive,
        child: AnimatedOpacity(
          opacity: widget.isActive ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 210),
          curve: Curves.easeOutCubic,
          onEnd: () {
            if (!widget.isActive && _visible && mounted) {
              setState(() => _visible = false);
            }
          },
          child: AnimatedScale(
            scale: widget.isActive ? 1.0 : 0.985,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: TickerMode(
              enabled: widget.isActive,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTabItem {
  final IconData icon;
  final String label;
  const _NavTabItem({required this.icon, required this.label});
}
