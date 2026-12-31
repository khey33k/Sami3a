import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/quran_models.dart';
import '../services/audio_player_controller.dart';
import '../services/quran_repository.dart';
import '../theme/sami3a_theme.dart';

/// Upgraded Bibliothèque / Lire tab:
/// - Persistent "Reprendre la lecture" banner
/// - Quick-access frequent surahs strip (Al-Fatiha, Al-Kahf, Ya-Sin, Ar-Rahman, Al-Waqia, Al-Mulk)
/// - Smart search: Surah name/number/Arabic OR direct verse jump via `2:255` syntax
/// - Filters: Toutes · Favoris · Mecquoises · Médinoises
class ReadTab extends StatefulWidget {
  const ReadTab({super.key});

  @override
  State<ReadTab> createState() => _ReadTabState();
}

class _ReadTabState extends State<ReadTab> {
  late Future<List<SurahInfo>> _surahsFuture;
  final TextEditingController _searchCtrl = TextEditingController();
  final QuranRepository _repo = QuranRepository.instance;
  String _query = '';
  String _filter = 'all'; // all, favorites, meccan, medinan

  static const List<int> _quickSurahNumbers = [1, 18, 36, 55, 56, 67, 112];

  @override
  void initState() {
    super.initState();
    _repo.addListener(_onRepoUpdate);
    _surahsFuture = _repo.fetchSurahs();
  }

