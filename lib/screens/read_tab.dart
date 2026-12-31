import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/quran_models.dart';
import '../services/quran_repository.dart';
import '../theme/sami3a_theme.dart';

/// Upgraded Bibliothèque / Lire tab with real-time search and revelation filters.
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
  String _filter = 'all'; // 'all', 'meccan', 'medinan'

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
      _surahsFuture = QuranRepository.instance.fetchSurahs();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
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
                          '114 sourates · Arabe, phonétique & français',
                          style: TextStyle(color: Sami3aColors.textMuted, fontSize: 13),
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
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                onTap: () {
                  final lr = _repo.lastRead!;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ReaderScreen(
                        surah: SurahInfo(
                          number: lr.surahNumber,
                          nameArabic: lr.surahArabicName,
                          englishName: lr.surahEnglishName,
                        ),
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
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Sourate ${_repo.lastRead!.surahEnglishName} • Verset ${_repo.lastRead!.ayahNumber}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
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

            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Rechercher une sourate (ex: Fatiha, 36, الكهف)…',
                  hintStyle: const TextStyle(color: Sami3aColors.textMuted, fontSize: 14),
                  prefixIcon: const Icon(Icons.search_rounded, color: Sami3aColors.shazamBlueBright),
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
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(color: Sami3aColors.shazamBlueBright, width: 1.5),
                  ),
                ),
              ),
            ),

            // Filter Pills
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  _FilterChip(
                    label: 'Toutes (114)',
                    selected: _filter == 'all',
                    onTap: () => setState(() => _filter = 'all'),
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

            // Surahs List
            Expanded(
              child: FutureBuilder<List<SurahInfo>>(
                future: _surahsFuture,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: Sami3aColors.shazamBlueBright),
                    );
                  }
                  if (snap.hasError || !snap.hasData) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.wifi_off_rounded, size: 48, color: Colors.white38),
                            const SizedBox(height: 12),
                            const Text(
                              'Impossible de charger les sourates',
                              style: TextStyle(color: Colors.white70, fontSize: 16),
                            ),
                            const SizedBox(height: 14),
                            ElevatedButton.icon(
                              onPressed: _retry,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Sami3aColors.shazamBlue,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Réessayer'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final filtered = snap.data!.where((s) {
                    if (_filter == 'meccan' && !s.isMeccan) return false;
                    if (_filter == 'medinan' && s.isMeccan) return false;
                    if (_query.isEmpty) return true;
                    return s.englishName.toLowerCase().contains(_query) ||
                        s.nameArabic.contains(_query) ||
                        s.englishNameTranslation.toLowerCase().contains(_query) ||
                        '${s.number}' == _query;
                  }).toList();

                  if (filtered.isEmpty) {
                    return const Center(
                      child: Text(
                        'Aucune sourate ne correspond à votre recherche.',
                        style: TextStyle(color: Colors.white54),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.only(top: 6, bottom: 100),
                    itemCount: filtered.length,
                    itemBuilder: (ctx, i) {
                      final surah = filtered[i];
                      return GlassCard(
                        onTap: () => Navigator.push(
                          ctx,
                          MaterialPageRoute(
                            builder: (_) => ReaderScreen(surah: surah),
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(13),
                                gradient: LinearGradient(
                                  colors: [
                                    Sami3aColors.shazamBlue.withValues(alpha: 0.35),
                                    Sami3aColors.shazamBlueDeep.withValues(alpha: 0.2),
                                  ],
                                ),
                                border: Border.all(
                                  color: Sami3aColors.shazamBlueBright.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  '${surah.number}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    surah.englishName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${surah.revelationLabelFr} · ${surah.numberOfAyahs} versets',
                                    style: const TextStyle(
                                      color: Sami3aColors.textMuted,
                                      fontSize: 12,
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
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: selected
              ? Sami3aColors.shazamBlue
              : Colors.white.withValues(alpha: 0.06),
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

/// Full Surah Reader with Arabic font scaling, phonetic/French toggles,
/// per-verse audio playback, and highlighted jump-to-verse from Sami3a matches.
class ReaderScreen extends StatefulWidget {
  final SurahInfo surah;
  final int? highlightAyahNumber;

  const ReaderScreen({
    super.key,
    required this.surah,
    this.highlightAyahNumber,
  });

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late Future<List<Map<String, String>>> _versesFuture;
  final AudioPlayer _ayahPlayer = AudioPlayer();
  final ScrollController _scrollController = ScrollController();

  late double _arabicFontSize;
  late bool _showPhonetic;
  late bool _showFrench;
  int? _playingAyahGlobal;
  bool _hasAutoScrolled = false;

  @override
  void initState() {
    super.initState();
    final repo = QuranRepository.instance;
    _arabicFontSize = repo.readerFontSize;
    _showPhonetic = repo.readerShowPhonetic;
    _showFrench = repo.readerShowFrench;
    _versesFuture = repo.fetchSurahVerses(widget.surah.number);
    repo.updateLastRead(widget.surah, widget.highlightAyahNumber ?? 1);
    _ayahPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingAyahGlobal = null);
    });
  }

  @override
  void dispose() {
    _ayahPlayer.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _togglePlayAyah(int globalNum) async {
    if (_playingAyahGlobal == globalNum) {
      await _ayahPlayer.stop();
      if (mounted) setState(() => _playingAyahGlobal = null);
      return;
    }
    setState(() => _playingAyahGlobal = globalNum);
    final url = 'https://cdn.islamic.network/quran/audio/128/ar.alafasy/$globalNum.mp3';
    try {
      await _ayahPlayer.play(UrlSource(url));
    } catch (_) {
      if (mounted) {
        setState(() => _playingAyahGlobal = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible de lire l\'audio de ce verset')),
        );
      }
    }
  }

  void _maybeScrollToHighlight(int totalCount) {
    if (_hasAutoScrolled || widget.highlightAyahNumber == null) return;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Sami3aColors.bgDeep,
      appBar: AppBar(
        title: Column(
          children: [
            Text(
              widget.surah.englishName,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            Text(
              widget.surah.nameArabic,
              style: const TextStyle(color: Sami3aColors.goldSoft, fontSize: 13),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Réduire la taille',
            icon: const Icon(Icons.text_decrease_rounded, size: 20),
            onPressed: () {
              final next = (_arabicFontSize - 2).clamp(20.0, 44.0);
              setState(() => _arabicFontSize = next);
              QuranRepository.instance.updateReaderPrefs(fontSize: next);
            },
          ),
          IconButton(
            tooltip: 'Agrandir la taille',
            icon: const Icon(Icons.text_increase_rounded, size: 20),
            onPressed: () {
              final next = (_arabicFontSize + 2).clamp(20.0, 44.0);
              setState(() => _arabicFontSize = next);
              QuranRepository.instance.updateReaderPrefs(fontSize: next);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Compact display toggles bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _FilterChip(
                  label: 'Phonétique',
                  selected: _showPhonetic,
                  onTap: () {
                    setState(() => _showPhonetic = !_showPhonetic);
                    QuranRepository.instance.updateReaderPrefs(showPhonetic: _showPhonetic);
                  },
                ),
                const SizedBox(width: 10),
                _FilterChip(
                  label: 'Traduction FR',
                  selected: _showFrench,
                  onTap: () {
                    setState(() => _showFrench = !_showFrench);
                    QuranRepository.instance.updateReaderPrefs(showFrench: _showFrench);
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, String>>>(
              future: _versesFuture,
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: Sami3aColors.shazamBlueBright),
                  );
                }
                if (snap.hasError || !snap.hasData) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline_rounded, color: Colors.white38, size: 46),
                        const SizedBox(height: 10),
                        const Text(
                          'Erreur lors du chargement de la sourate',
                          style: TextStyle(color: Colors.white60),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () => setState(() {
                            _versesFuture = QuranRepository.instance
                                .fetchSurahVerses(widget.surah.number);
                          }),
                          child: const Text('Réessayer'),
                        ),
                      ],
                    ),
                  );
                }

                final verses = snap.data!;
                _maybeScrollToHighlight(verses.length);

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.only(bottom: 40),
                  itemCount: verses.length,
                  itemBuilder: (_, i) {
                    final v = verses[i];
                    final ayahNum = int.tryParse(v['numberInSurah'] ?? '') ?? (i + 1);
                    final globalNum = int.tryParse(v['globalNumber'] ?? '') ?? 0;
                    final isHighlighted = widget.highlightAyahNumber == ayahNum;
                    final isPlaying = _playingAyahGlobal == globalNum && globalNum > 0;

                    return GlassCard(
                      onTap: () {
                        QuranRepository.instance.updateLastRead(widget.surah, ayahNum);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Marque-page enregistré : verset $ayahNum'),
                            duration: const Duration(seconds: 1),
                          ),
                        );
                      },
                      isHighlighted: isHighlighted || isPlaying,
                      highlightColor: isHighlighted
                          ? Sami3aColors.gold
                          : Sami3aColors.shazamBlueBright,
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  color: (isHighlighted
                                          ? Sami3aColors.gold
                                          : Sami3aColors.shazamBlue)
                                      .withValues(alpha: 0.2),
                                ),
                                child: Text(
                                  'Verset $ayahNum',
                                  style: TextStyle(
                                    color: isHighlighted
                                        ? Sami3aColors.gold
                                        : Sami3aColors.shazamBlueBright,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (isHighlighted) ...[
                                const SizedBox(width: 8),
                                const Text(
                                  '• Identifié par Sami3a',
                                  style: TextStyle(
                                    color: Sami3aColors.goldSoft,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                              const Spacer(),
                              if (globalNum > 0)
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    isPlaying
                                        ? Icons.stop_circle_rounded
                                        : Icons.play_circle_outline_rounded,
                                    color: isPlaying
                                        ? Sami3aColors.emerald
                                        : Colors.white60,
                                    size: 24,
                                  ),
                                  onPressed: () => _togglePlayAyah(globalNum),
                                  tooltip: 'Écouter ce verset',
                                ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.copy_rounded,
                                    color: Colors.white38, size: 18),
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
                              color: Colors.white,
                              height: 2.0,
                            ),
                          ),
                          if (_showPhonetic && (v['ph']?.isNotEmpty ?? false)) ...[
                            const Divider(color: Colors.white10, height: 22),
                            Text(
                              v['ph']!,
                              style: const TextStyle(
                                color: Sami3aColors.shazamCyan,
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
                              style: const TextStyle(
                                color: Sami3aColors.textSecondary,
                                fontSize: 14.5,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
