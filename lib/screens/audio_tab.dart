import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/quran_models.dart';
import '../services/quran_repository.dart';
import '../theme/sami3a_theme.dart';

/// Upgraded Audio / Récitateurs tab featuring ALL 248+ official MP3Quran reciters,
/// 315+ Riwayat/Moshafs (Hafs, Warsh, Qalun, Mujawwad, Murattal), favorites,
/// instant French/Arabic search, and a full-featured player with live verses & sleep timer.
class AudioTab extends StatefulWidget {
  const AudioTab({super.key});

  @override
  State<AudioTab> createState() => _AudioTabState();
}

class _AudioTabState extends State<AudioTab> {
  final QuranRepository _repo = QuranRepository.instance;
  final TextEditingController _searchCtrl = TextEditingController();

  late Future<List<ReciterInfo>> _recitersFuture;
  String _query = '';
  String _filter = 'all'; // all, favorites, complete, hafs, warsh, mujawwad

  static const List<int> _featuredReciterIds = [
    123, // Mishary Al Afasi
    54,  // Abderrahmane Soudais
    102, // Maher Al Meaqli
    92,  // Yasser Al Doussari
    118, // Mahmoud Khalil Al-Hussary
    112, // Mohamed Seddik El Manchaoui
    51,  // Abdelbassit Abdelsamad
    253, // Islâm Subhî
    80,  // Omar Al Kazabri (Warsh)
    30,  // Saad El Ghamidi
    31,  // Saoud Al Cherim
    86,  // Naser Al Qattami
  ];

