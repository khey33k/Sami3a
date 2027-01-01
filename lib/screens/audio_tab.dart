import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/live_radios.dart';
import '../data/spiritual_playlists.dart';
import '../models/quran_models.dart';
import '../services/audio_player_controller.dart';
import '../services/quran_repository.dart';
import '../services/tajwid_highlighter.dart';
import '../theme/sami3a_theme.dart';
import '../widgets/mini_player_bar.dart';
import '../widgets/reciter_avatar.dart';
import '../widgets/verse_share_sheet.dart';
import 'driving_mode_screen.dart';
import 'replay_stats_screen.dart';

/// Rich curated Apple-Music-style ambient palettes mapped deterministically per Surah / Reciter.
List<Color> surahPalette(int seed) {
  const palettes = [
    [Color(0xFF0088FF), Color(0xFF003B99), Color(0xFF040D24)],
    [Color(0xFF00A878), Color(0xFF045B4D), Color(0xFF031718)],
    [Color(0xFF5B4BDB), Color(0xFF2B1C75), Color(0xFF09071F)],
    [Color(0xFFD97724), Color(0xFF7D340C), Color(0xFF1A0B05)],
    [Color(0xFF1B8FB5), Color(0xFF0A4766), Color(0xFF041421)],
    [Color(0xFF9C356C), Color(0xFF4D153B), Color(0xFF160613)],
  ];
  return palettes[seed.abs() % palettes.length];
}

