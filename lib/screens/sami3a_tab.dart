import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../models/quran_models.dart';
import '../services/quran_repository.dart';
import '../theme/sami3a_theme.dart';
import 'match_result_screen.dart';

/// Main Shazam-inspired Quran recognition screen ("Toucher pour Sami3a").
class Sami3aTab extends StatefulWidget {
  const Sami3aTab({super.key});

  @override
  State<Sami3aTab> createState() => _Sami3aTabState();
}

class _Sami3aTabState extends State<Sami3aTab> with TickerProviderStateMixin {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final QuranRepository _repo = QuranRepository.instance;

  late AnimationController _breathController;
  late AnimationController _rippleController;

  bool _isListening = false;
  bool _isOrbPressed = false;
  bool _notFoundState = false;
  bool _hasOpenedMatchForSession = false;

  String _liveTranscript = '';
  String? _statusError;
  double _soundLevel = 0.0; // normalized 0..1
  int _hintIndex = 0;
  Timer? _hintTimer;

  List<DetectionMatch> _liveCandidates = [];
  String _selectedArabicLocale = 'ar_SA';

  static const List<String> _listeningHints = [
    'Écoute en cours…',
    'Analyse de la récitation…',
    'Rapprochez-vous de la source…',
    'Recherche dans les 114 sourates…',
  ];

  @override
  void initState() {
    super.initState();
    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    );