  void _onRepoUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _repo.removeListener(_onRepoUpdate);
    _searchCtrl.dispose();
    super.dispose();
  }

  void _retry() {
    setState(() {
      _surahsFuture = _repo.fetchSurahs();
    });
  }

  /// Parses `surah:ayah` direct reference (e.g. `2:255` -> Ayat Al-Kursi).
  ({int surah, int ayah})? _parseVerseRef(String input) {
    final m = RegExp(r'^(\d{1,3})\s*[:\-/\s]\s*(\d{1,3})$').firstMatch(input.trim());
    if (m == null) return null;
    final s = int.tryParse(m.group(1)!);
    final a = int.tryParse(m.group(2)!);
    if (s == null || a == null || s < 1 || s > 114 || a < 1) return null;
    return (surah: s, ayah: a);
  }

  @override
  Widget build(BuildContext context) {
    final directRef = _parseVerseRef(_query);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: FutureBuilder<List<SurahInfo>>(
          future: _surahsFuture,
          builder: (context, snap) {
            final allSurahs = snap.data ?? const <SurahInfo>[];
            final quickSurahs = _quickSurahNumbers
                .map((n) => allSurahs.where((s) => s.number == n).firstOrNull)
                .whereType<SurahInfo>()
                .toList();

            final directSurah = directRef != null
                ? allSurahs.where((s) => s.number == directRef.surah).firstOrNull
                : null;

            final filtered = allSurahs.where((s) {
              if (_filter == 'favorites' && !_repo.isFavoriteSurah(s.number)) return false;
              if (_filter == 'meccan' && !s.isMeccan) return false;
              if (_filter == 'medinan' && s.isMeccan) return false;
              if (_query.isEmpty) return true;
              if (directRef != null) return s.number == directRef.surah;
              return s.englishName.toLowerCase().contains(_query) ||
                  s.nameArabic.contains(_query) ||
                  s.englishNameTranslation.toLowerCase().contains(_query) ||
                  '${s.number}' == _query;
            }).toList();

            return Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Lire le Coran',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Mode Versets & Mushaf · Audio continu · 100 % hors-ligne',
                              style: TextStyle(color: Sami3aColors.textMuted, fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          color: Sami3aColors.shazamBlue.withValues(alpha: 0.16),
                          border: Border.all(
                            color: Sami3aColors.shazamBlue.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          'المصحف',
                          style: Sami3aTypography.quran(
                            color: Sami3aColors.shazamBlueBright,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Persistent "Reprendre la lecture" Banner
                if (_repo.lastRead != null)
                  GlassCard(
                    isHighlighted: true,
                    highlightColor: Sami3aColors.gold,
                    margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                    onTap: () {
                      final lr = _repo.lastRead!;
                      final surah = allSurahs
                              .where((s) => s.number == lr.surahNumber)
                              .firstOrNull ??
                          SurahInfo(
                            number: lr.surahNumber,
                            nameArabic: lr.surahArabicName,
                            englishName: lr.surahEnglishName,
                          );
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ReaderScreen(
                            surah: surah,
                            allSurahs: allSurahs,
                            highlightAyahNumber: lr.ayahNumber,
                          ),
                        ),
                      );
                    },
                    child: Row(
                      children: [
                        const Icon(Icons.bookmark_rounded, color: Sami3aColors.gold, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'REPRENDRE LA LECTURE',
                                style: TextStyle(
                                  color: Sami3aColors.gold,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              Text(
                                'Sourate ${_repo.lastRead!.surahEnglishName} • Verset ${_repo.lastRead!.ayahNumber}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          _repo.lastRead!.surahArabicName,
                          style: Sami3aTypography.quran(
                            fontSize: 20,
                            color: Sami3aColors.goldSoft,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.chevron_right_rounded, color: Colors.white54),
                      ],
                    ),
                  ),

                // Smart Search Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Sourate, numéro ou référence exacte (ex: 2:255, Kahf)…',
                      hintStyle: const TextStyle(color: Sami3aColors.textMuted, fontSize: 13.5),
                      prefixIcon: const Icon(Icons.search_rounded,
                          color: Sami3aColors.shazamBlueBright),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, color: Colors.white54),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.07),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),

                // Direct Jump Card when user enters `2:255`
                if (directRef != null && directSurah != null)
                  GlassCard(
                    isHighlighted: true,
                    highlightColor: Sami3aColors.emerald,
                    margin: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ReaderScreen(
                          surah: directSurah,
                          allSurahs: allSurahs,
                          highlightAyahNumber: directRef.ayah,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.bolt_rounded, color: Sami3aColors.emerald),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Aller directement à ${directSurah.englishName} · Verset ${directRef.ayah}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                        const Icon(Icons.arrow_forward_rounded, color: Sami3aColors.emerald),
                      ],
                    ),
                  ),

                // Filter Strip
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      _FilterChip(
                        label: 'Toutes (114)',
                        selected: _filter == 'all',
                        onTap: () => setState(() => _filter = 'all'),
                      ),
                      const SizedBox(width: 8),
                      _FilterChip(
                        label: 'Favoris (${_repo.favoriteSurahNumbers.length})',
                        selected: _filter == 'favorites',
                        onTap: () => setState(() => _filter = 'favorites'),
                      ),
                      const SizedBox(width: 8),
                      _FilterChip(
                        label: 'Mecquoises',
                        selected: _filter == 'meccan',
                        onTap: () => setState(() => _filter = 'meccan'),
                      ),
                      const SizedBox(width: 8),
                      _FilterChip(
                        label: 'Médinoises',
                        selected: _filter == 'medinan',
                        onTap: () => setState(() => _filter = 'medinan'),
                      ),
                    ],
                  ),
                ),

                // Quick-Access Frequent Surahs Strip
                if (_query.isEmpty && _filter == 'all' && quickSurahs.isNotEmpty)
                  SizedBox(
                    height: 44,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
                      itemCount: quickSurahs.length,
                      itemBuilder: (ctx, i) {
                        final qs = quickSurahs[i];
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ActionChip(
                            backgroundColor: Sami3aColors.gold.withValues(alpha: 0.12),
                            side: BorderSide(color: Sami3aColors.gold.withValues(alpha: 0.35)),
                            label: Text(
                              qs.englishName,
                              style: const TextStyle(
                                color: Sami3aColors.goldSoft,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onPressed: () => Navigator.push(
                              ctx,
                              MaterialPageRoute(
                                builder: (_) => ReaderScreen(
                                  surah: qs,
                                  allSurahs: allSurahs,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                // Surahs List
                Expanded(
                  child: snap.connectionState == ConnectionState.waiting && allSurahs.isEmpty
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: Sami3aColors.shazamBlueBright,
                          ),
                        )
                      : snap.hasError && allSurahs.isEmpty
                          ? Center(
                              child: ElevatedButton.icon(
                                onPressed: _retry,
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Réessayer'),
                              ),
                            )
                          : filtered.isEmpty
                              ? Center(
                                  child: Text(
                                    _filter == 'favorites'
                                        ? 'Touchez l\'étoile sur une sourate pour l\'ajouter en favori.'
                                        : 'Aucune sourate trouvée.',
                                    style: const TextStyle(color: Colors.white54),
                                  ),
                                )
                              : ListView.builder(
                                  cacheExtent: 650,
                                  padding: const EdgeInsets.only(top: 6, bottom: 105),
                                  itemCount: filtered.length,
                                  itemBuilder: (ctx, i) {
                                    final surah = filtered[i];
                                    final isFav = _repo.isFavoriteSurah(surah.number);
                                    return GlassCard(
                                      onTap: () => Navigator.push(
                                        ctx,
                                        MaterialPageRoute(
                                          builder: (_) => ReaderScreen(
                                            surah: surah,
                                            allSurahs: allSurahs,
                                          ),
                                        ),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 13),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(13),
                                              gradient: LinearGradient(
                                                colors: [
                                                  Sami3aColors.shazamBlue
                                                      .withValues(alpha: 0.35),
                                                  Sami3aColors.shazamBlueDeep
                                                      .withValues(alpha: 0.2),
                                                ],
                                              ),
                                              border: Border.all(
                                                color: Sami3aColors.shazamBlueBright
                                                    .withValues(alpha: 0.4),
                                              ),
                                            ),
                                            child: Center(
                                              child: Text(
                                                '${surah.number}',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 13.5,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 13),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  surah.englishName,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 15.5,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  '${surah.revelationLabelFr} · ${surah.numberOfAyahs} versets',
                                                  style: const TextStyle(
                                                    color: Sami3aColors.textMuted,
                                                    fontSize: 11.5,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Text(
                                            surah.nameArabic,
                                            style: Sami3aTypography.quran(
                                              color: Sami3aColors.goldSoft,
                                              fontSize: 22,
                                              fontWeight: FontWeight.w700,
                                              height: 1.3,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          IconButton(
                                            visualDensity: VisualDensity.compact,
                                            onPressed: () {
                                              HapticFeedback.selectionClick();
                                              _repo.toggleFavoriteSurah(surah.number);
                                            },
                                            icon: Icon(
                                              isFav
                                                  ? Icons.star_rounded
                                                  : Icons.star_border_rounded,
                                              color: isFav ? Sami3aColors.gold : Colors.white24,
                                              size: 21,
                                            ),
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
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: selected ? Sami3aColors.shazamBlue : Colors.white.withValues(alpha: 0.06),
          border: Border.all(
            color: selected
                ? Sami3aColors.shazamBlueBright
                : Colors.white.withValues(alpha: 0.12),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.white70,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

// ============================================================
// LECTEUR DE SOURATE PREMIUM (VERSETS + MUSHAF + THÈMES + AUDIO CONTINU + TAFSIR)
// ============================================================
class ReaderScreen extends StatefulWidget {
  final SurahInfo surah;
  final List<SurahInfo>? allSurahs;
  final int? highlightAyahNumber;

  const ReaderScreen({
    super.key,
    required this.surah,
    this.allSurahs,
    this.highlightAyahNumber,
  });

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final QuranRepository _repo = QuranRepository.instance;
  final AudioPlayer _ayahPlayer = AudioPlayer();
  final ScrollController _scrollController = ScrollController();

  late Future<List<Map<String, String>>> _versesFuture;
  List<Map<String, String>> _loadedVerses = const [];

  late double _arabicFontSize;
  late bool _showPhonetic;
  late bool _showFrench;
  late bool _isMushafMode;
  late ReaderThemeMode _themeMode;
  late String _audioEdition;

  int? _playingVerseIndex;
  bool _isAudioPlaying = false;
  bool _continuousAudio = true;
  bool _hasAutoScrolled = false;
  double _scrollProgress = 0.0;

  ReaderAudioReciter get _activeReciter => kReaderAudioReciters.firstWhere(
        (r) => r.edition == _audioEdition,
        orElse: () => kReaderAudioReciters.first,
      );

  @override
  void initState() {
    super.initState();
    _arabicFontSize = _repo.readerFontSize;
    _showPhonetic = _repo.readerShowPhonetic;
    _showFrench = _repo.readerShowFrench;
    _isMushafMode = _repo.readerMushafMode;
    _themeMode = _repo.readerThemeMode;
    _audioEdition = _repo.readerAudioEdition;

    _versesFuture = _repo.fetchSurahVerses(widget.surah.number);
    _repo.updateLastRead(widget.surah, widget.highlightAyahNumber ?? 1);

    _scrollController.addListener(() {
      if (!_scrollController.hasClients) return;
      final max = _scrollController.position.maxScrollExtent;
      if (max > 0) {
        final p = (_scrollController.offset / max).clamp(0.0, 1.0);
        if ((p - _scrollProgress).abs() > 0.02 && mounted) {
          setState(() => _scrollProgress = p);
        }
      }
    });

    _ayahPlayer.onPlayerStateChanged.listen((s) {
      if (mounted) {
        setState(() => _isAudioPlaying = s == PlayerState.playing);
      }
    });

    _ayahPlayer.onPlayerComplete.listen((_) {
      if (!mounted) return;
      if (_continuousAudio &&
          _playingVerseIndex != null &&
          _playingVerseIndex! + 1 < _loadedVerses.length) {
        _playVerseAtIndex(_playingVerseIndex! + 1);
      } else {
        setState(() {
          _playingVerseIndex = null;
          _isAudioPlaying = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _ayahPlayer.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _playVerseAtIndex(int index) async {
    if (index < 0 || index >= _loadedVerses.length) return;
    final v = _loadedVerses[index];
    final ayahNum = int.tryParse(v['numberInSurah'] ?? '') ?? (index + 1);

    setState(() {
      _playingVerseIndex = index;
      _isAudioPlaying = true;
    });
    AudioPlayerController.instance.pause();
    _repo.updateLastRead(widget.surah, ayahNum);

    try {
      final url = _activeReciter.ayahAudioUrl(widget.surah.number, ayahNum);
      await _ayahPlayer.play(UrlSource(url));
    } catch (_) {
      if (mounted) {
        setState(() {
          _playingVerseIndex = null;
          _isAudioPlaying = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible de lire l\'audio de ce verset')),
        );
      }
    }
  }

  Future<void> _togglePlayVerse(int index) async {
    if (_playingVerseIndex == index && _isAudioPlaying) {
      await _ayahPlayer.pause();
      return;
    }
    if (_playingVerseIndex == index && !_isAudioPlaying) {
      await _ayahPlayer.resume();
      return;
    }
    await _playVerseAtIndex(index);
  }

  Future<void> _stopAudio() async {
    await _ayahPlayer.stop();
    if (mounted) {
      setState(() {
        _playingVerseIndex = null;
        _isAudioPlaying = false;
      });
    }
  }

  void _maybeScrollToHighlight(int totalCount) {
    if (_hasAutoScrolled || widget.highlightAyahNumber == null || _isMushafMode) return;
    _hasAutoScrolled = true;
    final targetIdx = (widget.highlightAyahNumber! - 1).clamp(0, totalCount - 1);
    if (targetIdx == 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        final estimatedOffset = targetIdx * 210.0;
        _scrollController.animateTo(
          estimatedOffset.clamp(0.0, _scrollController.position.maxScrollExtent),
          duration: const Duration(milliseconds: 550),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  String _toArabicIndicDigits(int n) {
    const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return '$n'.split('').map((c) => digits[int.parse(c)]).join();
  }

  void _openDisplaySettingsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Sami3aColors.bgNavy,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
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
                    const SizedBox(height: 14),
                    const Text(
                      'Apparence & Audio du lecteur',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Theme Selector
                    const Text('THÈME DE LECTURE',
                        style: TextStyle(
                            color: Sami3aColors.gold,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.3)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Text('Nuit Shazam'),
                            selected: _themeMode == ReaderThemeMode.shazamDark,
                            onSelected: (_) {
                              setState(() => _themeMode = ReaderThemeMode.shazamDark);
                              setSheetState(() {});
                              _repo.updateReaderPrefs(themeMode: _themeMode);
                            },
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ChoiceChip(
                            label: const Text('Noir OLED'),
                            selected: _themeMode == ReaderThemeMode.oledBlack,
                            onSelected: (_) {
                              setState(() => _themeMode = ReaderThemeMode.oledBlack);
                              setSheetState(() {});
                              _repo.updateReaderPrefs(themeMode: _themeMode);
                            },
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ChoiceChip(
                            label: const Text('Parchemin'),
                            selected: _themeMode == ReaderThemeMode.sepiaParchment,
                            onSelected: (_) {
                              setState(() => _themeMode = ReaderThemeMode.sepiaParchment);
                              setSheetState(() {});
                              _repo.updateReaderPrefs(themeMode: _themeMode);
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),
                    // Font size slider
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('TAILLE DU TEXTE ARABE',
                            style: TextStyle(
                                color: Sami3aColors.shazamCyan,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.3)),
                        Text('${_arabicFontSize.round()} pt',
                            style: const TextStyle(color: Colors.white70, fontSize: 12)),
                      ],
                    ),
                    Slider(
                      min: 20,
                      max: 44,
                      divisions: 12,
                      value: _arabicFontSize,
                      activeColor: Sami3aColors.shazamBlueBright,
                      onChanged: (v) {
                        setState(() => _arabicFontSize = v);
                        setSheetState(() {});
                        _repo.updateReaderPrefs(fontSize: v);
                      },
                    ),

                    // Reciter Picker for Verse-by-Verse Audio
                    const SizedBox(height: 8),
                    const Text('RÉCITATEUR (AUDIO VERSET PAR VERSET)',
                        style: TextStyle(
                            color: Sami3aColors.emerald,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.3)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: kReaderAudioReciters.map((r) {
                        return ChoiceChip(
                          avatar: ClipOval(
                            child: Image.asset(
                              r.photoAsset,
                              width: 24,
                              height: 24,
                              fit: BoxFit.cover,
                              alignment: Alignment.topCenter,
                              errorBuilder: (_, _, _) => const Icon(Icons.person_rounded, size: 16),
                            ),
                          ),
                          label: Text(r.shortName),
                          selected: _audioEdition == r.edition,
                          onSelected: (_) {
                            setState(() => _audioEdition = r.edition);
                            setSheetState(() {});
                            _repo.updateReaderPrefs(audioEdition: r.edition);
                          },
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Lecture continue verset par verset',
                          style: TextStyle(color: Colors.white, fontSize: 14)),
                      value: _continuousAudio,
                      activeThumbColor: Sami3aColors.emerald,
                      onChanged: (v) {
                        setState(() => _continuousAudio = v);
                        setSheetState(() {});
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Afficher la phonétique',
                          style: TextStyle(color: Colors.white, fontSize: 14)),
                      value: _showPhonetic,
                      activeThumbColor: Sami3aColors.shazamBlueBright,
                      onChanged: (v) {
                        setState(() => _showPhonetic = v);
                        setSheetState(() {});
                        _repo.updateReaderPrefs(showPhonetic: v);
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Afficher la traduction française',
                          style: TextStyle(color: Colors.white, fontSize: 14)),
                      value: _showFrench,
                      activeThumbColor: Sami3aColors.shazamBlueBright,
                      onChanged: (v) {
                        setState(() => _showFrench = v);
                        setSheetState(() {});
                        _repo.updateReaderPrefs(showFrench: v);
                      },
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

  void _openVerseDetailModal(int index) {
    final v = _loadedVerses[index];
    final ayahNum = int.tryParse(v['numberInSurah'] ?? '') ?? (index + 1);
    final globalNum = int.tryParse(v['globalNumber'] ?? '') ?? 0;
    final entry = _repo.engine.ayahByGlobalNumber(globalNum);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Sami3aColors.bgNavy,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.62,
          maxChildSize: 0.88,
          minChildSize: 0.4,
          builder: (_, scrollCtrl) {
            return SingleChildScrollView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              child: Column(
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
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Text(
                        '${widget.surah.englishName} · Verset $ayahNum',
                        style: const TextStyle(
                          color: Sami3aColors.gold,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.play_circle_fill_rounded,
                            color: Sami3aColors.shazamBlueBright, size: 30),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _playVerseAtIndex(index);
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.copy_rounded, color: Colors.white70, size: 20),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(
                            text:
                                '${v['ar']}\n${v['fr']}\n— Sourate ${widget.surah.englishName}, verset $ayahNum',
                          ));
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Verset copié')),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    v['ar'] ?? '',
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    style: Sami3aTypography.quran(fontSize: 28, height: 1.95),
                  ),
                  if ((v['ph'] ?? '').isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      v['ph']!,
                      style: const TextStyle(
                        color: Sami3aColors.shazamCyan,
                        fontStyle: FontStyle.italic,
                        fontSize: 14,
                      ),
                    ),
                  ],
                  if ((v['fr'] ?? '').isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      v['fr']!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        height: 1.55,
                      ),
                    ),
                  ],
                  const Divider(color: Colors.white12, height: 28),
                  const Text(
                    'TAFSIR AL-MUYASSAR',
                    style: TextStyle(
                      color: Sami3aColors.gold,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.3,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (entry != null)
                    FutureBuilder<TafsirInfo>(
                      future: _repo.fetchTafsir(entry),
                      builder: (_, tSnap) {
                        if (!tSnap.hasData) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(14),
                              child: CircularProgressIndicator(
                                color: Sami3aColors.gold,
                                strokeWidth: 2,
                              ),
                            ),
                          );
                        }
                        return Text(
                          tSnap.data!.arabicMuyassar,
                          textAlign: TextAlign.right,
                          textDirection: TextDirection.rtl,
                          style: Sami3aTypography.quran(
                            fontSize: 21,
                            color: Colors.white70,
                            height: 1.9,
                          ),
                        );
                      },
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openAdjacentSurah(int targetNumber) {
    if (targetNumber < 1 || targetNumber > 114) return;
    _ayahPlayer.stop();
    final list = widget.allSurahs;
    final next = list?.where((s) => s.number == targetNumber).firstOrNull ??
        SurahInfo(
          number: targetNumber,
          nameArabic: '',
          englishName: 'Sourate $targetNumber',
        );
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ReaderScreen(surah: next, allSurahs: list),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSepia = _themeMode == ReaderThemeMode.sepiaParchment;
    final isOled = _themeMode == ReaderThemeMode.oledBlack;
    final bgColor = isSepia
        ? const Color(0xFFF6EFE0)
        : (isOled ? Colors.black : Sami3aColors.bgDeep);
    final primaryText = isSepia ? const Color(0xFF1F1B16) : Colors.white;
    final secondaryText = isSepia ? const Color(0xFF53483A) : Sami3aColors.textSecondary;
    final accentColor = isSepia ? const Color(0xFF8C5A1E) : Sami3aColors.gold;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        toolbarHeight: 66,
        backgroundColor: bgColor,
        iconTheme: IconThemeData(color: primaryText),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.surah.englishName,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: primaryText,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              widget.surah.nameArabic,
              style: TextStyle(
                fontFamily: Sami3aTypography.arabicUiFontFamily,
                color: accentColor,
                fontSize: 15,
                height: 1.25,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _isMushafMode ? 'Mode Versets' : 'Mode Mushaf',
            icon: Icon(
              _isMushafMode ? Icons.view_agenda_rounded : Icons.menu_book_rounded,
              color: accentColor,
            ),
            onPressed: () {
              setState(() => _isMushafMode = !_isMushafMode);
              _repo.updateReaderPrefs(isMushafMode: _isMushafMode);
            },
          ),
          IconButton(
            tooltip: 'Apparence & Récitateur',
            icon: Icon(Icons.tune_rounded, color: primaryText),
            onPressed: _openDisplaySettingsSheet,
          ),
        ],
      ),
      body: Column(
        children: [
          // Subtle Reading Progress Bar
          LinearProgressIndicator(
            value: _scrollProgress,
            minHeight: 2.5,
            backgroundColor: primaryText.withValues(alpha: 0.08),
            color: accentColor,
          ),

          Expanded(
            child: FutureBuilder<List<Map<String, String>>>(
              future: _versesFuture,
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return Center(
                    child: CircularProgressIndicator(color: accentColor),
                  );
                }
                if (snap.hasError || !snap.hasData) {
                  return Center(
                    child: ElevatedButton(
                      onPressed: () => setState(() {
                        _versesFuture = _repo.fetchSurahVerses(widget.surah.number);
                      }),
                      child: const Text('Réessayer'),
                    ),
                  );
                }

                final verses = snap.data!;
                _loadedVerses = verses;
                _maybeScrollToHighlight(verses.length);

                return _isMushafMode
                    ? _buildMushafView(verses, primaryText, secondaryText, accentColor, isSepia)
                    : _buildVerseByVerseView(
                        verses, primaryText, secondaryText, accentColor, isSepia);
              },
            ),
          ),

          // Continuous Audio Mini-Bar
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: BoxDecoration(
              color: isSepia ? const Color(0xFFEBE1CC) : const Color(0xFF0A162F),
              border: Border(
                top: BorderSide(color: primaryText.withValues(alpha: 0.1)),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      if (_playingVerseIndex != null) {
                        _togglePlayVerse(_playingVerseIndex!);
                      } else if (_loadedVerses.isNotEmpty) {
                        _playVerseAtIndex(0);
                      }
                    },
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSepia ? accentColor : Sami3aColors.shazamBlue,
                      ),
                      child: Icon(
                        _isAudioPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _playingVerseIndex != null
                              ? 'Verset ${_playingVerseIndex! + 1} / ${_loadedVerses.length}'
                              : 'Écouter la sourate verset par verset',
                          style: TextStyle(
                            color: primaryText,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          '${_activeReciter.name}${_continuousAudio ? ' · Continu' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: secondaryText,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_playingVerseIndex != null)
                    IconButton(
                      icon: Icon(Icons.stop_rounded, color: secondaryText),
                      onPressed: _stopAudio,
                    ),
                  TextButton(
                    onPressed: _openDisplaySettingsSheet,
                    child: Text(
                      _activeReciter.shortName,
                      style: TextStyle(color: accentColor, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBasmalaHeader(Color primaryText, Color accentColor, bool isSepia) {
    // Surah 9 (At-Tawbah) has no Basmala; Surah 1 has Basmala as verse 1
    if (widget.surah.number == 9 || widget.surah.number == 1) {
      return const SizedBox(height: 8);
    }
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: isSepia
            ? accentColor.withValues(alpha: 0.08)
            : Sami3aColors.shazamBlue.withValues(alpha: 0.14),
        border: Border.all(color: accentColor.withValues(alpha: 0.35)),
      ),
      child: Text(
        'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        style: Sami3aTypography.quran(
          fontSize: 28,
          color: accentColor,
          fontWeight: FontWeight.w700,
          height: 1.5,
        ),
      ),
    );
  }

  Widget _buildMushafView(
    List<Map<String, String>> verses,
    Color primaryText,
    Color secondaryText,
    Color accentColor,
    bool isSepia,
  ) {
    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 36),
      children: [
        _buildBasmalaHeader(primaryText, accentColor, isSepia),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: isSepia
                ? const Color(0xFFFCF7EB)
                : Colors.white.withValues(alpha: 0.04),
            border: Border.all(color: accentColor.withValues(alpha: 0.25)),
          ),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: RichText(
              textAlign: TextAlign.justify,
              text: TextSpan(
                children: List.generate(verses.length, (i) {
                  final v = verses[i];
                  final ayahNum = int.tryParse(v['numberInSurah'] ?? '') ?? (i + 1);
                  final isCurrent =
                      _playingVerseIndex == i || widget.highlightAyahNumber == ayahNum;
                  return TextSpan(
                    children: [
                      TextSpan(
                        text: '${v['ar'] ?? ''} ',
                        recognizer: TapGestureRecognizer()
                          ..onTap = () => _openVerseDetailModal(i),
                        style: Sami3aTypography.quran(
                          fontSize: _arabicFontSize,
                          color: isCurrent ? accentColor : primaryText,
                          height: 2.15,
                        ),
                      ),
                      TextSpan(
                        text: '﴿${_toArabicIndicDigits(ayahNum)}﴾ ',
                        recognizer: TapGestureRecognizer()
                          ..onTap = () => _openVerseDetailModal(i),
                        style: Sami3aTypography.quran(
                          fontSize: _arabicFontSize * 0.72,
                          color: accentColor,
                          fontWeight: FontWeight.w700,
                          height: 2.15,
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(
            'Touchez n\'importe quel verset pour écouter, lire la traduction ou le Tafsir.',
            textAlign: TextAlign.center,
            style: TextStyle(color: secondaryText, fontSize: 12),
          ),
        ),
        _buildSurahNavFooter(primaryText, accentColor),
      ],
    );
  }

  Widget _buildVerseByVerseView(
    List<Map<String, String>> verses,
    Color primaryText,
    Color secondaryText,
    Color accentColor,
    bool isSepia,
  ) {
    return ListView.builder(
      controller: _scrollController,
      cacheExtent: 700,
      padding: const EdgeInsets.only(bottom: 30),
      itemCount: verses.length + 2,
      itemBuilder: (_, rawIndex) {
        if (rawIndex == 0) {
          return _buildBasmalaHeader(primaryText, accentColor, isSepia);
        }
        if (rawIndex == verses.length + 1) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _buildSurahNavFooter(primaryText, accentColor),
          );
        }

        final i = rawIndex - 1;
        final v = verses[i];
        final ayahNum = int.tryParse(v['numberInSurah'] ?? '') ?? (i + 1);
        final isHighlighted = widget.highlightAyahNumber == ayahNum;
        final isPlaying = _playingVerseIndex == i && _isAudioPlaying;

        final cardBg = isSepia
            ? (isHighlighted || isPlaying
                ? const Color(0xFFF2E4C8)
                : const Color(0xFFFCF7EB))
            : null;

        final content = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: (isHighlighted || isPlaying ? accentColor : Sami3aColors.shazamBlue)
                        .withValues(alpha: 0.18),
                  ),
                  child: Text(
                    'Verset $ayahNum',
                    style: TextStyle(
                      color: isHighlighted || isPlaying
                          ? accentColor
                          : (isSepia ? accentColor : Sami3aColors.shazamBlueBright),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Tafsir & détails',
                  icon: Icon(Icons.menu_book_outlined,
                      color: secondaryText, size: 19),
                  onPressed: () => _openVerseDetailModal(i),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Écouter ce verset',
                  icon: Icon(
                    isPlaying
                        ? Icons.pause_circle_filled_rounded
                        : Icons.play_circle_outline_rounded,
                    color: isPlaying ? Sami3aColors.emerald : secondaryText,
                    size: 24,
                  ),
                  onPressed: () => _togglePlayVerse(i),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.copy_rounded, color: secondaryText, size: 18),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(
                      text:
                          '${v['ar']}\n${v['fr']}\n— Sourate ${widget.surah.englishName}, verset $ayahNum',
                    ));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Verset copié'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              v['ar'] ?? '',
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              style: Sami3aTypography.quran(
                fontSize: _arabicFontSize,
                color: primaryText,
                height: 2.05,
              ),
            ),
            if (_showPhonetic && (v['ph']?.isNotEmpty ?? false)) ...[
              Divider(color: primaryText.withValues(alpha: 0.1), height: 22),
              Text(
                v['ph']!,
                style: TextStyle(
                  color: isSepia ? const Color(0xFF285C8A) : Sami3aColors.shazamCyan,
                  fontStyle: FontStyle.italic,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
            ],
            if (_showFrench && (v['fr']?.isNotEmpty ?? false)) ...[
              const SizedBox(height: 8),
              Text(
                v['fr']!,
                style: TextStyle(
                  color: secondaryText,
                  fontSize: 14.5,
                  height: 1.5,
                ),
              ),
            ],
          ],
        );

        if (isSepia) {
          return GestureDetector(
            onTap: () {
              _repo.updateLastRead(widget.surah, ayahNum);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Marque-page enregistré : verset $ayahNum'),
                  duration: const Duration(seconds: 1),
                ),
              );
            },
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: (isHighlighted || isPlaying ? accentColor : primaryText)
                      .withValues(alpha: isHighlighted || isPlaying ? 0.55 : 0.12),
                ),
              ),
              child: content,
            ),
          );
        }

        return GlassCard(
          onTap: () {
            _repo.updateLastRead(widget.surah, ayahNum);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Marque-page enregistré : verset $ayahNum'),
                duration: const Duration(seconds: 1),
              ),
            );
          },
          isHighlighted: isHighlighted || isPlaying,
          highlightColor: isHighlighted ? Sami3aColors.gold : Sami3aColors.shazamBlueBright,
          padding: const EdgeInsets.all(18),
          child: content,
        );
      },
    );
  }

  Widget _buildSurahNavFooter(Color primaryText, Color accentColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (widget.surah.number > 1)
            OutlinedButton.icon(
              onPressed: () => _openAdjacentSurah(widget.surah.number - 1),
              style: OutlinedButton.styleFrom(
                foregroundColor: primaryText,
                side: BorderSide(color: primaryText.withValues(alpha: 0.2)),
              ),
              icon: const Icon(Icons.arrow_back_rounded, size: 17),
              label: const Text('Sourate préc.'),
            )
          else
            const SizedBox(),
          if (widget.surah.number < 114)
            ElevatedButton.icon(
              onPressed: () => _openAdjacentSurah(widget.surah.number + 1),
              style: ElevatedButton.styleFrom(
                backgroundColor: Sami3aColors.shazamBlue,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.arrow_forward_rounded, size: 17),
              label: const Text('Sourate suiv.'),
            ),
        ],
      ),
    );
  }
}