  @override
  void initState() {
    super.initState();
    _repo.addListener(_onRepoUpdate);
    _recitersFuture = _repo.fetchAllReciters();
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

  void _refreshCatalog() {
    setState(() {
      _recitersFuture = _repo.fetchAllReciters(refreshFromApi: true);
    });
  }

  List<ReciterInfo> _extractFeatured(List<ReciterInfo> all) {
    final byId = {for (final r in all) r.id: r};
    return _featuredReciterIds.map((id) => byId[id]).whereType<ReciterInfo>().toList();
  }

  static String _foldLatin(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[àáâä]'), 'a')
      .replaceAll(RegExp(r'[èéêë]'), 'e')
      .replaceAll(RegExp(r'[ìíîï]'), 'i')
      .replaceAll(RegExp(r'[òóôö]'), 'o')
      .replaceAll(RegExp(r'[ùúûü]'), 'u')
      .replaceAll('ç', 'c');

  Future<void> _resumeLastListened(List<ReciterInfo> all) async {
    final last = _repo.lastListened;
    if (last == null) return;
    final reciter = all.where((r) => r.id == last.reciterId).firstOrNull;
    if (reciter == null) return;
    final surahs = await _repo.fetchSurahs();
    if (!mounted) return;
    final moshaf = reciter.primaryMoshaf;
    final availableSurahs = surahs
        .where((s) => moshaf.availableSurahs.isEmpty || moshaf.availableSurahs.contains(s.number))
        .toList();
    if (availableSurahs.isEmpty) return;
    final idx = availableSurahs.indexWhere((s) => s.number == last.surahNumber);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FullPlayerScreen(
          reciter: reciter,
          moshaf: moshaf,
          surahs: availableSurahs,
          initialIndex: idx >= 0 ? idx : 0,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: FutureBuilder<List<ReciterInfo>>(
          future: _recitersFuture,
          builder: (context, snap) {
            final all = snap.data ?? const <ReciterInfo>[];
            final featured = _extractFeatured(all);

            final filtered = all.where((r) {
              if (_filter == 'favorites' && !_repo.isFavoriteReciter(r.id)) return false;
              if (_filter == 'complete' && !r.hasCompleteQuran) return false;
              if (_filter == 'hafs' && !r.hasHafs) return false;
              if (_filter == 'warsh' && !r.hasWarsh) return false;
              if (_filter == 'mujawwad' && !r.hasMujawwad) return false;

              if (_query.isEmpty) return true;
              final q = _foldLatin(_query);
              return _foldLatin(r.name).contains(q) ||
                  r.nameArabic.contains(_query) ||
                  r.moshafs.any((m) => _foldLatin(m.name).contains(q));
            }).toList();

            // Pin favorite reciters at the top when browsing all
            if (_filter == 'all' && _query.isEmpty && _repo.favoriteReciterIds.isNotEmpty) {
              filtered.sort((a, b) {
                final fa = _repo.isFavoriteReciter(a.id) ? 0 : 1;
                final fb = _repo.isFavoriteReciter(b.id) ? 0 : 1;
                if (fa != fb) return fa.compareTo(fb);
                return a.name.toLowerCase().compareTo(b.name.toLowerCase());
              });
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 14, 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Écouter',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              all.isNotEmpty
                                  ? '${all.length} récitateurs officiels · Hafs, Warsh, Qalun & Mujawwad'
                                  : 'Chargement du catalogue complet…',
                              style: const TextStyle(
                                color: Sami3aColors.textMuted,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Actualiser depuis MP3Quran',
                        onPressed: _refreshCatalog,
                        icon: const Icon(Icons.sync_rounded, color: Sami3aColors.shazamCyan),
                      ),
                    ],
                  ),
                ),

                // Resume Last Listened Banner
                if (_repo.lastListened != null && all.isNotEmpty)
                  GlassCard(
                    isHighlighted: true,
                    highlightColor: Sami3aColors.shazamBlueBright,
                    margin: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    onTap: () => _resumeLastListened(all),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Sami3aColors.shazamBlue.withValues(alpha: 0.3),
                          ),
                          child: const Icon(Icons.play_arrow_rounded,
                              color: Colors.white, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'REPRENDRE L\'ÉCOUTE',
                                style: TextStyle(
                                  color: Sami3aColors.shazamCyan,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              Text(
                                '${_repo.lastListened!.surahName} · ${_repo.lastListened!.reciterName}',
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
                  ),

                // Search Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Rechercher parmi ${all.length} récitateurs (ex: Warsh, Husary, الحصري)…',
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

                // Riwaya & Favorites Filter Strip
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      _AudioFilterChip(
                        label: 'Tous (${all.length})',
                        selected: _filter == 'all',
                        onTap: () => setState(() => _filter = 'all'),
                      ),
                      _AudioFilterChip(
                        label: 'Favoris (${_repo.favoriteReciterIds.length})',
                        selected: _filter == 'favorites',
                        onTap: () => setState(() => _filter = 'favorites'),
                      ),
                      _AudioFilterChip(
                        label: 'Complets (114)',
                        selected: _filter == 'complete',
                        onTap: () => setState(() => _filter = 'complete'),
                      ),
                      _AudioFilterChip(
                        label: 'Hafs',
                        selected: _filter == 'hafs',
                        onTap: () => setState(() => _filter = 'hafs'),
                      ),
                      _AudioFilterChip(
                        label: 'Warsh',
                        selected: _filter == 'warsh',
                        onTap: () => setState(() => _filter = 'warsh'),
                      ),
                      _AudioFilterChip(
                        label: 'Mujawwad',
                        selected: _filter == 'mujawwad',
                        onTap: () => setState(() => _filter = 'mujawwad'),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 6),

                // Main Content
                Expanded(
                  child: snap.connectionState == ConnectionState.waiting && all.isEmpty
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: Sami3aColors.shazamBlueBright,
                          ),
                        )
                      : filtered.isEmpty
                          ? Center(
                              child: Text(
                                _filter == 'favorites'
                                    ? 'Touchez le cœur sur un récitateur pour l\'ajouter aux favoris.'
                                    : 'Aucun récitateur trouvé pour « $_query ».',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.white54),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.only(bottom: 105),
                              itemCount: filtered.length +
                                  (_filter == 'all' && _query.isEmpty && featured.isNotEmpty
                                      ? 1
                                      : 0),
                              itemBuilder: (ctx, rawIndex) {
                                final hasCarousel = _filter == 'all' &&
                                    _query.isEmpty &&
                                    featured.isNotEmpty;
                                if (hasCarousel && rawIndex == 0) {
                                  return _buildFeaturedCarousel(featured);
                                }
                                final reciter = filtered[hasCarousel ? rawIndex - 1 : rawIndex];
                                final isFav = _repo.isFavoriteReciter(reciter.id);
                                return _buildReciterCard(ctx, reciter, isFav);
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

  Widget _buildFeaturedCarousel(List<ReciterInfo> featured) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 8),
          child: Text(
            'INCONTOURNABLES',
            style: TextStyle(
              color: Sami3aColors.gold,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
        ),
        SizedBox(
          height: 124,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: featured.length,
            itemBuilder: (ctx, i) {
              final r = featured[i];
              return GestureDetector(
                onTap: () => Navigator.push(
                  ctx,
                  MaterialPageRoute(builder: (_) => AudioSurahList(reciter: r)),
                ),
                child: Container(
                  width: 148,
                  margin: const EdgeInsets.symmetric(horizontal: 5),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Sami3aColors.shazamBlue.withValues(alpha: 0.28),
                        Sami3aColors.bgCard.withValues(alpha: 0.9),
                      ],
                    ),
                    border: Border.all(
                      color: Sami3aColors.shazamBlueBright.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [
                                  Sami3aColors.shazamBlueBright,
                                  Sami3aColors.shazamBlueDeep,
                                ],
                              ),
                            ),
                            child: const Icon(Icons.graphic_eq_rounded,
                                color: Colors.white, size: 18),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              color: Colors.white.withValues(alpha: 0.1),
                            ),
                            child: Text(
                              '${r.maxSurahCount} s.',
                              style: const TextStyle(
                                color: Sami3aColors.goldSoft,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          if (r.nameArabic.isNotEmpty)
                            Text(
                              r.nameArabic,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textDirection: TextDirection.rtl,
                              style: Sami3aTypography.quran(
                                fontSize: 13.5,
                                color: Sami3aColors.shazamCyan,
                                height: 1.3,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 14, 20, 4),
          child: Text(
            'TOUS LES RÉCITATEURS',
            style: TextStyle(
              color: Sami3aColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReciterCard(BuildContext ctx, ReciterInfo reciter, bool isFav) {
    final badges = <String>[];
    if (reciter.hasWarsh) badges.add('Warsh');
    if (reciter.hasMujawwad) badges.add('Mujawwad');
    if (reciter.moshafs.length > 1) badges.add('${reciter.moshafs.length} versions');

    return GlassCard(
      onTap: () => Navigator.push(
        ctx,
        MaterialPageRoute(builder: (_) => AudioSurahList(reciter: reciter)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isFav
                    ? const [Sami3aColors.gold, Color(0xFFB57A10)]
                    : const [Sami3aColors.shazamBlueBright, Sami3aColors.shazamBlueDeep],
              ),
            ),
            child: Center(
              child: Text(
                reciter.name.isNotEmpty ? reciter.name[0].toUpperCase() : 'Q',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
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
                  reciter.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    if (reciter.nameArabic.isNotEmpty) ...[
                      Flexible(
                        child: Text(
                          reciter.nameArabic,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Sami3aTypography.quran(
                            fontSize: 14,
                            color: Sami3aColors.goldSoft,
                            height: 1.3,
                          ),
                        ),
                      ),
                      const Text(' · ', style: TextStyle(color: Colors.white38)),
                    ],
                    Text(
                      '${reciter.maxSurahCount} sourates',
                      style: const TextStyle(
                        color: Sami3aColors.textMuted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
                if (badges.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 5,
                    children: badges
                        .map((b) => Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                color: Sami3aColors.shazamBlue.withValues(alpha: 0.2),
                              ),
                              child: Text(
                                b,
                                style: const TextStyle(
                                  color: Sami3aColors.shazamCyan,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () {
              HapticFeedback.selectionClick();
              _repo.toggleFavoriteReciter(reciter.id);
            },
            icon: Icon(
              isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: isFav ? Sami3aColors.coral : Colors.white30,
              size: 21,
            ),
          ),
        ],
      ),
    );
  }
}

class _AudioFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _AudioFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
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
      ),
    );
  }
}

// ============================================================
// LISTE DES SOURATES D'UN RÉCITATEUR (AVEC SÉLECTEUR DE RIWAYA)
// ============================================================
class AudioSurahList extends StatefulWidget {
  final ReciterInfo reciter;
  const AudioSurahList({super.key, required this.reciter});

  @override
  State<AudioSurahList> createState() => _AudioSurahListState();
}

class _AudioSurahListState extends State<AudioSurahList> {
  late Future<List<SurahInfo>> _surahsFuture;
  int _selectedMoshafIdx = 0;
  String _query = '';

  List<ReciterMoshaf> get _moshafs => widget.reciter.moshafs.isNotEmpty
      ? widget.reciter.moshafs
      : [widget.reciter.primaryMoshaf];

  ReciterMoshaf get _activeMoshaf => _moshafs[_selectedMoshafIdx];

  @override
  void initState() {
    super.initState();
    _surahsFuture = QuranRepository.instance.fetchSurahs();
  }

  @override
  Widget build(BuildContext context) {
    final repo = QuranRepository.instance;
    final isFav = repo.isFavoriteReciter(widget.reciter.id);

    return Scaffold(
      backgroundColor: Sami3aColors.bgDeep,
      appBar: AppBar(
        title: Column(
          children: [
            Text(
              widget.reciter.name,
              style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
            ),
            if (widget.reciter.nameArabic.isNotEmpty)
              Text(
                widget.reciter.nameArabic,
                style: Sami3aTypography.quran(
                  fontSize: 14,
                  color: Sami3aColors.goldSoft,
                  height: 1.2,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: isFav ? Sami3aColors.coral : Colors.white70,
            ),
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => repo.toggleFavoriteReciter(widget.reciter.id));
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Riwaya / Moshaf Selector when the reciter has multiple recordings
          if (_moshafs.length > 1)
            SizedBox(
              height: 44,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                itemCount: _moshafs.length,
                itemBuilder: (_, i) {
                  final m = _moshafs[i];
                  return _AudioFilterChip(
                    label: '${m.name} (${m.surahTotal})',
                    selected: _selectedMoshafIdx == i,
                    onTap: () => setState(() => _selectedMoshafIdx = i),
                  );
                },
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Text(
                '${_activeMoshaf.name} · ${_activeMoshaf.surahTotal} sourates disponibles',
                style: const TextStyle(color: Sami3aColors.shazamCyan, fontSize: 12),
              ),
            ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Filtrer une sourate (ex: Kahf, 36, الملك)…',
                hintStyle: const TextStyle(color: Sami3aColors.textMuted),
                prefixIcon:
                    const Icon(Icons.search_rounded, color: Sami3aColors.shazamBlueBright),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.07),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          Expanded(
            child: FutureBuilder<List<SurahInfo>>(
              future: _surahsFuture,
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: Sami3aColors.shazamBlueBright),
                  );
                }
                if (snap.hasError || !snap.hasData) {
                  return Center(
                    child: ElevatedButton(
                      onPressed: () => setState(() {
                        _surahsFuture = QuranRepository.instance.fetchSurahs();
                      }),
                      child: const Text('Réessayer'),
                    ),
                  );
                }

                final allowedSet = _activeMoshaf.availableSurahs.toSet();
                final availableSurahs = allowedSet.isEmpty
                    ? snap.data!
                    : snap.data!.where((s) => allowedSet.contains(s.number)).toList();

                final filtered = _query.isEmpty
                    ? availableSurahs
                    : availableSurahs
                        .where((s) =>
                            s.englishName.toLowerCase().contains(_query) ||
                            s.nameArabic.contains(_query) ||
                            '${s.number}' == _query)
                        .toList();

                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 30),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final surah = filtered[i];
                    final playIndex = availableSurahs.indexWhere((s) => s.number == surah.number);
                    return GlassCard(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                      onTap: () => Navigator.push(
                        ctx,
                        MaterialPageRoute(
                          builder: (_) => FullPlayerScreen(
                            reciter: widget.reciter,
                            moshaf: _activeMoshaf,
                            surahs: availableSurahs,
                            initialIndex: playIndex >= 0 ? playIndex : 0,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 34,
                            child: Text(
                              '${surah.number}',
                              style: const TextStyle(
                                color: Sami3aColors.shazamBlueBright,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  surah.englishName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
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
                              fontSize: 21,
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
    );
  }
}

// ============================================================
// LECTEUR AUDIO PLEIN ÉCRAN (PAROLES EN DIRECT + MINUTERIE + -10s/+10s)
// ============================================================
class FullPlayerScreen extends StatefulWidget {
  final ReciterInfo reciter;
  final ReciterMoshaf? moshaf;
  final List<SurahInfo> surahs;
  final int initialIndex;

  const FullPlayerScreen({
    super.key,
    required this.reciter,
    this.moshaf,
    required this.surahs,
    required this.initialIndex,
  });

  @override
  State<FullPlayerScreen> createState() => _FullPlayerScreenState();
}

class _FullPlayerScreenState extends State<FullPlayerScreen>
    with SingleTickerProviderStateMixin {
  final AudioPlayer _player = AudioPlayer();
  late AnimationController _waveController;

  late int _currentIndex;
  bool _isPlaying = false;
  bool _isBuffering = true;
  bool _isLooping = false;
  bool _showLyrics = false;
  double _playbackRate = 1.0;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;

  // Sleep Timer
  Timer? _sleepTimer;
  int _sleepSecondsRemaining = 0;
  bool _stopAtEndOfSurah = false;

  Future<List<Map<String, String>>>? _versesFuture;

  SurahInfo get _surah => widget.surahs[_currentIndex];
  ReciterMoshaf get _activeMoshaf => widget.moshaf ?? widget.reciter.primaryMoshaf;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.surahs.length - 1);
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();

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
          if (s == PlayerState.playing || s == PlayerState.paused || s == PlayerState.completed) {
            _isBuffering = false;
          }
        });
      }
    });
    _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      if (_stopAtEndOfSurah) {
        setState(() => _stopAtEndOfSurah = false);
        return;
      }
      if (_isLooping) {
        _playCurrent();
      } else if (_currentIndex + 1 < widget.surahs.length) {
        setState(() => _currentIndex++);
        _playCurrent();
      }
    });

    _playCurrent();
  }

  Future<void> _playCurrent() async {
    setState(() {
      _position = Duration.zero;
      _duration = Duration.zero;
      _isBuffering = true;
      _versesFuture = QuranRepository.instance.fetchSurahVerses(_surah.number);
    });

    QuranRepository.instance.updateLastListened(reciter: widget.reciter, surah: _surah);

    try {
      await _player.play(UrlSource(_activeMoshaf.surahAudioUrl(_surah.number)));
      await _player.setPlaybackRate(_playbackRate);
    } catch (_) {
      if (mounted) {
        setState(() => _isBuffering = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible de charger ce flux audio.')),
        );
      }
    }
  }

  Future<void> _cycleSpeed() async {
    const speeds = [0.75, 1.0, 1.25, 1.5];
    final nextIdx = (speeds.indexOf(_playbackRate) + 1) % speeds.length;
    setState(() => _playbackRate = speeds[nextIdx]);
    await _player.setPlaybackRate(_playbackRate);
  }

  void _seekRelative(int deltaSeconds) {
    final target = (_position.inSeconds + deltaSeconds)
        .clamp(0, _duration.inSeconds > 0 ? _duration.inSeconds : 0);
    _player.seek(Duration(seconds: target));
  }

  void _openSleepTimerSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Sami3aColors.bgNavy,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        void setMinutes(int mins) {
          _sleepTimer?.cancel();
          setState(() {
            _stopAtEndOfSurah = false;
            _sleepSecondsRemaining = mins * 60;
          });
          if (mins > 0) {
            _sleepTimer = Timer.periodic(const Duration(seconds: 1), (t) {
              if (!mounted) {
                t.cancel();
                return;
              }
              if (_sleepSecondsRemaining <= 1) {
                t.cancel();
                _player.pause();
                setState(() => _sleepSecondsRemaining = 0);
              } else {
                setState(() => _sleepSecondsRemaining--);
              }
            });
          }
          Navigator.pop(ctx);
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Minuterie de sommeil',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                for (final mins in const [15, 30, 45, 60])
                  ListTile(
                    leading: const Icon(Icons.bedtime_rounded, color: Sami3aColors.shazamCyan),
                    title: Text('$mins minutes', style: const TextStyle(color: Colors.white)),
                    onTap: () => setMinutes(mins),
                  ),
                ListTile(
                  leading: const Icon(Icons.stop_circle_outlined, color: Sami3aColors.gold),
                  title: const Text('À la fin de la sourate',
                      style: TextStyle(color: Colors.white)),
                  onTap: () {
                    _sleepTimer?.cancel();
                    setState(() {
                      _sleepSecondsRemaining = 0;
                      _stopAtEndOfSurah = true;
                    });
                    Navigator.pop(ctx);
                  },
                ),
                if (_sleepSecondsRemaining > 0 || _stopAtEndOfSurah)
                  ListTile(
                    leading: const Icon(Icons.close_rounded, color: Sami3aColors.coral),
                    title: const Text('Désactiver la minuterie',
                        style: TextStyle(color: Sami3aColors.coral)),
                    onTap: () => setMinutes(0),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _waveController.dispose();
    _player.dispose();
    super.dispose();
  }

  String _fmt(Duration d) {
    final hours = d.inHours;
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$mins:$secs' : '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final maxVal = _duration.inSeconds.toDouble();
    final curVal = _position.inSeconds.toDouble().clamp(0.0, maxVal > 0 ? maxVal : 1.0);
    final hasTimer = _sleepSecondsRemaining > 0 || _stopAtEndOfSurah;

    return Scaffold(
      backgroundColor: Sami3aColors.bgDeep,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0A2A66),
              Color(0xFF06132E),
              Sami3aColors.bgDeep,
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Column(
              children: [
                // Top Bar with Lyrics Toggle & Sleep Timer
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            _activeMoshaf.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (hasTimer)
                            Text(
                              _stopAtEndOfSurah
                                  ? 'Arrêt fin de sourate'
                                  : 'Sommeil : ${_fmt(Duration(seconds: _sleepSecondsRemaining))}',
                              style: const TextStyle(
                                color: Sami3aColors.gold,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Afficher les versets',
                      icon: Icon(
                        Icons.lyrics_rounded,
                        color: _showLyrics ? Sami3aColors.shazamCyan : Colors.white60,
                      ),
                      onPressed: () => setState(() => _showLyrics = !_showLyrics),
                    ),
                    IconButton(
                      tooltip: 'Minuterie de sommeil',
                      icon: Icon(
                        Icons.bedtime_rounded,
                        color: hasTimer ? Sami3aColors.gold : Colors.white60,
                      ),
                      onPressed: _openSleepTimerSheet,
                    ),
                  ],
                ),

                // Center Area: Artwork Card OR Live Scrolling Verses ("Paroles")
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    child: _showLyrics ? _buildLiveVersesView() : _buildArtworkView(),
                  ),
                ),

                Text(
                  '${_surah.number}. ${_surah.englishName}',
                  style: const TextStyle(
                    fontSize: 23,
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  widget.reciter.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    color: Sami3aColors.shazamCyan,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),

                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 4,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                  ),
                  child: Slider(
                    min: 0,
                    max: maxVal > 0 ? maxVal : 1.0,
                    value: curVal,
                    activeColor: Sami3aColors.shazamBlueBright,
                    inactiveColor: Colors.white24,
                    onChanged: maxVal > 0
                        ? (v) => _player.seek(Duration(seconds: v.toInt()))
                        : null,
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_fmt(_position),
                        style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    Text(_fmt(_duration),
                        style: const TextStyle(color: Colors.white54, fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 10),

                // Primary Transport Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.skip_previous_rounded, size: 32, color: Colors.white),
                      onPressed: _currentIndex > 0
                          ? () {
                              setState(() => _currentIndex--);
                              _playCurrent();
                            }
                          : null,
                    ),
                    IconButton(
                      icon: const Icon(Icons.replay_10_rounded, size: 28, color: Colors.white70),
                      onPressed: () => _seekRelative(-10),
                    ),
                    GestureDetector(
                      onTap: () => _isPlaying ? _player.pause() : _player.resume(),
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Sami3aColors.shazamBlue,
                          boxShadow: [
                            BoxShadow(
                              color: Sami3aColors.shazamBlue.withValues(alpha: 0.5),
                              blurRadius: 22,
                            ),
                          ],
                        ),
                        child: _isBuffering
                            ? const Padding(
                                padding: EdgeInsets.all(20),
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 3,
                                ),
                              )
                            : Icon(
                                _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                size: 40,
                                color: Colors.white,
                              ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.forward_10_rounded, size: 28, color: Colors.white70),
                      onPressed: () => _seekRelative(10),
                    ),
                    IconButton(
                      icon: const Icon(Icons.skip_next_rounded, size: 32, color: Colors.white),
                      onPressed: _currentIndex + 1 < widget.surahs.length
                          ? () {
                              setState(() => _currentIndex++);
                              _playCurrent();
                            }
                          : null,
                    ),
                  ],
                ),

                // Secondary Utility Row: Repeat · Lyrics pill · Speed
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.repeat_rounded,
                          color: _isLooping ? Sami3aColors.shazamCyan : Colors.white38,
                        ),
                        onPressed: () => setState(() => _isLooping = !_isLooping),
                      ),
                      TextButton.icon(
                        onPressed: () => setState(() => _showLyrics = !_showLyrics),
                        style: TextButton.styleFrom(
                          foregroundColor:
                              _showLyrics ? Sami3aColors.shazamCyan : Colors.white70,
                          backgroundColor: Colors.white.withValues(alpha: 0.08),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20)),
                        ),
                        icon: const Icon(Icons.auto_stories_rounded, size: 16),
                        label: Text(_showLyrics ? 'Masquer versets' : 'Lire en écoutant'),
                      ),
                      TextButton(
                        onPressed: _cycleSpeed,
                        style: TextButton.styleFrom(
                          foregroundColor: Sami3aColors.goldSoft,
                          minimumSize: const Size(44, 36),
                        ),
                        child: Text(
                          '${_playbackRate}x',
                          style: const TextStyle(fontWeight: FontWeight.w800),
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
    );
  }

  Widget _buildArtworkView() {
    return Center(
      key: const ValueKey('artwork'),
      child: Container(
        width: 236,
        height: 236,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Sami3aColors.shazamBlueBright,
              Sami3aColors.shazamBlueDeep,
              Color(0xFF04102E),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Sami3aColors.shazamBlue.withValues(alpha: 0.4),
              blurRadius: 40,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: IslamicStarPatternPainter(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _surah.nameArabic,
                    style: Sami3aTypography.quran(
                      color: Sami3aColors.goldSoft,
                      fontSize: 38,
                      fontWeight: FontWeight.bold,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 12),
                  AnimatedBuilder(
                    animation: _waveController,
                    builder: (_, _) => AudioEqualizerBars(
                      level: _isPlaying ? 0.85 : 0.1,
                      active: _isPlaying,
                      phase: _waveController.value,
                      barCount: 9,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLiveVersesView() {
    return FutureBuilder<List<Map<String, String>>>(
      key: const ValueKey('lyrics'),
      future: _versesFuture,
      builder: (ctx, snap) {
        if (!snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Sami3aColors.shazamCyan),
          );
        }
        final verses = snap.data!;
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: Colors.white.withValues(alpha: 0.06),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: verses.length,
            separatorBuilder: (_, _) => const Divider(color: Colors.white10, height: 22),
            itemBuilder: (_, i) {
              final v = verses[i];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${v['ar'] ?? ''} ﴿${v['numberInSurah']}﴾',
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    style: Sami3aTypography.quran(
                      fontSize: 24,
                      color: Colors.white,
                      height: 1.95,
                    ),
                  ),
                  if ((v['fr'] ?? '').isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      v['fr']!,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        );
      },
    );
  }
}