    _repo.addListener(_onRepoChanged);
    _repo.ensureFullQuranLoaded();
  }

  void _onRepoChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    _repo.removeListener(_onRepoChanged);
    _breathController.dispose();
    _rippleController.dispose();
    _speech.stop();
    super.dispose();
  }

  Future<String> _resolveArabicLocale() async {
    try {
      final locales = await _speech.locales();
      const preferred = ['ar_SA', 'ar-SA', 'ar_EG', 'ar-EG', 'ar_AE', 'ar_MA', 'ar'];
      for (final pref in preferred) {
        final match = locales.where(
          (l) => l.localeId.toLowerCase() == pref.toLowerCase(),
        );
        if (match.isNotEmpty) return match.first.localeId;
      }
      final anyArabic = locales.where(
        (l) => l.localeId.toLowerCase().startsWith('ar'),
      );
      if (anyArabic.isNotEmpty) return anyArabic.first.localeId;
    } catch (_) {
      // Fallback to ar_SA
    }
    return 'ar_SA';
  }

  Future<void> _startListening() async {
    HapticFeedback.mediumImpact();
    setState(() {
      _notFoundState = false;
      _statusError = null;
      _liveTranscript = '';
      _liveCandidates = [];
      _hasOpenedMatchForSession = false;
      _hintIndex = 0;
    });

    final ok = await _speech.initialize(
      onError: (e) {
        if (!mounted) return;
        _stopListeningInternal(
          finalizeSearch: _liveTranscript.trim().isNotEmpty,
          errorMessage: _liveTranscript.trim().isEmpty
              ? 'Micro indisponible ou silence détecté (${e.errorMsg})'
              : null,
        );
      },
      onStatus: (status) {
        if (!mounted) return;
        if ((status == 'done' || status == 'notListening') && _isListening) {
          _stopListeningInternal(finalizeSearch: true);
        }
      },
    );

    if (!ok) {
      if (mounted) {
        setState(() {
          _statusError =
              'Accès au micro ou reconnaissance vocale refusé. Utilisez la recherche par texte.';
        });
      }
      return;
    }

    _selectedArabicLocale = await _resolveArabicLocale();

    if (!mounted) return;
    setState(() => _isListening = true);
    _rippleController.repeat();

    _hintTimer?.cancel();
    _hintTimer = Timer.periodic(const Duration(milliseconds: 3200), (_) {
      if (mounted && _isListening) {
        setState(() => _hintIndex = (_hintIndex + 1) % _listeningHints.length);
      }
    });

    await _speech.listen(
      localeId: _selectedArabicLocale,
      listenFor: const Duration(seconds: 25),
      pauseFor: const Duration(seconds: 4),
      listenOptions: stt.SpeechListenOptions(
        listenMode: stt.ListenMode.dictation,
        partialResults: true,
        cancelOnError: false,
      ),
      onSoundLevelChange: (level) {
        if (!mounted || !_isListening) return;
        // speech_to_text soundLevel typically ranges around -2 .. +10 dB
        final normalized = ((level + 2.0) / 12.0).clamp(0.0, 1.0);
        setState(() => _soundLevel = normalized);
      },
      onResult: (result) {
        if (!mounted || _hasOpenedMatchForSession) return;
        final words = result.recognizedWords.trim();
        if (words.isEmpty) return;

        final matches = _repo.engine.search(words, maxResults: 5);
        setState(() {
          _liveTranscript = words;
          _liveCandidates = matches;
        });

        // Shazam-style Instant Auto-Lock when confidence is very high and unambiguous
        final wordCount = words.split(RegExp(r'\s+')).length;
        if (matches.isNotEmpty) {
          final top = matches.first;
          final secondConf = matches.length > 1 ? matches[1].confidence : 0.0;
          final isClearWinner = (top.confidence - secondConf) >= 0.08 || top.confidence >= 0.94;

          if ((top.confidence >= 0.88 && wordCount >= 3 && isClearWinner) ||
              (result.finalResult && top.confidence >= 0.50)) {
            _lockAndOpenMatch(matches);
            return;
          }
        }

        if (result.finalResult) {
          _stopListeningInternal(finalizeSearch: true);
        }
      },
    );
  }

  void _stopListeningInternal({bool finalizeSearch = false, String? errorMessage}) {
    _hintTimer?.cancel();
    _rippleController.stop();
    _rippleController.reset();
    _speech.stop();

    if (!mounted) return;

    if (finalizeSearch && !_hasOpenedMatchForSession && _liveCandidates.isNotEmpty) {
      if (_liveCandidates.first.confidence >= 0.48) {
        _lockAndOpenMatch(_liveCandidates);
        return;
      }
    }

    setState(() {
      _isListening = false;
      _soundLevel = 0.0;
      if (errorMessage != null) {
        _statusError = errorMessage;
      } else if (finalizeSearch && !_hasOpenedMatchForSession) {
        _notFoundState = true;
      }
    });
  }

  void _lockAndOpenMatch(List<DetectionMatch> matches) {
    if (_hasOpenedMatchForSession || matches.isEmpty) return;
    _hasOpenedMatchForSession = true;
    _hintTimer?.cancel();
    _rippleController.stop();
    _rippleController.reset();
    _speech.stop();
    HapticFeedback.heavyImpact();

    _repo.addHistory(matches.first);

    setState(() {
      _isListening = false;
      _soundLevel = 0.0;
      _notFoundState = false;
    });

    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, _, _) => MatchResultScreen(
          matches: matches,
          onScanAgain: _startListening,
        ),
        transitionsBuilder: (_, animation, _, child) {
          final slide = Tween<Offset>(
            begin: const Offset(0, 0.14),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(position: slide, child: child),
          );
        },
      ),
    );
  }

  void _toggleListen() {
    if (_isListening) {
      _stopListeningInternal(finalizeSearch: _liveCandidates.isNotEmpty);
    } else {
      _startListening();
    }
  }

  void _openTextSearchModal() {
    final controller = TextEditingController();
    List<DetectionMatch> modalMatches = [];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Sami3aColors.bgNavy,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            void runQuery(String q) {
              setModalState(() {
                modalMatches = _repo.engine.search(q, maxResults: 5);
              });
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Recherche rapide par mots',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Saisissez ou collez quelques mots en arabe (tolère les fautes d\'orthographe).',
                    style: TextStyle(color: Sami3aColors.textMuted, fontSize: 12.5),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: controller,
                    textDirection: TextDirection.rtl,
                    autofocus: true,
                    onChanged: runQuery,
                    style: const TextStyle(color: Colors.white, fontSize: 18),
                    decoration: InputDecoration(
                      hintText: 'مثال: قل هو الله أحد…',
                      hintStyle: const TextStyle(color: Colors.white38),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: Sami3aColors.shazamBlueBright,
                      ),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.07),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Quick sample chips so users can test immediately
                  if (controller.text.isEmpty)
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final sample in const [
                          'قل هو الله أحد',
                          'اهدنا الصراط المستقيم',
                          'الله لا إله إلا هو الحي القيوم',
                          'إنا أعطيناك الكوثر',
                        ])
                          ActionChip(
                            backgroundColor: Colors.white.withValues(alpha: 0.07),
                            side: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
                            label: Text(
                              sample,
                              style: const TextStyle(color: Colors.white, fontSize: 13),
                            ),
                            onPressed: () {
                              controller.text = sample;
                              runQuery(sample);
                            },
                          ),
                      ],
                    ),
                  if (modalMatches.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 260),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: modalMatches.length,
                        itemBuilder: (_, i) {
                          final m = modalMatches[i];
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                            leading: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                color: Sami3aColors.shazamBlue.withValues(alpha: 0.22),
                              ),
                              child: Text(
                                '${m.confidencePercent}%',
                                style: const TextStyle(
                                  color: Sami3aColors.shazamBlueBright,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            title: Text(
                              m.primaryAyah.textUthmani,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textDirection: TextDirection.rtl,
                              style: const TextStyle(color: Colors.white, fontSize: 16),
                            ),
                            subtitle: Text(
                              m.referenceLabel,
                              style: const TextStyle(
                                color: Sami3aColors.goldSoft,
                                fontSize: 12,
                              ),
                            ),
                            onTap: () {
                              Navigator.pop(ctx);
                              _hasOpenedMatchForSession = false;
                              _lockAndOpenMatch(modalMatches.sublist(i));
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openHistorySheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Sami3aColors.bgNavy,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        bool favoritesOnly = false;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final items = favoritesOnly
                ? _repo.history.where((h) => h.isFavorite).toList()
                : _repo.history;

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.65,
              maxChildSize: 0.9,
              minChildSize: 0.4,
              builder: (_, scrollCtrl) {
                return Column(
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
                      padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                      child: Row(
                        children: [
                          const Text(
                            'Mes Sami3a',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Spacer(),
                          ChoiceChip(
                            label: const Text('Tous'),
                            selected: !favoritesOnly,
                            onSelected: (_) => setSheetState(() => favoritesOnly = false),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('Favoris'),
                            selected: favoritesOnly,
                            onSelected: (_) => setSheetState(() => favoritesOnly = true),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: items.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.history_rounded,
                                      size: 48, color: Colors.white24),
                                  const SizedBox(height: 10),
                                  Text(
                                    favoritesOnly
                                        ? 'Aucun verset en favori pour le moment'
                                        : 'Vos versets identifiés apparaîtront ici',
                                    style: const TextStyle(color: Colors.white54),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              controller: scrollCtrl,
                              padding: const EdgeInsets.only(bottom: 24),
                              itemCount: items.length,
                              itemBuilder: (_, i) {
                                final item = items[i];
                                final m = item.match;
                                return GlassCard(
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => MatchResultScreen(
                                          matches: [m],
                                          onScanAgain: _startListening,
                                        ),
                                      ),
                                    );
                                  },
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(14),
                                          gradient: const LinearGradient(
                                            colors: [
                                              Sami3aColors.shazamBlue,
                                              Sami3aColors.shazamBlueDeep,
                                            ],
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            '${m.primaryAyah.surahNumber}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w800,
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
                                              m.referenceLabel,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              m.primaryAyah.textUthmani,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              textDirection: TextDirection.rtl,
                                              style: const TextStyle(
                                                color: Sami3aColors.goldSoft,
                                                fontSize: 15,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        icon: Icon(
                                          item.isFavorite
                                              ? Icons.bookmark_rounded
                                              : Icons.bookmark_border_rounded,
                                          color: item.isFavorite
                                              ? Sami3aColors.gold
                                              : Colors.white38,
                                        ),
                                        onPressed: () {
                                          _repo.toggleFavorite(m.primaryAyah.globalNumber);
                                          setSheetState(() {});
                                        },
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final lastHistory = _repo.history.isNotEmpty ? _repo.history.first : null;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.08),
          radius: _isListening ? 1.25 : 1.05,
          colors: _isListening
              ? const [
                  Color(0xFF0077FF),
                  Color(0xFF003B99),
                  Sami3aColors.bgDeep,
                ]
              : const [
                  Color(0xFF082D6B),
                  Color(0xFF061533),
                  Sami3aColors.bgDeep,
                ],
          stops: const [0.0, 0.52, 1.0],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              const SizedBox(height: 8),

              // Shazam Top Bar: Library (left) · Status Pill (center) · Text Search (right)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _TopIconButton(
                    icon: Icons.library_music_rounded,
                    label: 'Historique',
                    badgeCount: _repo.history.length,
                    onTap: _openHistorySheet,
                  ),
                  _buildEngineStatusPill(),
                  _TopIconButton(
                    icon: Icons.search_rounded,
                    label: 'Texte',
                    onTap: _openTextSearchModal,
                  ),
                ],
              ),

              const Spacer(flex: 2),

              // Dynamic Shazam Headline Prompt
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Column(
                  key: ValueKey('${_isListening}_$_hintIndex'),
                  children: [
                    Text(
                      _isListening
                          ? _listeningHints[_hintIndex]
                          : 'Toucher pour Sami3a',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isListening
                          ? 'Récitez ou faites écouter un verset du Coran'
                          : 'Identification instantanée par IA & phonétique coranique',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // THE ICONIC SHAZAM HERO ORB + AUDIO-REACTIVE RIPPLES
              SizedBox(
                width: 286,
                height: 286,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // 4 staggered concentric audio-reactive Shazam ripples
                    if (_isListening)
                      AnimatedBuilder(
                        animation: _rippleController,
                        builder: (_, _) {
                          return Stack(
                            alignment: Alignment.center,
                            children: List.generate(4, (i) {
                              final t = (_rippleController.value + i * 0.25) % 1.0;
                              final levelBoost = _soundLevel * 38.0;
                              final size = 176.0 + (t * (102.0 + levelBoost));
                              final opacity = ((1.0 - t) * (0.42 + _soundLevel * 0.3))
                                  .clamp(0.0, 0.75);
                              return Container(
                                width: size,
                                height: size,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Sami3aColors.shazamCyan
                                        .withValues(alpha: opacity * 0.9),
                                    width: 2.0,
                                  ),
                                  color: Sami3aColors.shazamBlueBright
                                      .withValues(alpha: opacity * 0.22),
                                ),
                              );
                            }),
                          );
                        },
                      )
                    else
                      // Subtle idle halo
                      AnimatedBuilder(
                        animation: _breathController,
                        builder: (_, _) {
                          final v = Curves.easeInOut.transform(_breathController.value);
                          return Container(
                            width: 210 + v * 18,
                            height: 210 + v * 18,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Sami3aColors.shazamBlue
                                  .withValues(alpha: 0.12 + v * 0.08),
                            ),
                          );
                        },
                      ),

                    // Central Breathing Shazam Orb
                    AnimatedBuilder(
                      animation: Listenable.merge([_breathController, _rippleController]),
                      builder: (_, _) {
                        final breath = Curves.easeInOut.transform(_breathController.value);
                        final baseScale = _isListening
                            ? 1.0 + (_soundLevel * 0.09) + (sin(_rippleController.value * 2 * pi) * 0.02)
                            : 1.0 + (breath * 0.05);
                        final scale = _isOrbPressed ? baseScale * 0.93 : baseScale;

                        return Transform.scale(
                          scale: scale,
                          child: GestureDetector(
                            onTapDown: (_) => setState(() => _isOrbPressed = true),
                            onTapUp: (_) => setState(() => _isOrbPressed = false),
                            onTapCancel: () => setState(() => _isOrbPressed = false),
                            onTap: _toggleListen,
                            child: Container(
                              width: 184,
                              height: 184,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: _isListening
                                      ? const [
                                          Color(0xFF3CC2FF),
                                          Sami3aColors.shazamBlue,
                                          Sami3aColors.shazamBlueDeep,
                                        ]
                                      : const [
                                          Color(0xFF28B5FF),
                                          Sami3aColors.shazamBlue,
                                          Color(0xFF0052D4),
                                        ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: (_isListening
                                            ? Sami3aColors.shazamCyan
                                            : Sami3aColors.shazamBlue)
                                        .withValues(alpha: _isListening ? 0.6 : 0.45),
                                    blurRadius: _isListening ? 44 : 32,
                                    spreadRadius: _isListening ? 6 : 2,
                                  ),
                                ],
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.35),
                                  width: 2,
                                ),
                              ),
                              child: Center(
                                child: SizedBox(
                                  width: 108,
                                  height: 108,
                                  child: CustomPaint(
                                    painter: Sami3aEmblemPainter(
                                      color: Colors.white,
                                      progress: _isListening
                                          ? _rippleController.value
                                          : _breathController.value,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Dynamic Bottom Zone: Equalizer + Live Transcript OR Not Found OR Last Sami3a
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                child: _buildBottomPanel(lastHistory),
              ),

              const Spacer(flex: 2),
              const SizedBox(height: 76), // clearance for floating bottom nav
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEngineStatusPill() {
    Color dotColor;
    String label;
    if (_repo.isLoadingFullQuran) {
      dotColor = Sami3aColors.gold;
      label = 'Indexation Coran…';
    } else if (_repo.isFullQuranReady) {
      dotColor = Sami3aColors.emerald;
      label = '${_repo.engine.indexedAyahCount} versets prêts';
    } else {
      dotColor = Colors.orangeAccent;
      label = 'Hors-ligne · Essentiels';
    }

    return GestureDetector(
      onTap: !_repo.isFullQuranReady && !_repo.isLoadingFullQuran
          ? () => _repo.ensureFullQuranLoaded(force: true)
          : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          color: Colors.white.withValues(alpha: 0.08),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dotColor,
                boxShadow: [BoxShadow(color: dotColor.withValues(alpha: 0.7), blurRadius: 6)],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
            if (!_repo.isFullQuranReady && !_repo.isLoadingFullQuran) ...[
              const SizedBox(width: 6),
              const Icon(Icons.refresh_rounded, size: 13, color: Colors.orangeAccent),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBottomPanel(RecognitionHistoryItem? lastHistory) {
    if (_isListening) {
      final topCandidate = _liveCandidates.isNotEmpty ? _liveCandidates.first : null;
      return Column(
        key: const ValueKey('listening_panel'),
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _rippleController,
            builder: (_, _) => AudioEqualizerBars(
              level: _soundLevel,
              active: true,
              phase: _rippleController.value,
            ),
          ),
          const SizedBox(height: 12),
          if (_liveTranscript.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: Colors.white.withValues(alpha: 0.09),
                border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
              ),
              child: Text(
                '« $_liveTranscript »',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (topCandidate != null && topCandidate.confidence >= 0.50) ...[
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => _lockAndOpenMatch(_liveCandidates),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: Sami3aColors.emerald.withValues(alpha: 0.18),
                  border: Border.all(color: Sami3aColors.emerald.withValues(alpha: 0.55)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.auto_awesome_rounded,
                        color: Sami3aColors.emerald, size: 15),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '${topCandidate.referenceLabel} (${topCandidate.confidencePercent}%) · Voir',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          TextButton.icon(
            onPressed: () => _stopListeningInternal(finalizeSearch: false),
            style: TextButton.styleFrom(
              foregroundColor: Colors.white70,
              backgroundColor: Colors.white.withValues(alpha: 0.08),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            ),
            icon: const Icon(Icons.close_rounded, size: 18),
            label: const Text('Annuler'),
          ),
        ],
      );
    }

    if (_statusError != null || _notFoundState) {
      return GlassCard(
        key: const ValueKey('not_found_panel'),
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _statusError ?? 'Aucun verset reconnu cette fois',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 14.5,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Essayez de réciter 3–4 mots clairement ou utilisez la recherche par texte.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Sami3aColors.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: _startListening,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Sami3aColors.shazamBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  icon: const Icon(Icons.mic_rounded, size: 18),
                  label: const Text('Réessayer'),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: _openTextSearchModal,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.24)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  icon: const Icon(Icons.search_rounded, size: 18),
                  label: const Text('Par texte'),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (lastHistory != null) {
      final m = lastHistory.match;
      return GlassCard(
        key: const ValueKey('last_match_panel'),
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MatchResultScreen(
              matches: [m],
              onScanAgain: _startListening,
            ),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Sami3aColors.shazamBlue.withValues(alpha: 0.24),
              ),
              child: const Icon(
                Icons.history_rounded,
                color: Sami3aColors.shazamBlueBright,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'DERNIER SAMI3A',
                    style: TextStyle(
                      color: Sami3aColors.shazamCyan,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    m.referenceLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.white54),
          ],
        ),
      );
    }

    return GestureDetector(
      key: const ValueKey('idle_hint_panel'),
      onTap: _openTextSearchModal,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: Colors.white.withValues(alpha: 0.06),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.keyboard_alt_outlined, color: Sami3aColors.shazamCyan, size: 17),
            SizedBox(width: 8),
            Text(
              'Ou rechercher un verset par mots',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final int badgeCount;
  final VoidCallback onTap;

  const _TopIconButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.1),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                ),
                child: Icon(icon, color: Colors.white, size: 20),
              ),
              if (badgeCount > 0)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: Sami3aColors.shazamBlue,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Sami3aColors.bgDeep, width: 1.5),
                    ),
                    child: Text(
                      badgeCount > 9 ? '9+' : '$badgeCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