/// Apple-Music-inspired Audio / Écouter tab featuring ALL 248 official MP3Quran reciters,
/// 315+ Riwayat/Moshafs, dynamic album-art featured cards, persistent favorites, and instant search.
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
  String _filter = 'all';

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

  Future<void> _playPlaylist(SpiritualPlaylist playlist, List<ReciterInfo> all) async {
    if (all.isEmpty) return;
    final reciter = all.where((r) => r.id == playlist.reciterId).firstOrNull ?? all.first;
    final allSurahs = await _repo.fetchSurahs();
    if (!mounted) return;
    final byNum = {for (final s in allSurahs) s.number: s};
    final queue = playlist.surahNumbers.map((n) => byNum[n]).whereType<SurahInfo>().toList();
    if (queue.isEmpty) return;
    HapticFeedback.selectionClick();
    Navigator.push(
      context,
      AppleSheetRoute(
        builder: (_) => FullPlayerScreen(
          reciter: reciter,
          moshaf: reciter.primaryMoshaf,
          surahs: queue,
          initialIndex: 0,
        ),
      ),
    );
  }

  void _openCreatePlaylistSheet(List<ReciterInfo> all) {
    if (all.isEmpty) return;
    final titleCtrl = TextEditingController();
    ReciterInfo selectedReciter =
        all.where((r) => r.id == 123).firstOrNull ?? all.first;
    final selectedSurahs = <int>{18, 67, 112};
    const quickChoices = [
      (1, 'Al-Faatiha'),
      (2, 'Al-Baqara'),
      (18, 'Al-Kahf'),
      (19, 'Maryam'),
      (32, 'As-Sajda'),
      (36, 'Yaseen'),
      (55, 'Ar-Rahmaan'),
      (56, 'Al-Waaqia'),
      (67, 'Al-Mulk'),
      (78, 'An-Naba'),
      (93, 'Ad-Dhuhaa'),
      (112, 'Al-Ikhlaas'),
      (113, 'Al-Falaq'),
      (114, 'An-Naas'),
    ];
    final featuredReciters = _extractFeatured(all);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Sami3aColors.bgNavy,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              14,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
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
                    'Nouvelle playlist spirituelle',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Nom (ex: Trajet matin, Nuit du vendredi…)',
                      hintStyle: const TextStyle(color: Sami3aColors.textMuted),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.08),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'RÉCITATEUR',
                    style: TextStyle(
                      color: Sami3aColors.shazamCyan,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 68,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: featuredReciters.length,
                      itemBuilder: (_, i) {
                        final r = featuredReciters[i];
                        final sel = r.id == selectedReciter.id;
                        return Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: GestureDetector(
                            onTap: () => setModalState(() => selectedReciter = r),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ReciterAvatar(
                                  reciter: r,
                                  size: 46,
                                  circular: true,
                                  borderColor: sel ? Sami3aColors.shazamCyan : Colors.white24,
                                  borderWidth: sel ? 2.4 : 1.0,
                                ),
                                const SizedBox(height: 4),
                                SizedBox(
                                  width: 62,
                                  child: Text(
                                    r.name.split(' ').first,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: sel ? Sami3aColors.shazamCyan : Colors.white70,
                                      fontSize: 10.5,
                                      fontWeight: sel ? FontWeight.w800 : FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'SOURATES INCLUSES',
                    style: TextStyle(
                      color: Sami3aColors.gold,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 7,
                    runSpacing: 6,
                    children: quickChoices.map((pair) {
                      final active = selectedSurahs.contains(pair.$1);
                      return FilterChip(
                        label: Text('${pair.$1}. ${pair.$2}'),
                        selected: active,
                        onSelected: (v) {
                          setModalState(() {
                            if (v) {
                              selectedSurahs.add(pair.$1);
                            } else if (selectedSurahs.length > 1) {
                              selectedSurahs.remove(pair.$1);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Sami3aColors.shazamBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () async {
                      final name = titleCtrl.text.trim().isEmpty
                          ? 'Ma sélection (${selectedSurahs.length})'
                          : titleCtrl.text.trim();
                      final sortedSurahs = selectedSurahs.toList()..sort();
                      final pl = SpiritualPlaylist(
                        id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
                        title: name,
                        subtitle: '${selectedReciter.name} · ${sortedSurahs.length} sourates',
                        arabicTitle: selectedReciter.nameArabic.isNotEmpty
                            ? selectedReciter.nameArabic
                            : 'قائمتي',
                        icon: Icons.queue_music_rounded,
                        gradient: const [Color(0xFF0088FF), Color(0xFF003B99)],
                        reciterId: selectedReciter.id,
                        surahNumbers: sortedSurahs,
                        isUserCreated: true,
                      );
                      await _repo.addUserPlaylist(pl);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Créer la playlist'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openOfflineDownloadsSheet(List<ReciterInfo> all) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Sami3aColors.bgNavy,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => ListenableBuilder(
        listenable: _repo,
        builder: (_, _) {
          final items = _repo.downloadedSurahs;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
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
                  Row(
                    children: [
                      const Icon(Icons.offline_pin_rounded, color: Sami3aColors.emerald),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Écoute hors-ligne (${items.length})',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        '${_repo.totalOfflineSizeMb.toStringAsFixed(1)} Mo',
                        style: const TextStyle(
                          color: Sami3aColors.shazamCyan,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Touchez l\'icône de téléchargement dans la liste des sourates d\'un récitateur pour écouter sans réseau (mode avion).',
                    style: TextStyle(color: Sami3aColors.textMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  if (items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Text(
                        'Aucune sourate téléchargée pour le moment.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white54),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 340),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: items.length,
                        itemBuilder: (_, i) {
                          final e = items[i];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const CircleAvatar(
                              backgroundColor: Color(0x2200D68F),
                              child: Icon(Icons.play_arrow_rounded, color: Sami3aColors.emerald),
                            ),
                            title: Text(
                              '${e.surahNumber}. ${e.surahName}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              '${e.reciterName} · ${e.sizeMb.toStringAsFixed(1)} Mo',
                              style: const TextStyle(color: Colors.white60, fontSize: 12),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline_rounded,
                                  color: Sami3aColors.coral),
                              onPressed: () => _repo.removeDownloadedSurah(e),
                            ),
                            onTap: () async {
                              final reciter =
                                  all.where((r) => r.id == e.reciterId).firstOrNull;
                              final surahs = await _repo.fetchSurahs();
                              if (reciter == null || !mounted) return;
                              final moshaf = reciter.moshafs
                                      .where((m) => m.id == e.moshafId)
                                      .firstOrNull ??
                                  reciter.primaryMoshaf;
                              final idx =
                                  surahs.indexWhere((s) => s.number == e.surahNumber);
                              if (ctx.mounted) Navigator.pop(ctx);
                              Navigator.push(
                                context,
                                AppleSheetRoute(
                                  builder: (_) => FullPlayerScreen(
                                    reciter: reciter,
                                    moshaf: moshaf,
                                    surahs: surahs,
                                    initialIndex: idx >= 0 ? idx : 0,
                                  ),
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
        },
      ),
    );
  }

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
      AppleSheetRoute(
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
    return ListenableBuilder(
      listenable: AudioPlayerController.instance,
      builder: (context, _) {
        final hasMiniPlayer = AudioPlayerController.instance.hasTrack;
        final bottomPad = hasMiniPlayer ? 210.0 : 112.0;

        return Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            bottom: false,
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
                // Apple Music Style Large Header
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
                                fontSize: 30,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.6,
                              ),
                            ),
                            Text(
                              all.isNotEmpty
                                  ? '${all.length} récitateurs · Synchro mot-à-mot'
                                  : 'Chargement du catalogue…',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Sami3aColors.textMuted,
                                fontSize: 12.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Sami3a Replay · Statistiques',
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const Sami3aReplayScreen()),
                          );
                        },
                        icon: const Icon(
                          Icons.auto_graph_rounded,
                          color: Sami3aColors.goldSoft,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Mode Voiture (Conduite)',
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          Navigator.push(
                            context,
                            AppleSheetRoute(builder: (_) => const DrivingModeScreen()),
                          );
                        },
                        icon: const Icon(
                          Icons.directions_car_rounded,
                          color: Sami3aColors.shazamCyan,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Téléchargements hors-ligne',
                        onPressed: () => _openOfflineDownloadsSheet(all),
                        icon: Badge(
                          isLabelVisible: _repo.downloadedSurahs.isNotEmpty,
                          backgroundColor: Sami3aColors.emerald,
                          label: Text('${_repo.downloadedSurahs.length}'),
                          child: const Icon(
                            Icons.offline_pin_outlined,
                            color: Sami3aColors.emerald,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Actualiser MP3Quran',
                        onPressed: _refreshCatalog,
                        icon: const Icon(Icons.sync_rounded, color: Colors.white70),
                      ),
                    ],
                  ),
                ),

                // Resume Last Listened Banner
                if (_repo.lastListened != null && all.isNotEmpty)
                  Builder(
                    builder: (_) {
                      final lastReciter = all
                          .where((r) => r.id == _repo.lastListened!.reciterId)
                          .firstOrNull;
                      return GlassCard(
                        isHighlighted: true,
                        highlightColor: Sami3aColors.shazamBlueBright,
                        margin: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        onTap: () => _resumeLastListened(all),
                        child: Row(
                          children: [
                            if (lastReciter != null)
                              SizedBox(
                                width: 44,
                                height: 44,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    ReciterAvatar(
                                      reciter: lastReciter,
                                      size: 44,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Container(
                                        color: Colors.black.withValues(alpha: 0.30),
                                        child: const Icon(
                                          Icons.play_arrow_rounded,
                                          color: Colors.white,
                                          size: 24,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  gradient: const LinearGradient(
                                    colors: [
                                      Sami3aColors.shazamBlueBright,
                                      Sami3aColors.shazamBlueDeep,
                                    ],
                                  ),
                                ),
                                child: const Icon(Icons.play_arrow_rounded,
                                    color: Colors.white, size: 24),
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
                      );
                    },
                  ),

                // Apple Music Search Pill
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Récitateur, Riwaya ou nom arabe (ex: Warsh, الحصري)…',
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
                      fillColor: Colors.white.withValues(alpha: 0.08),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),

                // Filter Strip
                SizedBox(
                  height: 36,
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
                              cacheExtent: 650,
                              padding: EdgeInsets.only(bottom: bottomPad),
                              itemCount: filtered.length +
                                  (_filter == 'all' && _query.isEmpty && featured.isNotEmpty
                                      ? 1
                                      : 0),
                              itemBuilder: (ctx, rawIndex) {
                                final hasCarousel = _filter == 'all' &&
                                    _query.isEmpty &&
                                    featured.isNotEmpty;
                                if (hasCarousel && rawIndex == 0) {
                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildLiveRadiosCarousel(all),
                                      _buildPlaylistsCarousel(all),
                                      _buildAppleMusicFeaturedCarousel(featured),
                                    ],
                                  );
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
      },
    );
  }

  /// Feature #3: Apple Music Radio-style 24/7 Live Quran Radios Strip + 178-Station Browser.
  void _openAllRadiosSheet(List<ReciterInfo> allReciters) {
    final recById = {for (final r in allReciters) r.id: r};
    final future = LiveRadioService.fetchAllRadios();
    String search = '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Sami3aColors.bgNavy,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          maxChildSize: 0.92,
          builder: (_, scrollCtrl) => Column(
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
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(7),
                            color: Sami3aColors.coral,
                          ),
                          child: const Text(
                            'EN DIRECT',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Radios Coran · 24h/24',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Flux continus officiels MP3Quran · Compatible minuterie fondu doux 15s',
                      style: TextStyle(color: Sami3aColors.textMuted, fontSize: 12),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      onChanged: (v) => setModalState(() => search = v.trim().toLowerCase()),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Rechercher une radio (ex: Mishary, Baqarah, Rouqiya…)',
                        hintStyle: const TextStyle(color: Sami3aColors.textMuted, fontSize: 13),
                        prefixIcon: const Icon(Icons.search_rounded, color: Sami3aColors.coral),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.08),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: FutureBuilder<List<QuranRadioStation>>(
                  future: future,
                  builder: (_, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: Sami3aColors.coral),
                      );
                    }
                    final stations = (snap.data ?? kFeaturedLiveRadios).where((st) {
                      if (search.isEmpty) return true;
                      return _foldLatin(st.name).contains(_foldLatin(search)) ||
                          _foldLatin(st.subtitle).contains(_foldLatin(search)) ||
                          st.arabicTitle.contains(search);
                    }).toList();

                    return ListView.builder(
                      controller: scrollCtrl,
                      cacheExtent: 500,
                      itemCount: stations.length,
                      itemBuilder: (_, i) {
                        final st = stations[i];
                        final ctrl = AudioPlayerController.instance;
                        final active = ctrl.isLiveRadio && ctrl.activeRadio?.id == st.id;
                        final linked =
                            st.linkedReciterId != null ? recById[st.linkedReciterId] : null;
                        return ListTile(
                          leading: linked != null
                              ? ReciterAvatar(
                                  reciter: linked,
                                  size: 44,
                                  borderRadius: BorderRadius.circular(12),
                                  highlighted: active,
                                )
                              : Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    gradient: LinearGradient(colors: st.gradient),
                                  ),
                                  child: Icon(st.icon, color: Colors.white, size: 22),
                                ),
                          title: Text(
                            st.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: active ? Sami3aColors.coral : Colors.white,
                              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            st.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white54, fontSize: 12),
                          ),
                          trailing: active
                              ? const Icon(Icons.graphic_eq_rounded, color: Sami3aColors.coral)
                              : const Icon(Icons.play_circle_outline_rounded,
                                  color: Colors.white54),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            ctrl.playLiveRadio(st, linkedReciter: linked);
                            Navigator.pop(ctx);
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLiveRadiosCarousel(List<ReciterInfo> all) {
    final byId = {for (final r in all) r.id: r};

    return ListenableBuilder(
      listenable: AudioPlayerController.instance,
      builder: (_, _) {
        final ctrl = AudioPlayerController.instance;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 16, 10),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Sami3aColors.coral,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Radios en direct · 24h/24',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => _openAllRadiosSheet(all),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: Sami3aColors.coral.withValues(alpha: 0.18),
                        border: Border.all(
                          color: Sami3aColors.coral.withValues(alpha: 0.48),
                        ),
                      ),
                      child: const Text(
                        'Toutes (178)',
                        style: TextStyle(
                          color: Sami3aColors.coral,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 112,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                cacheExtent: 450,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                itemCount: kFeaturedLiveRadios.length,
                itemBuilder: (_, i) {
                  final radio = kFeaturedLiveRadios[i];
                  final linked =
                      radio.linkedReciterId != null ? byId[radio.linkedReciterId] : null;
                  final isCurrent = ctrl.isLiveRadio && ctrl.activeRadio?.id == radio.id;
                  return AppleTapScale(
                    pressedScale: 0.96,
                    haptic: true,
                    onTap: () {
                      if (isCurrent) {
                        ctrl.togglePlayPause();
                      } else {
                        ctrl.playLiveRadio(radio, linkedReciter: linked);
                      }
                    },
                    child: Container(
                      width: 204,
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: radio.gradient,
                        ),
                        border: Border.all(
                          color: isCurrent
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.22),
                          width: isCurrent ? 2.0 : 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: radio.gradient.first.withValues(alpha: 0.3),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2.5),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(7),
                                  color: isCurrent
                                      ? Colors.white
                                      : Colors.black.withValues(alpha: 0.35),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 5.5,
                                      height: 5.5,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isCurrent
                                            ? Sami3aColors.coral
                                            : Sami3aColors.emerald,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      isCurrent && ctrl.isPlaying ? 'EN COURS' : 'LIVE',
                                      style: TextStyle(
                                        color: isCurrent ? Colors.black : Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  radio.arabicTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textDirection: TextDirection.rtl,
                                  style: const TextStyle(
                                    fontFamily: Sami3aTypography.arabicUiFontFamily,
                                    color: Sami3aColors.goldSoft,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              if (linked != null)
                                ReciterAvatar(
                                  reciter: linked,
                                  size: 28,
                                  circular: true,
                                  borderWidth: 1.2,
                                )
                              else
                                Icon(radio.icon, color: Colors.white70, size: 20),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                radio.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                radio.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.78),
                                  fontSize: 11,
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
            const SizedBox(height: 6),
          ],
        );
      },
    );
  }

  /// Apple Music Mixes — Spiritual Editorial Playlists + User Custom Playlists.
  Widget _buildPlaylistsCarousel(List<ReciterInfo> all) {
    final playlists = [..._repo.userPlaylists, ...kEditorialPlaylists];
    final byId = {for (final r in all) r.id: r};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 16, 10),
          child: Row(
            children: [
              const Text(
                'Moments & Playlists',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => _openCreatePlaylistSheet(all),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: Sami3aColors.shazamBlue.withValues(alpha: 0.2),
                    border: Border.all(
                      color: Sami3aColors.shazamBlueBright.withValues(alpha: 0.4),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_rounded, color: Sami3aColors.shazamCyan, size: 15),
                      SizedBox(width: 3),
                      Text(
                        'Créer',
                        style: TextStyle(
                          color: Sami3aColors.shazamCyan,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 116,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            cacheExtent: 450,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: playlists.length,
            itemBuilder: (_, i) {
              final pl = playlists[i];
              final rec = byId[pl.reciterId];
              return AppleTapScale(
                pressedScale: 0.96,
                haptic: true,
                onTap: () => _playPlaylist(pl, all),
                onLongPress: pl.isUserCreated
                    ? () {
                        showDialog(
                          context: context,
                          builder: (dCtx) => AlertDialog(
                            backgroundColor: Sami3aColors.bgNavy,
                            title: const Text('Supprimer cette playlist ?'),
                            content: Text('« ${pl.title} » sera supprimée.'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dCtx),
                                child: const Text('Annuler'),
                              ),
                              TextButton(
                                onPressed: () {
                                  _repo.deleteUserPlaylist(pl.id);
                                  Navigator.pop(dCtx);
                                },
                                child: const Text('Supprimer',
                                    style: TextStyle(color: Sami3aColors.coral)),
                              ),
                            ],
                          ),
                        );
                      }
                    : null,
                child: Container(
                  width: 210,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: pl.gradient,
                    ),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                    boxShadow: [
                      BoxShadow(
                        color: pl.gradient.first.withValues(alpha: 0.28),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.black.withValues(alpha: 0.24),
                            ),
                            child: Icon(pl.icon, color: Colors.white, size: 17),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              pl.arabicTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textDirection: TextDirection.rtl,
                              style: const TextStyle(
                                fontFamily: Sami3aTypography.arabicUiFontFamily,
                                color: Sami3aColors.goldSoft,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (rec != null)
                            ReciterAvatar(
                              reciter: rec,
                              size: 28,
                              circular: true,
                              borderWidth: 1.2,
                            ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pl.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            pl.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 11,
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
        const SizedBox(height: 6),
      ],
    );
  }

  /// Apple-Music-style square Album Cover Carousel for top reciters.
  Widget _buildAppleMusicFeaturedCarousel(List<ReciterInfo> featured) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 10),
          child: Row(
            children: [
              Text(
                'Sélection Sami3a',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              Spacer(),
              Text(
                'Synchro mot-à-mot',
                style: TextStyle(
                  color: Sami3aColors.gold,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 196,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            cacheExtent: 450,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: featured.length,
            itemBuilder: (ctx, i) {
              final r = featured[i];
              final pal = surahPalette(i);
              return AppleTapScale(
                pressedScale: 0.955,
                haptic: true,
                onTap: () => Navigator.push(
                  ctx,
                  MaterialPageRoute(builder: (_) => AudioSurahList(reciter: r)),
                ),
                child: Container(
                  width: 148,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Square Apple Music Cover Tile with real Reciter Portrait
                      SizedBox(
                        width: 148,
                        height: 142,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ReciterAvatar(
                              reciter: r,
                              width: 148,
                              height: 142,
                              borderRadius: BorderRadius.circular(20),
                              borderColor: Colors.white.withValues(alpha: 0.22),
                              shadows: [
                                BoxShadow(
                                  color: pal.first.withValues(alpha: 0.34),
                                  blurRadius: 16,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            // Cinematic gradient scrim so badges & calligraphy pop clearly over portraits
                            ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.black.withValues(alpha: 0.28),
                                      Colors.transparent,
                                      Colors.black.withValues(alpha: 0.80),
                                    ],
                                    stops: const [0.0, 0.42, 1.0],
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 7, vertical: 3),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(9),
                                          color: Colors.black.withValues(alpha: 0.50),
                                          border: Border.all(
                                            color: Colors.white.withValues(alpha: 0.16),
                                          ),
                                        ),
                                        child: Text(
                                          '${r.maxSurahCount} s.',
                                          style: const TextStyle(
                                            color: Sami3aColors.goldSoft,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        width: 30,
                                        height: 30,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.black.withValues(alpha: 0.42),
                                          border: Border.all(
                                            color: Colors.white.withValues(alpha: 0.35),
                                          ),
                                        ),
                                        child: const Icon(Icons.play_arrow_rounded,
                                            color: Colors.white, size: 19),
                                      ),
                                    ],
                                  ),
                                  if (r.nameArabic.isNotEmpty)
                                    Align(
                                      alignment: Alignment.bottomRight,
                                      child: Text(
                                        r.nameArabic,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        textDirection: TextDirection.rtl,
                                        style: const TextStyle(
                                          fontFamily: Sami3aTypography.arabicUiFontFamily,
                                          fontSize: 16.5,
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          height: 1.2,
                                          shadows: [
                                            Shadow(
                                              color: Colors.black87,
                                              blurRadius: 8,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 7),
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
                      Text(
                        r.hasWarsh ? 'Hafs & Warsh' : 'Coran complet',
                        maxLines: 1,
                        style: const TextStyle(
                          color: Sami3aColors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: Text(
            'Tous les récitateurs',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          ReciterAvatar(
            reciter: reciter,
            size: 52,
            borderRadius: BorderRadius.circular(15),
            highlighted: isFav,
            borderWidth: isFav ? 1.8 : 1.0,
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
                          style: const TextStyle(
                            fontFamily: Sami3aTypography.arabicUiFontFamily,
                            fontSize: 14.5,
                            color: Sami3aColors.goldSoft,
                            height: 1.25,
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
      bottomNavigationBar: const SafeArea(top: false, child: MiniPlayerBar()),
      appBar: AppBar(
        toolbarHeight: 66,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.reciter.name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, height: 1.15),
            ),
            if (widget.reciter.nameArabic.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                widget.reciter.nameArabic,
                style: const TextStyle(
                  fontFamily: Sami3aTypography.arabicUiFontFamily,
                  fontSize: 14.5,
                  color: Sami3aColors.goldSoft,
                  height: 1.25,
                ),
              ),
            ],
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
          // Apple Music Artist Hero Banner
          GlassCard(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                ReciterAvatar(
                  reciter: widget.reciter,
                  size: 72,
                  borderRadius: BorderRadius.circular(18),
                  highlighted: isFav,
                  borderWidth: 1.5,
                  shadows: [
                    BoxShadow(
                      color: surahPalette(widget.reciter.id).first.withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.reciter.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                      if (widget.reciter.nameArabic.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          widget.reciter.nameArabic,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: Sami3aTypography.arabicUiFontFamily,
                            fontSize: 16,
                            color: Sami3aColors.goldSoft,
                            height: 1.25,
                          ),
                        ),
                      ],
                      const SizedBox(height: 5),
                      Text(
                        '${_activeMoshaf.name} · ${_activeMoshaf.surahTotal} sourates',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Sami3aColors.shazamCyan,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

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

                final activeSurahNum = AudioPlayerController.instance.currentSurah?.number;
                final activeReciterId = AudioPlayerController.instance.reciter?.id;

                return ListView.builder(
                  cacheExtent: 650,
                  padding: const EdgeInsets.only(bottom: 30),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final surah = filtered[i];
                    final playIndex = availableSurahs.indexWhere((s) => s.number == surah.number);
                    final isNowPlaying = activeSurahNum == surah.number &&
                        activeReciterId == widget.reciter.id;

                    return GlassCard(
                      isHighlighted: isNowPlaying,
                      highlightColor: Sami3aColors.shazamCyan,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                      onTap: () => Navigator.push(
                        ctx,
                        AppleSheetRoute(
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
                            child: isNowPlaying
                                ? const Icon(Icons.equalizer_rounded,
                                    color: Sami3aColors.shazamCyan, size: 20)
                                : Text(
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
                                  style: TextStyle(
                                    color: isNowPlaying
                                        ? Sami3aColors.shazamCyan
                                        : Colors.white,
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
                            style: const TextStyle(
                              fontFamily: Sami3aTypography.arabicUiFontFamily,
                              color: Sami3aColors.goldSoft,
                              fontSize: 20,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(width: 6),
                          ValueListenableBuilder<Map<String, double>>(
                            valueListenable: repo.downloadProgressNotifier,
                            builder: (_, progressMap, _) {
                              final key = '${_activeMoshaf.id}_${surah.number}';
                              final dlProg = progressMap[key];
                              final isDownloaded =
                                  repo.isSurahDownloaded(_activeMoshaf.id, surah.number);
                              if (dlProg != null) {
                                return SizedBox(
                                  width: 28,
                                  height: 28,
                                  child: Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: CircularProgressIndicator(
                                      value: dlProg > 0.05 ? dlProg : null,
                                      strokeWidth: 2.2,
                                      color: Sami3aColors.shazamCyan,
                                    ),
                                  ),
                                );
                              }
                              return IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: isDownloaded
                                    ? 'Disponible hors-ligne'
                                    : 'Télécharger hors-ligne',
                                icon: Icon(
                                  isDownloaded
                                      ? Icons.offline_pin_rounded
                                      : Icons.download_for_offline_outlined,
                                  color: isDownloaded
                                      ? Sami3aColors.emerald
                                      : Colors.white38,
                                  size: 21,
                                ),
                                onPressed: () async {
                                  HapticFeedback.selectionClick();
                                  final messenger = ScaffoldMessenger.of(context);
                                  if (isDownloaded) {
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          '${surah.englishName} est déjà disponible hors-ligne !',
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  try {
                                    final entry = await repo.downloadSurahAudio(
                                      reciter: widget.reciter,
                                      moshaf: _activeMoshaf,
                                      surah: surah,
                                    );
                                    if (mounted) {
                                      setState(() {});
                                      messenger.showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            '${surah.englishName} téléchargée (${entry.sizeMb.toStringAsFixed(1)} Mo) · Hors-ligne prêt !',
                                          ),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (mounted) {
                                      messenger.showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Téléchargement impossible : ${e.toString().replaceFirst('Exception: ', '')}',
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                },
                              );
                            },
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
// APPLE MUSIC FOR THE QURAN — FULL PLAYER WITH WORD-BY-WORD SYNC
// ============================================================
class FullPlayerScreen extends StatefulWidget {
  final ReciterInfo reciter;
  final ReciterMoshaf? moshaf;
  final List<SurahInfo> surahs;
  final int initialIndex;
  final bool initialShowLyrics;

  const FullPlayerScreen({
    super.key,
    required this.reciter,
    this.moshaf,
    required this.surahs,
    required this.initialIndex,
    this.initialShowLyrics = true, // Default directly into Apple Music Live Synced Lyrics!
  });

  @override
  State<FullPlayerScreen> createState() => _FullPlayerScreenState();
}

class _FullPlayerScreenState extends State<FullPlayerScreen>
    with SingleTickerProviderStateMixin {
  final AudioPlayerController _ctrl = AudioPlayerController.instance;
  final ScrollController _lyricsScrollCtrl = ScrollController();
  late AnimationController _waveController;

  late bool _showLyrics;
  bool _showFrenchUnderLyrics = true;
  bool _showTajwidColors = false;
  bool _showRemainingTime = true;
  int _lastAutoScrolledAyah = -1;
  double _dragDismissOffset = 0.0;
  bool _isDraggingDismiss = false;
  final Map<int, GlobalKey> _verseKeys = {};

  SurahInfo get _surah =>
      _ctrl.currentSurah ??
      widget.surahs[widget.initialIndex.clamp(0, widget.surahs.length - 1)];
  ReciterMoshaf get _activeMoshaf => _ctrl.moshaf ?? widget.moshaf ?? widget.reciter.primaryMoshaf;
  ReciterInfo get _activeReciter => _ctrl.reciter ?? widget.reciter;

  @override
  void initState() {
    super.initState();
    _showLyrics = widget.initialShowLyrics;
    _showTajwidColors = QuranRepository.instance.readerShowTajwid;
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );

    _ctrl.addListener(_onPlayerChanged);
    _ctrl.activeWordNotifier.addListener(_onActiveWordChanged);
    _syncWaveTicker();
    _ctrl.playQueue(
      reciter: widget.reciter,
      moshaf: widget.moshaf,
      surahs: widget.surahs,
      initialIndex: widget.initialIndex,
    );
  }

  void _syncWaveTicker() {
    if (_ctrl.isPlaying && !_showLyrics) {
      if (!_waveController.isAnimating) _waveController.repeat();
    } else if (_waveController.isAnimating) {
      _waveController.stop();
    }
  }

  void _onPlayerChanged() {
    if (!mounted) return;
    _syncWaveTicker();
    setState(() {});
  }

  void _onActiveWordChanged() {
    if (!mounted || !_showLyrics) return;
    final ayah = _ctrl.activeWordNotifier.value.ayah;
    if (ayah != _lastAutoScrolledAyah) {
      _lastAutoScrolledAyah = ayah;
      _scrollToActiveVerse(ayah);
    }
  }

  void _scrollToActiveVerse(int ayahNumber) {
    final key = _verseKeys[ayahNumber];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = key?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 460),
          curve: Curves.easeOutCubic,
          alignment: 0.34, // Keep active verse comfortably centered like Apple Music!
        );
        return;
      }
      // Virtualized offscreen jump (e.g. scrubbing deep into Surah Al-Baqara)
      final total = _ctrl.verses.length;
      if (total > 1 && _lyricsScrollCtrl.hasClients) {
        final idx = ayahNumber == 0
            ? 0
            : (ayahNumber - 1 + (_ctrl.hasBasmalaItem ? 1 : 0));
        final ratio = (idx / (total - 1)).clamp(0.0, 1.0);
        final target = ratio * _lyricsScrollCtrl.position.maxScrollExtent;
        _lyricsScrollCtrl.animateTo(
          target,
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _handleDismissDragUpdate(DragUpdateDetails details) {
    final delta = details.delta.dy;
    if (_dragDismissOffset == 0 && delta <= 0) return;
    setState(() {
      _isDraggingDismiss = true;
      _dragDismissOffset = (_dragDismissOffset + delta).clamp(0.0, 420.0);
    });
  }

  void _handleDismissDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0.0;
    if (_dragDismissOffset > 110 || velocity > 650) {
      HapticFeedback.selectionClick();
      Navigator.pop(context);
    } else {
      setState(() {
        _isDraggingDismiss = false;
        _dragDismissOffset = 0.0;
      });
    }
  }

  void _openAbLoopSheet() {
    final totalV = _ctrl.totalVerseCount > 0 ? _ctrl.totalVerseCount : _surah.numberOfAyahs;
    final curAyah = _ctrl.activeAyahNumber.clamp(1, totalV);
    int startA = _ctrl.loopStartAyah ?? curAyah;
    int endA = _ctrl.loopEndAyah ?? (curAyah + 2).clamp(startA, totalV);
    int repeatTarget = _ctrl.loopRepeatTarget; // 0 = ∞
    int pauseSec = _ctrl.loopPauseSeconds;

    showModalBottomSheet(
      context: context,
      backgroundColor: Sami3aColors.bgNavy,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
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
                const Row(
                  children: [
                    Icon(Icons.repeat_on_rounded, color: Sami3aColors.emerald),
                    SizedBox(width: 8),
                    Text(
                      'Boucle de mémorisation A ↔ B',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _LoopCounterBox(
                        label: 'Début (A)',
                        value: startA,
                        onDec: startA > 1 ? () => setModalState(() => startA--) : null,
                        onInc: startA < totalV
                            ? () => setModalState(() {
                                  startA++;
                                  if (endA < startA) endA = startA;
                                })
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _LoopCounterBox(
                        label: 'Fin (B)',
                        value: endA,
                        onDec: endA > startA ? () => setModalState(() => endA--) : null,
                        onInc: endA < totalV ? () => setModalState(() => endA++) : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'RÉPÉTITIONS',
                  style: TextStyle(
                    color: Sami3aColors.shazamCyan,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final rep in const [(0, 'Infini ∞'), (3, '×3'), (5, '×5'), (10, '×10')])
                      ChoiceChip(
                        label: Text(rep.$2),
                        selected: repeatTarget == rep.$1,
                        onSelected: (_) => setModalState(() => repeatTarget = rep.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'PAUSE ENTRE RÉPÉTITIONS',
                  style: TextStyle(
                    color: Sami3aColors.gold,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final ps in const [(0, 'Aucune'), (2, '2 sec'), (4, '4 sec')])
                      ChoiceChip(
                        label: Text(ps.$2),
                        selected: pauseSec == ps.$1,
                        onSelected: (_) => setModalState(() => pauseSec = ps.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (_ctrl.hasAbLoop) ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            _ctrl.clearAbLoop();
                            Navigator.pop(ctx);
                          },
                          child: const Text('Arrêter',
                              style: TextStyle(color: Sami3aColors.coral)),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Sami3aColors.emerald,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                        onPressed: () {
                          _ctrl.setAbLoop(
                            startAyah: startA,
                            endAyah: endA,
                            repeatTarget: repeatTarget,
                            pauseSeconds: pauseSec,
                          );
                          Navigator.pop(ctx);
                        },
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text('Boucler v.$startA → v.$endA'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openReciterSwitcherSheet() async {
    final allReciters = await QuranRepository.instance.fetchAllReciters();
    if (!mounted) return;
    String search = '';
    final curVerse = _ctrl.activeAyahNumber > 0 ? _ctrl.activeAyahNumber : 1;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Sami3aColors.bgNavy,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final filtered = allReciters.where((r) {
            if (!r.primaryMoshaf.availableSurahs.contains(_surah.number) &&
                r.primaryMoshaf.availableSurahs.isNotEmpty) {
              return false;
            }
            if (search.isEmpty) return true;
            return r.name.toLowerCase().contains(search) || r.nameArabic.contains(search);
          }).toList();

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.7,
            maxChildSize: 0.92,
            builder: (_, scrollCtrl) => Column(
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
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Changer de récitateur',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Reprendra automatiquement au verset $curVerse de ${_surah.englishName}',
                        style: const TextStyle(color: Sami3aColors.shazamCyan, fontSize: 12),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        onChanged: (v) =>
                            setModalState(() => search = v.trim().toLowerCase()),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'Rechercher parmi les ${allReciters.length} récitateurs…',
                          hintStyle: const TextStyle(color: Sami3aColors.textMuted, fontSize: 13),
                          prefixIcon: const Icon(Icons.search_rounded,
                              color: Sami3aColors.shazamBlueBright),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.08),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: scrollCtrl,
                    cacheExtent: 500,
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final r = filtered[i];
                      final isCurrent = r.id == _activeReciter.id;
                      return ListTile(
                        leading: ReciterAvatar(
                          reciter: r,
                          size: 44,
                          borderRadius: BorderRadius.circular(12),
                          highlighted: isCurrent,
                        ),
                        title: Text(
                          r.name,
                          style: TextStyle(
                            color: isCurrent ? Sami3aColors.shazamCyan : Colors.white,
                            fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          r.nameArabic,
                          style: const TextStyle(
                            fontFamily: Sami3aTypography.arabicUiFontFamily,
                            color: Sami3aColors.goldSoft,
                            fontSize: 14,
                          ),
                        ),
                        trailing: isCurrent
                            ? const Icon(Icons.check_circle_rounded,
                                color: Sami3aColors.shazamCyan)
                            : const Icon(Icons.swap_horiz_rounded, color: Colors.white38),
                        onTap: () {
                          Navigator.pop(ctx);
                          if (!isCurrent) {
                            HapticFeedback.selectionClick();
                            _ctrl.switchReciterAtCurrentVerse(r);
                          }
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openSyncOffsetSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Sami3aColors.bgNavy,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final ms = _ctrl.userSyncOffsetMs;
            final label = ms == 0
                ? '0 ms (Auto)'
                : '${ms > 0 ? '+' : ''}${(ms / 1000).toStringAsFixed(2)} s';

            void setOffset(int next) {
              HapticFeedback.selectionClick();
              _ctrl.setUserSyncOffsetMs(next);
              setModalState(() {});
            }

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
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
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Ajustement de synchronisation',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: Sami3aColors.shazamBlue.withValues(alpha: 0.22),
                          ),
                          child: Text(
                            label,
                            style: const TextStyle(
                              color: Sami3aColors.shazamCyan,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Recalez les paroles en direct si vos écouteurs Bluetooth (AirPods) ou un enregistrement présentent un léger décalage.',
                      style: TextStyle(color: Sami3aColors.textMuted, fontSize: 12.5, height: 1.4),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            minimumSize: Size.zero,
                          ),
                          onPressed: () => setOffset(ms - 250),
                          child: const Text('-0.25 s'),
                        ),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            minimumSize: Size.zero,
                          ),
                          onPressed: () => setOffset(ms - 100),
                          child: const Text('-0.1 s'),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Sami3aColors.shazamBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            minimumSize: Size.zero,
                          ),
                          onPressed: () => setOffset(0),
                          child: const Text('Auto'),
                        ),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            minimumSize: Size.zero,
                          ),
                          onPressed: () => setOffset(ms + 100),
                          child: const Text('+0.1 s'),
                        ),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            minimumSize: Size.zero,
                          ),
                          onPressed: () => setOffset(ms + 250),
                          child: const Text('+0.25 s'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Slider(
                      min: -1500,
                      max: 1500,
                      divisions: 30,
                      value: ms.clamp(-1500, 1500).toDouble(),
                      activeColor: Sami3aColors.shazamCyan,
                      onChanged: (v) => setOffset(v.round()),
                    ),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Paroles plus tard (-1.5s)',
                            style: TextStyle(color: Colors.white54, fontSize: 11)),
                        Text('Paroles plus tôt (+1.5s)',
                            style: TextStyle(color: Colors.white54, fontSize: 11)),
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

  void _openSleepTimerSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Sami3aColors.bgNavy,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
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
                const SizedBox(height: 4),
                const Text(
                  'Fondu audio doux progressif sur les 15 dernières secondes avant l\'arrêt.',
                  style: TextStyle(color: Sami3aColors.textMuted, fontSize: 12),
                ),
                const SizedBox(height: 12),
                for (final mins in const [5, 15, 30, 45, 60])
                  ListTile(
                    leading: const Icon(Icons.bedtime_rounded, color: Sami3aColors.shazamCyan),
                    title: Text('$mins minutes', style: const TextStyle(color: Colors.white)),
                    trailing: const Text(
                      'Fondu 15s',
                      style: TextStyle(color: Colors.white38, fontSize: 11),
                    ),
                    onTap: () {
                      _ctrl.setSleepTimerMinutes(mins);
                      Navigator.pop(ctx);
                    },
                  ),
                ListTile(
                  leading: const Icon(Icons.stop_circle_outlined, color: Sami3aColors.gold),
                  title: const Text('À la fin de la sourate',
                      style: TextStyle(color: Colors.white)),
                  onTap: () {
                    _ctrl.setSleepAtEndOfSurah();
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
        );
      },
    );
  }

  /// Apple Music "Up Next" Queue Sheet to jump between any Surah in the reciter's Moshaf.
  void _openQueueSheet() {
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
          initialChildSize: 0.65,
          maxChildSize: 0.9,
          builder: (_, scrollCtrl) => Column(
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
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                child: Row(
                  children: [
                    const Text(
                      'File d\'attente · Sourates',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${_ctrl.surahs.length} sourates',
                      style: const TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: scrollCtrl,
                  itemCount: _ctrl.surahs.length,
                  itemBuilder: (_, i) {
                    final s = _ctrl.surahs[i];
                    final active = i == _ctrl.currentIndex;
                    return ListTile(
                      leading: active
                          ? const Icon(Icons.equalizer_rounded,
                              color: Sami3aColors.shazamCyan)
                          : Text(
                              '${s.number}',
                              style: const TextStyle(
                                color: Colors.white54,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                      title: Text(
                        s.englishName,
                        style: TextStyle(
                          color: active ? Sami3aColors.shazamCyan : Colors.white,
                          fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                        ),
                      ),
                      trailing: Text(
                        s.nameArabic,
                        style: const TextStyle(
                          fontFamily: Sami3aTypography.arabicUiFontFamily,
                          color: Sami3aColors.goldSoft,
                          fontSize: 18,
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        _ctrl.playQueue(
                          reciter: _activeReciter,
                          moshaf: _activeMoshaf,
                          surahs: _ctrl.surahs,
                          initialIndex: i,
                          forceRestart: true,
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onPlayerChanged);
    _ctrl.activeWordNotifier.removeListener(_onActiveWordChanged);
    _lyricsScrollCtrl.dispose();
    _waveController.dispose();
    super.dispose();
  }

  String _fmt(Duration d) {
    final hours = d.inHours;
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$mins:$secs' : '$mins:$secs';
  }

  String _toArabicIndicDigits(int n) {
    const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return '$n'.split('').map((c) => digits[int.parse(c)]).join();
  }

  @override
  Widget build(BuildContext context) {
    final palette = surahPalette(_surah.number);
    final maxVal = _ctrl.duration.inSeconds.toDouble();
    final hasTimer = _ctrl.hasSleepTimer;
    final syncLabel = _ctrl.syncTimeline?.badgeLabel ?? 'Synchronisation…';
    final dragProgress = (_dragDismissOffset / 320.0).clamp(0.0, 1.0);
    final sheetScale = 1.0 - (dragProgress * 0.065);
    final sheetRadius = dragProgress * 36.0;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AnimatedContainer(
        duration: _isDraggingDismiss ? Duration.zero : const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        transform: Matrix4.identity()
          ..translateByDouble(0.0, _dragDismissOffset, 0.0, 1.0)
          ..scaleByDouble(sheetScale, sheetScale, 1.0, 1.0),
        transformAlignment: Alignment.topCenter,
        child: ClipRRect(
          borderRadius: BorderRadius.vertical(top: Radius.circular(sheetRadius)),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: palette[2],
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(palette[2], palette[0], 0.72)!,
                  Color.lerp(palette[2], palette[1], 0.90)!,
                  palette[2],
                ],
                stops: const [0.0, 0.42, 1.0],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // Apple Music Swipe-Down Header Zone (drag handle + compact header)
                  GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onVerticalDragUpdate: _handleDismissDragUpdate,
                    onVerticalDragEnd: _handleDismissDragEnd,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 8, bottom: 2),
                          child: GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              width: 40,
                              height: 4.5,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                        ),

                        // Compact Header: Apple Music style mini cover + Surah + Reciter when in Lyrics Mode
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          child: Row(
                            children: [
                              IconButton(
                                tooltip: 'Réduire en mini lecteur',
                                icon: const Icon(Icons.keyboard_arrow_down_rounded,
                                    size: 30, color: Colors.white),
                                onPressed: () => Navigator.pop(context),
                              ),
                              if (_showLyrics) ...[
                                GestureDetector(
                                  onTap: _openReciterSwitcherSheet,
                                  child: ReciterAvatar(
                                    reciter: _activeReciter,
                                    size: 42,
                                    borderRadius: BorderRadius.circular(11),
                                    borderColor: Colors.white.withValues(alpha: 0.28),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: GestureDetector(
                                    onTap: _openReciterSwitcherSheet,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${_surah.englishName} · ${_surah.nameArabic}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 14.5,
                                          ),
                                        ),
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                _activeReciter.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: Colors.white.withValues(alpha: 0.78),
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Icon(
                                              Icons.swap_horiz_rounded,
                                              size: 14,
                                              color: Sami3aColors.shazamCyan
                                                  .withValues(alpha: 0.9),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ] else
                                Expanded(
                                  child: GestureDetector(
                                    onTap: _openReciterSwitcherSheet,
                                    child: Column(
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Flexible(
                                              child: Text(
                                                _activeMoshaf.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: Colors.white.withValues(alpha: 0.75),
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            const Icon(Icons.swap_horiz_rounded,
                                                size: 14, color: Sami3aColors.shazamCyan),
                                          ],
                                        ),
                                        if (hasTimer)
                                          Text(
                                            _ctrl.stopAtEndOfSurah
                                                ? 'Arrêt fin de sourate'
                                                : _ctrl.isFadingOut
                                                    ? 'Fondu doux : ${_ctrl.sleepSecondsRemaining}s'
                                                    : 'Sommeil : ${_fmt(Duration(seconds: _ctrl.sleepSecondsRemaining))}',
                                            style: const TextStyle(
                                              color: Sami3aColors.gold,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              if (_showLyrics) ...[
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: _showTajwidColors
                                      ? 'Désactiver couleurs Tajwid'
                                      : 'Coloration Tajwid',
                                  icon: Icon(
                                    Icons.palette_rounded,
                                    size: 20,
                                    color: _showTajwidColors
                                        ? Sami3aColors.emerald
                                        : Colors.white54,
                                  ),
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _showTajwidColors = !_showTajwidColors);
                                    QuranRepository.instance
                                        .updateReaderPrefs(showTajwid: _showTajwidColors);
                                  },
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: _showFrenchUnderLyrics
                                      ? 'Masquer la traduction'
                                      : 'Afficher la traduction',
                                  icon: Icon(
                                    Icons.translate_rounded,
                                    size: 20,
                                    color: _showFrenchUnderLyrics
                                        ? Sami3aColors.goldSoft
                                        : Colors.white54,
                                  ),
                                  onPressed: () => setState(
                                      () => _showFrenchUnderLyrics = !_showFrenchUnderLyrics),
                                ),
                              ],
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: 'Mode Voiture (Conduite)',
                                icon: const Icon(
                                  Icons.directions_car_rounded,
                                  size: 20,
                                  color: Colors.white70,
                                ),
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  Navigator.push(
                                    context,
                                    AppleSheetRoute(builder: (_) => const DrivingModeScreen()),
                                  );
                                },
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: 'Minuterie de sommeil',
                                icon: Icon(
                                  Icons.bedtime_rounded,
                                  size: 20,
                                  color: hasTimer ? Sami3aColors.gold : Colors.white70,
                                ),
                                onPressed: _openSleepTimerSheet,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Live Sync Status Pill (tappable to fine-tune sync offset for Bluetooth / AirPods!)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: ValueListenableBuilder<({int ayah, int word})>(
                      valueListenable: _ctrl.activeWordNotifier,
                      builder: (_, pointer, _) {
                        final totalV = _ctrl.totalVerseCount > 0
                            ? _ctrl.totalVerseCount
                            : _surah.numberOfAyahs;
                        final verseLabel = pointer.ayah == 0
                            ? 'Basmala'
                            : 'Verset ${pointer.ayah}/$totalV';
                        final offsetTag = _ctrl.userSyncOffsetMs == 0
                            ? ''
                            : ' · ${_ctrl.userSyncOffsetMs > 0 ? '+' : ''}${(_ctrl.userSyncOffsetMs / 1000).toStringAsFixed(1)}s';

                        return AppleTapScale(
                          pressedScale: 0.96,
                          haptic: true,
                          onTap: _openSyncOffsetSheet,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              color: Colors.black.withValues(alpha: 0.28),
                              border: Border.all(
                                color: _ctrl.userSyncOffsetMs != 0
                                    ? Sami3aColors.shazamCyan.withValues(alpha: 0.5)
                                    : Colors.white.withValues(alpha: 0.16),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color:
                                        _ctrl.isPlaying ? Sami3aColors.emerald : Sami3aColors.gold,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                if (_ctrl.isPlayingOffline) ...[
                                  const Icon(
                                    Icons.offline_pin_rounded,
                                    size: 13,
                                    color: Sami3aColors.emerald,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  '$syncLabel · $verseLabel$offsetTag',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.tune_rounded,
                                  size: 13,
                                  color: Colors.white.withValues(alpha: 0.65),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // Active A↔B Loop Banner & Tajwid Legend Strip
                  if (_ctrl.hasAbLoop)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: GestureDetector(
                        onTap: _openAbLoopSheet,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 3),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: Sami3aColors.emerald.withValues(alpha: 0.22),
                            border: Border.all(
                              color: Sami3aColors.emerald.withValues(alpha: 0.55),
                            ),
                          ),
                          child: Text(
                            'Boucle A↔B : v.${_ctrl.loopStartAyah}–${_ctrl.loopEndAyah}${_ctrl.loopRepeatTarget > 0 ? ' (${_ctrl.loopCompletedCount}/${_ctrl.loopRepeatTarget})' : ' (∞)'}',
                            style: const TextStyle(
                              color: Sami3aColors.emerald,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (_showLyrics && _showTajwidColors)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 4),
                      child: TajwidLegendStrip(),
                    ),

                  // MAIN BODY: Apple Music Sing Word-by-Word Lyrics OR Artwork View
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      child: _showLyrics
                          ? _buildAppleMusicWordByWordLyrics()
                          : GestureDetector(
                              behavior: HitTestBehavior.translucent,
                              onVerticalDragUpdate: _handleDismissDragUpdate,
                              onVerticalDragEnd: _handleDismissDragEnd,
                              child: _buildAppleMusicArtworkView(palette),
                            ),
                    ),
                  ),

                  // BOTTOM APPLE MUSIC TRANSPORT DECK
                  RepaintBoundary(
                    child: ClipRRect(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(22, 10, 22, 14),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: _showLyrics ? 0.34 : 0.0),
                            border: _showLyrics
                                ? Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.1)))
                                : null,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!_showLyrics) ...[
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${_surah.number}. ${_surah.englishName}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 22,
                                              color: Colors.white,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: -0.4,
                                            ),
                                          ),
                                          Text(
                                            _activeReciter.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 15,
                                              color: Colors.white.withValues(alpha: 0.75),
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: Icon(
                                        QuranRepository.instance
                                                .isFavoriteReciter(_activeReciter.id)
                                            ? Icons.favorite_rounded
                                            : Icons.favorite_border_rounded,
                                        color: QuranRepository.instance
                                                .isFavoriteReciter(_activeReciter.id)
                                            ? Sami3aColors.coral
                                            : Colors.white70,
                                      ),
                                      onPressed: () {
                                        HapticFeedback.selectionClick();
                                        QuranRepository.instance
                                            .toggleFavoriteReciter(_activeReciter.id);
                                        setState(() {});
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                              ],

                              if (_ctrl.lastError != null)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    _ctrl.lastError!,
                                    style: const TextStyle(
                                      color: Sami3aColors.goldSoft,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),

                              // Isolated Apple Music Scrubber (rebuilds ONLY slider + timestamps on 90ms ticks!)
                              ValueListenableBuilder<Duration>(
                                valueListenable: _ctrl.positionNotifier,
                                builder: (_, pos, _) {
                                  final curVal = pos.inSeconds
                                      .toDouble()
                                      .clamp(0.0, maxVal > 0 ? maxVal : 1.0);
                                  final remaining = _ctrl.duration > pos
                                      ? _ctrl.duration - pos
                                      : Duration.zero;
                                  return Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      SliderTheme(
                                        data: SliderTheme.of(context).copyWith(
                                          trackHeight: 5,
                                          activeTrackColor: Colors.white,
                                          inactiveTrackColor:
                                              Colors.white.withValues(alpha: 0.22),
                                          thumbColor: Colors.white,
                                          overlayColor: Colors.white.withValues(alpha: 0.16),
                                          thumbShape: const RoundSliderThumbShape(
                                              enabledThumbRadius: 6.5),
                                        ),
                                        child: Slider(
                                          min: 0,
                                          max: maxVal > 0 ? maxVal : 1.0,
                                          value: curVal,
                                          onChanged: maxVal > 0
                                              ? (v) => _ctrl.seek(Duration(seconds: v.toInt()))
                                              : null,
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 6),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              _fmt(pos),
                                              style: TextStyle(
                                                color: Colors.white.withValues(alpha: 0.65),
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            GestureDetector(
                                              onTap: () => setState(() =>
                                                  _showRemainingTime = !_showRemainingTime),
                                              child: Text(
                                                _showRemainingTime &&
                                                        _ctrl.duration > Duration.zero
                                                    ? '-${_fmt(remaining)}'
                                                    : _fmt(_ctrl.duration),
                                                style: TextStyle(
                                                  color: Colors.white.withValues(alpha: 0.65),
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 6),

                              // Primary Transport Controls
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.skip_previous_rounded,
                                        size: 34, color: Colors.white),
                                    onPressed: _ctrl.hasPrevious ? _ctrl.previous : null,
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.replay_10_rounded,
                                        size: 27, color: Colors.white70),
                                    onPressed: () => _ctrl.seekRelative(-10),
                                  ),
                                  AppleTapScale(
                                    pressedScale: 0.90,
                                    onTap: () {
                                      HapticFeedback.lightImpact();
                                      _ctrl.togglePlayPause();
                                    },
                                    child: Container(
                                      width: 66,
                                      height: 66,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white,
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.3),
                                            blurRadius: 18,
                                          ),
                                        ],
                                      ),
                                      child: _ctrl.isBuffering
                                          ? Padding(
                                              padding: const EdgeInsets.all(18),
                                              child: CircularProgressIndicator(
                                                color: palette[1],
                                                strokeWidth: 3,
                                              ),
                                            )
                                          : Icon(
                                              _ctrl.isPlaying
                                                  ? Icons.pause_rounded
                                                  : Icons.play_arrow_rounded,
                                              size: 38,
                                              color: palette[2],
                                            ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.forward_10_rounded,
                                        size: 27, color: Colors.white70),
                                    onPressed: () => _ctrl.seekRelative(10),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.skip_next_rounded,
                                        size: 34, color: Colors.white),
                                    onPressed: _ctrl.hasNext ? _ctrl.next : null,
                                  ),
                                ],
                              ),

                              const SizedBox(height: 6),

                              // Signature Apple Music Bottom Utility Bar: Lyrics · A↔B · Repeat · Speed · Queue
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  IconButton(
                                    tooltip: 'Paroles mot par mot',
                                    style: IconButton.styleFrom(
                                      backgroundColor: _showLyrics
                                          ? Colors.white.withValues(alpha: 0.22)
                                          : Colors.transparent,
                                    ),
                                    icon: Icon(
                                      Icons.format_quote_rounded,
                                      color: _showLyrics ? Colors.white : Colors.white60,
                                    ),
                                    onPressed: () {
                                      HapticFeedback.selectionClick();
                                      setState(() {
                                        _showLyrics = !_showLyrics;
                                        _lastAutoScrolledAyah = -1;
                                      });
                                      _syncWaveTicker();
                                    },
                                  ),
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      backgroundColor: _ctrl.hasAbLoop
                                          ? Sami3aColors.emerald.withValues(alpha: 0.22)
                                          : Colors.transparent,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                      minimumSize: Size.zero,
                                    ),
                                    onPressed: _openAbLoopSheet,
                                    child: Text(
                                      _ctrl.hasAbLoop
                                          ? 'v.${_ctrl.loopStartAyah}–${_ctrl.loopEndAyah}'
                                          : 'A↔B',
                                      style: TextStyle(
                                        color: _ctrl.hasAbLoop
                                            ? Sami3aColors.emerald
                                            : Colors.white70,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Répéter la sourate',
                                    icon: Icon(
                                      Icons.repeat_rounded,
                                      color:
                                          _ctrl.isLooping ? Sami3aColors.gold : Colors.white54,
                                    ),
                                    onPressed: _ctrl.toggleLoop,
                                  ),
                                  TextButton(
                                    onPressed: _ctrl.cycleSpeed,
                                    child: Text(
                                      '${_ctrl.playbackRate}x',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'File d\'attente des sourates',
                                    icon: const Icon(Icons.queue_music_rounded,
                                        color: Colors.white70),
                                    onPressed: _openQueueSheet,
                                  ),
                                ],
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
          ),
        ),
      ),
    );
  }

  /// Apple Music Sing — Virtualized 120fps Auto-Scrolling Word-by-Word Lyrics View!
  Widget _buildAppleMusicWordByWordLyrics() {
    final verses = _ctrl.verses;
    if (verses.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white70),
      );
    }

    return ShaderMask(
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          Colors.white,
          Colors.white,
          Colors.transparent,
        ],
        stops: [0.0, 0.08, 0.90, 1.0],
      ).createShader(bounds),
      blendMode: BlendMode.dstIn,
      child: ValueListenableBuilder<({int ayah, int word})>(
        valueListenable: _ctrl.activeWordNotifier,
        builder: (_, pointer, _) {
          final activeAyah = pointer.ayah;
          final activeWord = pointer.word;

          return ListView.builder(
            key: const ValueKey('apple_music_lyrics'),
            controller: _lyricsScrollCtrl,
            cacheExtent: 1200,
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 48),
            itemCount: verses.length,
            itemBuilder: (_, i) {
              final v = verses[i];
              final key = _verseKeys.putIfAbsent(v.ayahNumber, () => GlobalKey());
              final isCurrent = v.ayahNumber == activeAyah;
              final isPast = v.ayahNumber < activeAyah;

              return RepaintBoundary(
                key: key,
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _ctrl.seekToVerse(v.ayahNumber);
                  },
                  onLongPress: () {
                    HapticFeedback.mediumImpact();
                    showVerseShareSheet(
                      context,
                      arabicText: v.textArabic,
                      frenchTranslation: v.french,
                      surahNameArabic: _surah.nameArabic,
                      referenceLabel: v.isBasmala
                          ? 'Sourate ${_surah.englishName} · Basmala'
                          : 'Sourate ${_surah.englishName} · Verset ${v.ayahNumber}',
                      surahNumber: _surah.number,
                      ayahNumber: v.ayahNumber,
                      reciter: _activeReciter,
                    );
                  },
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    opacity: isCurrent ? 1.0 : (isPast ? 0.36 : 0.42),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      padding: EdgeInsets.symmetric(
                        horizontal: isCurrent ? 16 : 10,
                        vertical: isCurrent ? 16 : 10,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        color: isCurrent
                            ? Colors.white.withValues(alpha: 0.11)
                            : Colors.transparent,
                        border: isCurrent
                            ? Border.all(color: Colors.white.withValues(alpha: 0.22))
                            : null,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Directionality(
                            textDirection: TextDirection.rtl,
                            child: Wrap(
                              alignment: v.isBasmala ? WrapAlignment.center : WrapAlignment.start,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                ...List.generate(v.words.length, (wi) {
                                  final isActiveWord = isCurrent && wi == activeWord;
                                  final isSpokenWord = isCurrent && wi < activeWord;
                                  return GestureDetector(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      _ctrl.seekToVerse(v.ayahNumber, wordIndex: wi);
                                    },
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: isActiveWord ? 7 : 2,
                                        vertical: 1,
                                      ),
                                      decoration: isActiveWord
                                          ? BoxDecoration(
                                              borderRadius: BorderRadius.circular(10),
                                              color: Sami3aColors.gold.withValues(alpha: 0.24),
                                              boxShadow: [
                                                BoxShadow(
                                                  color:
                                                      Sami3aColors.gold.withValues(alpha: 0.35),
                                                  blurRadius: 12,
                                                ),
                                              ],
                                            )
                                          : null,
                                      child: _showTajwidColors && !isActiveWord
                                          ? RichText(
                                              textDirection: TextDirection.rtl,
                                              text: TextSpan(
                                                children: TajwidHighlighter.buildSpans(
                                                  v.words[wi],
                                                  baseStyle: Sami3aTypography.quran(
                                                    fontSize: isCurrent
                                                        ? (v.isBasmala ? 28 : 31)
                                                        : (v.isBasmala ? 24 : 25),
                                                    fontWeight: FontWeight.w400,
                                                    height: 1.85,
                                                    color: isSpokenWord
                                                        ? Colors.white
                                                        : (isCurrent
                                                            ? Colors.white.withValues(alpha: 0.65)
                                                            : Colors.white),
                                                  ),
                                                ),
                                              ),
                                            )
                                          : Text(
                                              v.words[wi],
                                              style: Sami3aTypography.quran(
                                                fontSize: isCurrent
                                                    ? (v.isBasmala ? 28 : 31)
                                                    : (v.isBasmala ? 24 : 25),
                                                fontWeight: isActiveWord
                                                    ? FontWeight.w700
                                                    : FontWeight.w400,
                                                height: 1.85,
                                                color: isActiveWord
                                                    ? Sami3aColors.goldSoft
                                                    : (isSpokenWord
                                                        ? Colors.white
                                                        : (isCurrent
                                                            ? Colors.white.withValues(alpha: 0.52)
                                                            : Colors.white)),
                                              ),
                                            ),
                                    ),
                                  );
                                }),
                                if (!v.isBasmala)
                                  Text(
                                    '﴿${_toArabicIndicDigits(v.ayahNumber)}﴾',
                                    style: TextStyle(
                                      fontFamily: Sami3aTypography.arabicUiFontFamily,
                                      fontSize: isCurrent ? 21 : 18,
                                      color: Sami3aColors.gold,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (_showFrenchUnderLyrics && v.french.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              v.french,
                              style: TextStyle(
                                color: isCurrent
                                    ? Colors.white.withValues(alpha: 0.86)
                                    : Colors.white.withValues(alpha: 0.65),
                                fontSize: isCurrent ? 14.5 : 13,
                                height: 1.45,
                                fontWeight: isCurrent ? FontWeight.w500 : FontWeight.w400,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  /// Apple Music Cover Artwork Mode (spring scales up when playing + live verse preview strip).
  Widget _buildAppleMusicArtworkView(List<Color> palette) {
    return LayoutBuilder(
      key: const ValueKey('apple_music_artwork'),
      builder: (context, constraints) {
        final artSize = (constraints.maxHeight - 108).clamp(154.0, 248.0);
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Signature Apple Music spring scale artwork with Reciter Portrait + Surah Calligraphy
            AnimatedScale(
              scale: _ctrl.isPlaying ? 1.0 : 0.88,
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutBack,
              child: SizedBox(
                width: artSize,
                height: artSize,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ReciterAvatar(
                      reciter: _activeReciter,
                      size: artSize,
                      borderRadius: BorderRadius.circular(28),
                      borderColor: Colors.white.withValues(alpha: 0.24),
                      borderWidth: 1.4,
                      shadows: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: _ctrl.isPlaying ? 0.54 : 0.28),
                          blurRadius: _ctrl.isPlaying ? 42 : 22,
                          offset: const Offset(0, 18),
                        ),
                      ],
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.14),
                              Colors.black.withValues(alpha: 0.22),
                              palette[2].withValues(alpha: 0.88),
                            ],
                            stops: const [0.0, 0.48, 1.0],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _surah.nameArabic,
                              style: const TextStyle(
                                fontFamily: Sami3aTypography.arabicUiFontFamily,
                                color: Sami3aColors.goldSoft,
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                height: 1.25,
                                shadows: [
                                  Shadow(color: Colors.black87, blurRadius: 12),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          AnimatedBuilder(
                            animation: _waveController,
                            builder: (_, _) => AudioEqualizerBars(
                              level: _ctrl.isPlaying ? 0.85 : 0.14,
                              active: _ctrl.isPlaying,
                              phase: _waveController.value,
                              barCount: 9,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Live mini verse preview right under artwork (isolated ValueListenableBuilder!)
            ValueListenableBuilder<({int ayah, int word})>(
              valueListenable: _ctrl.activeWordNotifier,
              builder: (_, pointer, _) {
                final verse = _ctrl.currentVerseData;
                if (verse == null) return const SizedBox.shrink();
                final activeWord = pointer.word;
                return Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: AppleTapScale(
                    pressedScale: 0.97,
                    haptic: true,
                    onTap: () {
                      setState(() {
                        _showLyrics = true;
                        _lastAutoScrolledAyah = -1;
                      });
                      _syncWaveTicker();
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 24),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        color: Colors.white.withValues(alpha: 0.09),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                      ),
                      child: Directionality(
                        textDirection: TextDirection.rtl,
                        child: RichText(
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            children: List.generate(verse.words.length, (wi) {
                              final isCur = wi == activeWord;
                              return TextSpan(
                                text: '${verse.words[wi]} ',
                                style: Sami3aTypography.quran(
                                  fontSize: 19,
                                  color: isCur
                                      ? Sami3aColors.goldSoft
                                      : (wi < activeWord
                                          ? Colors.white
                                          : Colors.white.withValues(alpha: 0.5)),
                                  fontWeight: isCur ? FontWeight.w700 : FontWeight.w400,
                                  height: 1.55,
                                ),
                              );
                            }),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}


class _LoopCounterBox extends StatelessWidget {
  final String label;
  final int value;
  final VoidCallback? onDec;
  final VoidCallback? onInc;

  const _LoopCounterBox({
    required this.label,
    required this.value,
    this.onDec,
    this.onInc,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.white.withValues(alpha: 0.06),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(color: Sami3aColors.textMuted, fontSize: 11),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: onDec,
                icon: const Icon(Icons.remove_circle_outline_rounded, color: Colors.white70),
              ),
              Text(
                'v.$value',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: onInc,
                icon: const Icon(Icons.add_circle_outline_rounded, color: Colors.white70),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
