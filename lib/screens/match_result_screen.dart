import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/quran_models.dart';
import '../services/quran_repository.dart';
import '../theme/sami3a_theme.dart';
import 'read_tab.dart';

/// Shazam-style full Match Result reveal screen when a Quran verse is identified.
class MatchResultScreen extends StatefulWidget {
  final List<DetectionMatch> matches;
  final VoidCallback? onScanAgain;

  const MatchResultScreen({
    super.key,
    required this.matches,
    this.onScanAgain,
  });

  @override
  State<MatchResultScreen> createState() => _MatchResultScreenState();
}

class _MatchResultScreenState extends State<MatchResultScreen> {
  final AudioPlayer _player = AudioPlayer();
  int _selectedIndex = 0;
  bool _isPlaying = false;
  bool _isAudioLoading = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  AyahEnrichment? _enrichment;
  bool _loadingEnrichment = false;

  DetectionMatch get _current => widget.matches[_selectedIndex];

  @override
  void initState() {
    super.initState();
    _player.onDurationChanged.listen((d) {
      if (mounted) setState(() => _duration = d);
    });
    _player.onPositionChanged.listen((p) {
      if (mounted) setState(() => _position = p);
    });
    _player.onPlayerStateChanged.listen((s) {
      if (mounted) {
        setState(() {
          _isPlaying = s == PlayerState.playing;
          if (s == PlayerState.playing || s == PlayerState.completed || s == PlayerState.stopped) {
            _isAudioLoading = false;
          }
        });
      }
    });
    _loadEnrichment();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _loadEnrichment() async {
    setState(() {
      _enrichment = null;
      _loadingEnrichment = true;
    });
    final data = await QuranRepository.instance.fetchAyahEnrichment(_current.primaryAyah);
    if (mounted) {
      setState(() {
        _enrichment = data;
        _loadingEnrichment = false;
      });
    }
  }

  Future<void> _toggleAudio() async {
    if (_isPlaying) {
      await _player.pause();
      return;
    }
    setState(() => _isAudioLoading = true);
    try {
      await _player.play(UrlSource(_current.primaryAyah.audioUrl));
    } catch (_) {
      if (mounted) {
        setState(() => _isAudioLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible de lire la récitation audio')),
        );
      }
    }
  }

  void _selectCandidate(int idx) {
    if (idx == _selectedIndex) return;
    _player.stop();
    setState(() {
      _selectedIndex = idx;
      _isPlaying = false;
      _position = Duration.zero;
      _duration = Duration.zero;
    });
    QuranRepository.instance.addHistory(widget.matches[idx]);
    _loadEnrichment();
  }

  void _copyVerse() {
    final ayah = _current.primaryAyah;
    final fr = _enrichment?.french;
    final text = [
      _current.combinedArabicText,
      if (fr != null && fr.isNotEmpty) '\n$fr',
      '\n— ${_current.referenceLabel} (${ayah.surahNameArabic})',
    ].join();
    Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Verset et référence copiés'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _openSurahReader() {
    _player.pause();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReaderScreen(
          surah: _current.primaryAyah.toSurahInfo(),
          highlightAyahNumber: _current.primaryAyah.numberInSurah,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ayah = _current.primaryAyah;
    final repo = QuranRepository.instance;
    final isFav = repo.isFavorite(ayah.globalNumber);
    final confidenceColor = _current.confidence >= 0.85
        ? Sami3aColors.emerald
        : (_current.confidence >= 0.65 ? Sami3aColors.shazamCyan : Sami3aColors.gold);

    return Scaffold(
      backgroundColor: Sami3aColors.bgDeep,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0A2E75),
              Color(0xFF071738),
              Sami3aColors.bgDeep,
            ],
            stops: [0.0, 0.42, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top Nav Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32),
                      onPressed: () => Navigator.pop(context),
                      tooltip: 'Fermer',
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        color: confidenceColor.withValues(alpha: 0.16),
                        border: Border.all(color: confidenceColor.withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified_rounded, color: confidenceColor, size: 15),
                          const SizedBox(width: 6),
                          Text(
                            '${_current.confidencePercent}% · ${_current.strategyLabelFr}',
                            style: TextStyle(
                              color: confidenceColor,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: Icon(
                        isFav ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                        color: isFav ? Sami3aColors.gold : Colors.white70,
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() => repo.toggleFavorite(ayah.globalNumber));
                      },
                      tooltip: 'Sauvegarder',
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Shazam-style Surah Artwork Card
                      Container(
                        height: 196,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Sami3aColors.shazamBlue,
                              Sami3aColors.shazamBlueDeep,
                              Color(0xFF06163B),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Sami3aColors.shazamBlue.withValues(alpha: 0.35),
                              blurRadius: 32,
                              offset: const Offset(0, 14),
                            ),
                          ],
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(28),
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: IslamicStarPatternPainter(
                                    color: Colors.white.withValues(alpha: 0.08),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(22),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      ayah.surahNameArabic,
                                      textDirection: TextDirection.rtl,
                                      style: const TextStyle(
                                        color: Sami3aColors.goldSoft,
                                        fontSize: 34,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Sourate ${ayah.surahEnglishName}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      alignment: WrapAlignment.center,
                                      children: [
                                        _InfoPill(
                                          text: _current.nextAyah != null
                                              ? 'Versets ${ayah.numberInSurah}–${_current.nextAyah!.numberInSurah} / ${ayah.totalAyahsInSurah}'
                                              : 'Verset ${ayah.numberInSurah} / ${ayah.totalAyahsInSurah}',
                                        ),
                                        _InfoPill(text: 'Sourate n°${ayah.surahNumber}'),
                                        _InfoPill(text: ayah.toSurahInfo().revelationLabelFr),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 22),

                      // Shazam-style Primary Action Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _ActionCircle(
                            icon: _isAudioLoading
                                ? Icons.hourglass_top_rounded
                                : (_isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                            label: _isPlaying ? 'Pause' : 'Écouter',
                            primary: true,
                            onTap: _toggleAudio,
                          ),
                          _ActionCircle(
                            icon: Icons.menu_book_rounded,
                            label: 'Sourate',
                            onTap: _openSurahReader,
                          ),
                          _ActionCircle(
                            icon: Icons.copy_rounded,
                            label: 'Copier',
                            onTap: _copyVerse,
                          ),
                          _ActionCircle(
                            icon: Icons.graphic_eq_rounded,
                            label: 'Réécouter',
                            onTap: () {
                              Navigator.pop(context);
                              widget.onScanAgain?.call();
                            },
                          ),
                        ],
                      ),

                      // Compact Audio Progress Strip when active
                      if (_isPlaying || _position > Duration.zero) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: Colors.white.withValues(alpha: 0.06),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.volume_up_rounded,
                                  color: Sami3aColors.shazamCyan, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: LinearProgressIndicator(
                                  value: _duration.inMilliseconds > 0
                                      ? (_position.inMilliseconds / _duration.inMilliseconds)
                                          .clamp(0.0, 1.0)
                                      : null,
                                  backgroundColor: Colors.white12,
                                  color: Sami3aColors.shazamBlueBright,
                                  minHeight: 4,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Text(
                                'Alafasy',
                                style: TextStyle(color: Colors.white54, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 20),

                      // Verse Text + Translation Card
                      GlassCard(
                        margin: EdgeInsets.zero,
                        padding: const EdgeInsets.all(22),
                        isHighlighted: true,
                        highlightColor: Sami3aColors.shazamBlueBright,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.auto_awesome_rounded,
                                    color: Sami3aColors.gold, size: 16),
                                SizedBox(width: 6),
                                Text(
                                  'VERSET IDENTIFIÉ',
                                  style: TextStyle(
                                    color: Sami3aColors.gold,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _current.combinedArabicText,
                              textAlign: TextAlign.right,
                              textDirection: TextDirection.rtl,
                              style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                                height: 1.9,
                              ),
                            ),
                            const Divider(color: Colors.white12, height: 28),
                            if (_loadingEnrichment)
                              const Row(
                                children: [
                                  SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Sami3aColors.shazamCyan,
                                    ),
                                  ),
                                  SizedBox(width: 10),
                                  Text(
                                    'Chargement de la traduction…',
                                    style: TextStyle(color: Colors.white54, fontSize: 13),
                                  ),
                                ],
                              )
                            else if (_enrichment != null) ...[
                              Text(
                                _enrichment!.transliteration,
                                style: const TextStyle(
                                  color: Sami3aColors.shazamCyan,
                                  fontStyle: FontStyle.italic,
                                  fontSize: 14,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _enrichment!.french,
                                style: const TextStyle(
                                  color: Sami3aColors.textSecondary,
                                  fontSize: 15,
                                  height: 1.55,
                                ),
                              ),
                            ] else
                              const Text(
                                'Ouvrez la sourate complète pour consulter la traduction détaillée.',
                                style: TextStyle(color: Colors.white54, fontSize: 13),
                              ),
                          ],
                        ),
                      ),

