import 'dart:ui' as ui;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import '../models/quran_models.dart';
import '../services/quran_repository.dart';
import '../services/share_card_exporter.dart';
import '../theme/sami3a_theme.dart';
import '../widgets/reciter_avatar.dart';
import 'audio_tab.dart';
import 'read_tab.dart';

/// Shazam-style full Match Result screen with:
/// - Segmented tabs: Verset · Contexte (N-1 / N / N+1) · Tafsir
/// - Probable Reciter voiceprint card with one-tap playback
/// - Shareable high-res PNG Verse Card generator (3 themes)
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
  int _activeTab = 0; // 0 = Verset, 1 = Contexte, 2 = Tafsir

  bool _isPlaying = false;
  bool _isAudioLoading = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  AyahEnrichment? _enrichment;
  bool _loadingEnrichment = false;

  TafsirInfo? _tafsir;
  bool _loadingTafsir = false;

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
          if (s == PlayerState.playing ||
              s == PlayerState.completed ||
              s == PlayerState.stopped) {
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
      _tafsir = null;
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

  Future<void> _ensureTafsirLoaded() async {
    if (_tafsir != null || _loadingTafsir) return;
    setState(() => _loadingTafsir = true);
    final data = await QuranRepository.instance.fetchTafsir(_current.primaryAyah);
    if (mounted) {
      setState(() {
        _tafsir = data;
        _loadingTafsir = false;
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
    if (_activeTab == 2) _ensureTafsirLoaded();
  }

  void _copyVerse() {
    final ayah = _current.primaryAyah;
    final fr = _enrichment?.french ?? ayah.frenchTranslation;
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

  Future<void> _openReciterPlayer(ReciterInfo reciter) async {
    _player.pause();
    final surahs = await QuranRepository.instance.fetchSurahs();
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FullPlayerScreen(
          reciter: reciter,
          surahs: surahs,
          initialIndex: (_current.primaryAyah.surahNumber - 1).clamp(0, surahs.length - 1),
        ),
      ),
    );
  }

  void _openShareCardSheet() {
    final cardKey = GlobalKey();
    int themeIdx = 0;
    bool exporting = false;

    const themes = [
      (
        name: 'Nuit Shazam',
        colors: [Color(0xFF0088FF), Color(0xFF003B99), Color(0xFF040B1D)],
        accent: Sami3aColors.goldSoft,
      ),
      (
        name: 'Émeraude & Or',
        colors: [Color(0xFF0D6E55), Color(0xFF063A2E), Color(0xFF041411)],
        accent: Sami3aColors.gold,
      ),
      (
        name: 'Minuit Royal',
        colors: [Color(0xFF281A5C), Color(0xFF130D33), Color(0xFF060414)],
        accent: Sami3aColors.shazamCyan,
      ),
    ];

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
            final t = themes[themeIdx];
            final frText = _enrichment?.french ?? _current.primaryAyah.frenchTranslation ?? '';

            Future<void> exportPng() async {
              setModalState(() => exporting = true);
              try {
                final boundary =
                    cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
                if (boundary == null) throw Exception('Rendu indisponible');
                final image = await boundary.toImage(pixelRatio: 3.0);
                final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
                if (byteData == null) throw Exception('Encodage PNG échoué');
                final bytes = byteData.buffer.asUint8List();
                final filename =
                    'sami3a_s${_current.primaryAyah.surahNumber}_v${_current.primaryAyah.numberInSurah}.png';
                final msg = await exportVerseCardPng(bytes, filename);
                if (!mounted) return;
                if (ctx.mounted) Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Export impossible : $e')),
                );
              } finally {
                if (ctx.mounted) setModalState(() => exporting = false);
              }
            }

            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Carte Verset Partageable',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Theme selector pills
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(themes.length, (i) {
                        final selected = themeIdx == i;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ChoiceChip(
                            label: Text(themes[i].name),
                            selected: selected,
                            onSelected: (_) => setModalState(() => themeIdx = i),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 14),
                    // Exportable high-res Story Card
                    RepaintBoundary(
                      key: cardKey,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(26),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(26),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: t.colors,
                          ),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                        ),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: IslamicStarPatternPainter(
                                  color: Colors.white.withValues(alpha: 0.06),
                                ),
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        color: Colors.white.withValues(alpha: 0.14),
                                      ),
                                      child: Text(
                                        _current.primaryAyah.surahNameArabic,
                                        style: Sami3aTypography.quran(
                                          fontSize: 16,
                                          color: t.accent,
                                          height: 1.3,
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      'Verset ${_current.primaryAyah.numberInSurah}',
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 22),
                                Text(
                                  _current.combinedArabicText,
                                  textAlign: TextAlign.center,
                                  textDirection: TextDirection.rtl,
                                  style: Sami3aTypography.quran(
                                    fontSize: 28,
                                    color: Colors.white,
                                    height: 2.0,
                                  ),
                                ),
                                if (frText.isNotEmpty) ...[
                                  const SizedBox(height: 16),
                                  Text(
                                    '« $frText »',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Color(0xE0FFFFFF),
                                      fontSize: 14,
                                      height: 1.5,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 22),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _current.referenceLabel,
                                      style: TextStyle(
                                        color: t.accent,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const Text(
                                      'SAMI3A',
                                      style: TextStyle(
                                        color: Colors.white54,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 2,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _copyVerse();
                            },
                            icon: const Icon(Icons.copy_rounded, size: 18),
                            label: const Text('Copier texte'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: exporting ? null : exportPng,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Sami3aColors.shazamBlue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                            ),
                            icon: exporting
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.download_rounded, size: 18),
                            label: const Text('Télécharger PNG'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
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
                            '${_current.confidencePercent}% · ${_current.sourceLabelFr}',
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
                        height: 192,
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
                          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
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
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      ayah.surahNameArabic,
                                      textDirection: TextDirection.rtl,
                                      style: Sami3aTypography.quran(
                                        fontSize: 36,
                                        color: Sami3aColors.goldSoft,
                                        fontWeight: FontWeight.w700,
                                        height: 1.35,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Sourate ${ayah.surahEnglishName}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 21,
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

                      const SizedBox(height: 20),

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
                            icon: Icons.ios_share_rounded,
                            label: 'Carte PNG',
                            onTap: _openShareCardSheet,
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

                      // Compact Audio Progress Strip
                      if (_isPlaying || _position > Duration.zero) ...[
                        const SizedBox(height: 14),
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
                              const Text('Alafasy',
                                  style: TextStyle(color: Colors.white54, fontSize: 11)),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 18),

                      // Shazam-style Segmented Tab Bar: Verset | Contexte | Tafsir
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          color: Colors.white.withValues(alpha: 0.07),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                        ),
                        child: Row(
                          children: [
                            _SegmentButton(
                              label: 'Verset',
                              selected: _activeTab == 0,
                              onTap: () => setState(() => _activeTab = 0),
                            ),
                            _SegmentButton(
                              label: 'Contexte',
                              selected: _activeTab == 1,
                              onTap: () => setState(() => _activeTab = 1),
                            ),
                            _SegmentButton(
                              label: 'Tafsir',
                              selected: _activeTab == 2,
                              onTap: () {
                                setState(() => _activeTab = 2);
                                _ensureTafsirLoaded();
                              },
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Tab Body
                      if (_activeTab == 0) _buildVerseTab(),
                      if (_activeTab == 1) _buildContextTab(),
                      if (_activeTab == 2) _buildTafsirTab(),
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

  Widget _buildVerseTab() {
    final fr = _enrichment?.french ?? _current.primaryAyah.frenchTranslation ?? '';
    final ph = _enrichment?.transliteration ?? _current.primaryAyah.transliteration ?? '';
    final reciterPred = _current.reciterPrediction;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Verse Text + Translation Card
        GlassCard(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.all(22),
          isHighlighted: true,
          highlightColor: Sami3aColors.shazamBlueBright,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.auto_awesome_rounded, color: Sami3aColors.gold, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    _current.strategyLabelFr.toUpperCase(),
                    style: const TextStyle(
                      color: Sami3aColors.gold,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.copy_rounded, color: Colors.white54, size: 18),
                    onPressed: _copyVerse,
                    tooltip: 'Copier',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                _current.combinedArabicText,
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                style: Sami3aTypography.quran(
                  fontSize: 32,
                  color: Colors.white,
                  height: 2.0,
                ),
              ),
              const Divider(color: Colors.white12, height: 28),
              if (_loadingEnrichment && fr.isEmpty)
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
                    Text('Chargement de la traduction…',
                        style: TextStyle(color: Colors.white54, fontSize: 13)),
                  ],
                )
              else ...[
                if (ph.isNotEmpty) ...[
                  Text(
                    ph,
                    style: const TextStyle(
                      color: Sami3aColors.shazamCyan,
                      fontStyle: FontStyle.italic,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (fr.isNotEmpty)
                  Text(
                    fr,
                    style: const TextStyle(
                      color: Sami3aColors.textSecondary,
                      fontSize: 15,
                      height: 1.55,
                    ),
                  ),
              ],
            ],
          ),
        ),

        // Feature #6: Probable Reciter Identification Card (shown for voice/audio detections)
        if (reciterPred != null) ...[
          const SizedBox(height: 18),
          GlassCard(
            margin: EdgeInsets.zero,
            padding: const EdgeInsets.all(18),
            isHighlighted: true,
            highlightColor: Sami3aColors.emerald,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.record_voice_over_rounded,
                        color: Sami3aColors.emerald, size: 17),
                    const SizedBox(width: 7),
                    const Text(
                      'RÉCITATEUR PROBABLE',
                      style: TextStyle(
                        color: Sami3aColors.emerald,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                      child: Text(
                        reciterPred.engineLabel,
                        style: const TextStyle(color: Colors.white60, fontSize: 10),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        ReciterAvatar(
                          reciter: reciterPred.topMatch.reciter,
                          size: 54,
                          circular: true,
                          borderColor: Sami3aColors.emerald,
                          borderWidth: 2,
                        ),
                        Positioned(
                          right: -4,
                          bottom: -4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              color: Sami3aColors.emerald,
                              border: Border.all(color: Sami3aColors.bgDeep, width: 1.5),
                            ),
                            child: Text(
                              '${reciterPred.topMatch.percent}%',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reciterPred.topMatch.reciter.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            reciterPred.tempoLabel,
                            style: const TextStyle(
                              color: Sami3aColors.shazamCyan,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _openReciterPlayer(reciterPred.topMatch.reciter),
                      tooltip: 'Écouter ce récitateur',
                      icon: const Icon(
                        Icons.play_circle_fill_rounded,
                        color: Sami3aColors.emerald,
                        size: 36,
                      ),
                    ),
                  ],
                ),
                if (reciterPred.alternatives.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: reciterPred.alternatives.map((alt) {
                      return GestureDetector(
                        onTap: () => _openReciterPlayer(alt.reciter),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(5, 4, 10, 4),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            color: Colors.white.withValues(alpha: 0.06),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ReciterAvatar(
                                reciter: alt.reciter,
                                size: 22,
                                circular: true,
                                borderWidth: 0.8,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${alt.reciter.name} · ${alt.percent}%',
                                style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ],

        // Alternative verse matches
        if (widget.matches.length > 1) ...[
          const SizedBox(height: 22),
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
                          style: Sami3aTypography.quran(
                            fontSize: 16,
                            color: Colors.white70,
                            height: 1.4,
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
    );
  }

  /// Feature #5: Surrounding Context (Previous N-1, Matched N, Next N+1)
  Widget _buildContextTab() {
    final contextWindow =
        QuranRepository.instance.engine.getContextWindow(_current.primaryAyah, radius: 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...contextWindow.map((ayah) {
          final isCurrent = ayah.globalNumber == _current.primaryAyah.globalNumber ||
              ayah.globalNumber == _current.nextAyah?.globalNumber;
          return GlassCard(
            margin: const EdgeInsets.only(bottom: 10),
            isHighlighted: isCurrent,
            highlightColor: Sami3aColors.gold,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: (isCurrent ? Sami3aColors.gold : Sami3aColors.shazamBlue)
                            .withValues(alpha: 0.2),
                      ),
                      child: Text(
                        isCurrent
                            ? 'Verset ${ayah.numberInSurah} · Identifié'
                            : 'Verset ${ayah.numberInSurah}',
                        style: TextStyle(
                          color: isCurrent
                              ? Sami3aColors.gold
                              : Sami3aColors.shazamBlueBright,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  ayah.textUthmani,
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                  style: Sami3aTypography.quran(
                    fontSize: isCurrent ? 28 : 23,
                    color: isCurrent ? Colors.white : Colors.white70,
                    height: 1.95,
                  ),
                ),
                if ((ayah.frenchTranslation ?? '').isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    ayah.frenchTranslation!,
                    style: TextStyle(
                      color: isCurrent ? Sami3aColors.textSecondary : Colors.white54,
                      fontSize: 13.5,
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            ),
          );
        }),
        const SizedBox(height: 6),
        ElevatedButton.icon(
          onPressed: _openSurahReader,
          style: ElevatedButton.styleFrom(
            backgroundColor: Sami3aColors.shazamBlue,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          ),
          icon: const Icon(Icons.auto_stories_rounded, size: 19),
          label: Text('Lire toute la sourate ${_current.primaryAyah.surahEnglishName}'),
        ),
      ],
    );
  }

  /// Feature #5: Tafsir Al-Muyassar + Revelation Context
  Widget _buildTafsirTab() {
    if (_loadingTafsir) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(
          child: CircularProgressIndicator(color: Sami3aColors.shazamBlueBright),
        ),
      );
    }

    final tafsir = _tafsir;
    if (tafsir == null) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassCard(
          margin: EdgeInsets.zero,
          isHighlighted: true,
          highlightColor: Sami3aColors.gold,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  Icon(Icons.menu_book_rounded, color: Sami3aColors.gold, size: 17),
                  SizedBox(width: 8),
                  Text(
                    'TAFSIR AL-MUYASSAR (التفسير الميسر)',
                    style: TextStyle(
                      color: Sami3aColors.gold,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                tafsir.arabicMuyassar,
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                style: Sami3aTypography.quran(
                  fontSize: 22,
                  color: Colors.white,
                  height: 1.9,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GlassCard(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'REPÈRES & RÉVÉLATION',
                style: TextStyle(
                  color: Sami3aColors.shazamCyan,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.3,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                tafsir.revelationNote,
                style: const TextStyle(
                  color: Sami3aColors.textSecondary,
                  fontSize: 14,
                  height: 1.55,
                ),
              ),
              if (tafsir.frenchTranslation.isNotEmpty) ...[
                const Divider(color: Colors.white12, height: 22),
                const Text(
                  'SENS RAPPROCHÉ (HAMIDULLAH)',
                  style: TextStyle(
                    color: Sami3aColors.goldSoft,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  tafsir.frenchTranslation,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    height: 1.55,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: selected ? Sami3aColors.shazamBlue : Colors.transparent,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.white : Colors.white60,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              fontSize: 13,
            ),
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
            width: 54,
            height: 54,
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
            child: Icon(icon, color: Colors.white, size: 25),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              color: Sami3aColors.textSecondary,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