                      // Alternative matches (crucial for repeated or fuzzy verses)
                      if (widget.matches.length > 1) ...[
                        const SizedBox(height: 24),
                        const Text(
                          'AUTRES CORRESPONDANCES POSSIBLES',
                          style: TextStyle(
                            color: Sami3aColors.textMuted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.3,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...List.generate(widget.matches.length, (i) {
                          if (i == _selectedIndex) return const SizedBox.shrink();
                          final alt = widget.matches[i];
                          return GlassCard(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            onTap: () => _selectCandidate(i),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    color: Sami3aColors.shazamBlue.withValues(alpha: 0.2),
                                  ),
                                  child: Text(
                                    '${alt.confidencePercent}%',
                                    style: const TextStyle(
                                      color: Sami3aColors.shazamBlueBright,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        alt.referenceLabel,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        alt.primaryAyah.textUthmani,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textDirection: TextDirection.rtl,
                                        style: const TextStyle(
                                          color: Colors.white60,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_right_rounded, color: Colors.white38),
                              ],
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final String text;
  const _InfoPill({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: Colors.white.withValues(alpha: 0.14),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ActionCircle extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  const _ActionCircle({
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: primary
                  ? Sami3aColors.shazamBlue
                  : Colors.white.withValues(alpha: 0.1),
              border: Border.all(
                color: primary
                    ? Sami3aColors.shazamBlueBright
                    : Colors.white.withValues(alpha: 0.16),
              ),
              boxShadow: primary
                  ? [
                      BoxShadow(
                        color: Sami3aColors.shazamBlue.withValues(alpha: 0.45),
                        blurRadius: 18,
                      ),
                    ]
                  : null,
            ),
            child: Icon(icon, color: Colors.white, size: 26),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              color: Sami3aColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
