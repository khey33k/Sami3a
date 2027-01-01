import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/adhkar_data.dart';
import '../../services/audio_player_controller.dart';
import '../../services/location_and_mosque_service.dart';
import '../../theme/sami3a_theme.dart';

/// Mawaqit-inspired "Tous les Azkar" grid & list view with pinned Favorites section,
/// instant French/Arabic search, interactive Hisn al-Muslim reader, and Tasbih counter.
class AdhkarView extends StatefulWidget {
  const AdhkarView({super.key});

  @override
  State<AdhkarView> createState() => _AdhkarViewState();
}

class _AdhkarViewState extends State<AdhkarView> {
  final PrayerSpaceController _ctrl = PrayerSpaceController.instance;
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  bool _isGridMode = true;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  static String _fold(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[àáâä]'), 'a')
      .replaceAll(RegExp(r'[èéêë]'), 'e')
      .replaceAll(RegExp(r'[ìíîï]'), 'i')
      .replaceAll(RegExp(r'[òóôö]'), 'o')
      .replaceAll(RegExp(r'[ùúûü]'), 'u')
      .replaceAll('ç', 'c');

  void _openTasbihSheet() {
    final formulas = const [
      ('سُبْحَانَ اللَّهِ', 'SubhânAllah', 'Gloire à Allah', 33),
      ('الْحَمْدُ لِلَّهِ', 'Al-Hamdulillâh', 'Louange à Allah', 33),
      ('اللَّهُ أَكْبَرُ', 'Allâhu Akbar', 'Allah est le Plus Grand', 34),
      ('لَا إِلَهَ إِلَّا اللَّهُ', 'Lâ ilâha illa-llâh', 'Nulle divinité sauf Allah', 100),
      ('أَسْتَغْفِرُ اللَّهَ', 'Astaghfirullâh', 'Je demande pardon à Allah', 100),
    ];
    int selectedIdx = 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Sami3aColors.bgNavy,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => ListenableBuilder(
          listenable: _ctrl,
          builder: (_, _) {
            final f = formulas[selectedIdx];
            final count = _ctrl.freeTasbihCount;
            final progress = (count % f.$4) / f.$4;
            final cycles = count ~/ f.$4;

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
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
                    Row(
                      children: [
                        const Text(
                          'Tasbih électronique',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            _ctrl.incrementFreeTasbih(reset: true);
                          },
                          icon: const Icon(Icons.refresh_rounded,
                              size: 16, color: Sami3aColors.coral),
                          label: const Text('Réinitialiser',
                              style: TextStyle(color: Sami3aColors.coral)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: formulas.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 7),
                        itemBuilder: (_, i) {
                          final active = i == selectedIdx;
                          return ChoiceChip(
                            label: Text('${formulas[i].$2} (×${formulas[i].$4})'),
                            selected: active,
                            onSelected: (_) => setModalState(() => selectedIdx = i),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      f.$1,
                      textDirection: TextDirection.rtl,
                      style: Sami3aTypography.quran(
                        fontSize: 32,
                        color: Sami3aColors.goldSoft,
                        height: 1.5,
                      ),
                    ),
                    Text(
                      f.$3,
                      style: const TextStyle(color: Colors.white60, fontSize: 13),
                    ),
                    const SizedBox(height: 20),
                    AppleTapScale(
                      pressedScale: 0.92,
                      onTap: () {
                        final nextCount = count + 1;
                        if (nextCount % f.$4 == 0) {
                          HapticFeedback.heavyImpact();
                        } else {
                          HapticFeedback.lightImpact();
                        }
                        _ctrl.incrementFreeTasbih();
                      },
                      child: SizedBox(
                        width: 176,
                        height: 176,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 176,
                              height: 176,
                              child: CircularProgressIndicator(
                                value: progress == 0 && count > 0 ? 1.0 : progress,
                                strokeWidth: 8,
                                backgroundColor: Colors.white12,
                                color: Sami3aColors.shazamCyan,
                                strokeCap: StrokeCap.round,
                              ),
                            ),
                            Container(
                              width: 150,
                              height: 150,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Sami3aColors.shazamBlueBright,
                                    Sami3aColors.shazamBlueDeep,
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Sami3aColors.shazamBlue.withValues(alpha: 0.45),
                                    blurRadius: 24,
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '$count',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 44,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    cycles > 0
                                        ? 'Cycle $cycles · Objectif ${f.$4}'
                                        : 'Objectif ${f.$4}',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Touchez le cercle à chaque invocation',
                      style: TextStyle(color: Colors.white38, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_ctrl, AudioPlayerController.instance]),
      builder: (context, _) {
        final q = _fold(_query);
        final bottomPad = AudioPlayerController.instance.hasTrack ? 210.0 : 116.0;
        final filtered = kAdhkarCategories.where((c) {
          if (q.isEmpty) return true;
          return _fold(c.title).contains(q) ||
              _fold(c.shortTitle).contains(q) ||
              c.arabicTitle.contains(_query);
        }).toList();

        final favorites = filtered
            .where((c) => _ctrl.favoriteAdhkarIds.contains(c.id))
            .toList();

        return ListView(
          padding: EdgeInsets.fromLTRB(16, 4, 16, bottomPad),
          children: [
            // Header row matching Mawaqit "Tous les Azkar" + Tasbih + Grid/List toggle
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Tous les Azkar',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                AppleTapScale(
                  pressedScale: 0.94,
                  haptic: true,
                  onTap: _openTasbihSheet,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: Sami3aColors.gold.withValues(alpha: 0.16),
                      border: Border.all(color: Sami3aColors.gold.withValues(alpha: 0.45)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.fingerprint_rounded,
                            color: Sami3aColors.goldSoft, size: 16),
                        SizedBox(width: 5),
                        Text(
                          'Tasbih',
                          style: TextStyle(
                            color: Sami3aColors.goldSoft,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.08),
                  ),
                  tooltip: _isGridMode ? 'Affichage liste' : 'Affichage grille',
                  icon: Icon(
                    _isGridMode ? Icons.format_list_bulleted_rounded : Icons.grid_view_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _isGridMode = !_isGridMode);
                  },
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Mawaqit Search Bar
            TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v.trim()),
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Rechercher en utilisant le titre…',
                hintStyle: const TextStyle(color: Sami3aColors.textMuted, fontSize: 13.5),
                prefixIcon: const Icon(Icons.search_rounded, color: Colors.white54),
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
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            if (favorites.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'Azkar favoris',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              _buildCollection(favorites),
            ],

            const SizedBox(height: 18),
            Text(
              'Tous les Azkar (${filtered.length})',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            if (filtered.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Text(
                  'Aucune invocation trouvée pour cette recherche.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54),
                ),
              )
            else
              _buildCollection(filtered),
          ],
        );
      },
    );
  }

  Widget _buildCollection(List<AdhkarCategory> items) {
    if (!_isGridMode) {
      return Column(
        children: items.map((cat) {
          final isFav = _ctrl.favoriteAdhkarIds.contains(cat.id);
          return GlassCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            onTap: () => _openCategory(cat),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: cat.accent.withValues(alpha: 0.16),
                  ),
                  child: Icon(cat.icon, color: cat.accent, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cat.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${cat.items.length} invocation${cat.items.length > 1 ? 's' : ''} · ${cat.arabicTitle}',
                        style: const TextStyle(color: Colors.white54, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    isFav ? Icons.star_rounded : Icons.star_border_rounded,
                    color: isFav ? Sami3aColors.gold : Colors.white38,
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    _ctrl.toggleFavoriteAdhkar(cat.id);
                  },
                ),
              ],
            ),
          );
        }).toList(),
      );
    }

    // Mawaqit signature 3-column dark tile grid!
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 9,
        mainAxisSpacing: 9,
        childAspectRatio: 0.78,
      ),
      itemBuilder: (_, i) {
        final cat = items[i];
        final isFav = _ctrl.favoriteAdhkarIds.contains(cat.id);
        return AppleTapScale(
          pressedScale: 0.95,
          haptic: true,
          onTap: () => _openCategory(cat),
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFF142242).withValues(alpha: 0.90),
                  const Color(0xFF0A1226).withValues(alpha: 0.94),
                ],
              ),
              border: Border.all(
                color: isFav
                    ? Sami3aColors.gold.withValues(alpha: 0.32)
                    : Colors.white.withValues(alpha: 0.09),
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -4,
                  top: -4,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _ctrl.toggleFavoriteAdhkar(cat.id);
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        isFav ? Icons.star_rounded : Icons.star_border_rounded,
                        size: 18,
                        color: isFav ? Colors.white : Colors.white38,
                      ),
                    ),
                  ),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 6),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: cat.accent.withValues(alpha: 0.16),
                        border: Border.all(color: cat.accent.withValues(alpha: 0.32)),
                      ),
                      child: Icon(cat.icon, color: Colors.white, size: 22),
                    ),
                    const SizedBox(height: 9),
                    Expanded(
                      child: Center(
                        child: Text(
                          cat.title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.2,
                            fontWeight: FontWeight.w600,
                            height: 1.22,
                          ),
                        ),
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
  }

  void _openCategory(AdhkarCategory category) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AdhkarDetailScreen(category: category)),
    );
  }
}

/// Interactive Hisn al-Muslim Adhkar reader with tap-to-count Tasbih circles & completion state.
class AdhkarDetailScreen extends StatefulWidget {
  final AdhkarCategory category;
  const AdhkarDetailScreen({super.key, required this.category});

  @override
  State<AdhkarDetailScreen> createState() => _AdhkarDetailScreenState();
}

class _AdhkarDetailScreenState extends State<AdhkarDetailScreen> {
  final Map<int, int> _counts = {};
  bool _showPhonetic = true;

  int _doneItems() {
    int n = 0;
    for (int i = 0; i < widget.category.items.length; i++) {
      if ((_counts[i] ?? 0) >= widget.category.items[i].repeatCount) n++;
    }
    return n;
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.category.items.length;
    final done = _doneItems();
    final ctrl = PrayerSpaceController.instance;

    return Scaffold(
      backgroundColor: Sami3aColors.bgDeep,
      appBar: AppBar(
        title: Column(
          children: [
            Text(
              widget.category.shortTitle,
              style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
            ),
            Text(
              widget.category.arabicTitle,
              style: const TextStyle(
                fontFamily: Sami3aTypography.arabicUiFontFamily,
                color: Sami3aColors.goldSoft,
                fontSize: 13.5,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _showPhonetic ? 'Masquer phonétique' : 'Afficher phonétique',
            icon: Icon(
              Icons.translate_rounded,
              color: _showPhonetic ? Sami3aColors.shazamCyan : Colors.white54,
            ),
            onPressed: () => setState(() => _showPhonetic = !_showPhonetic),
          ),
          ListenableBuilder(
            listenable: ctrl,
            builder: (_, _) {
              final fav = ctrl.favoriteAdhkarIds.contains(widget.category.id);
              return IconButton(
                icon: Icon(
                  fav ? Icons.star_rounded : Icons.star_border_rounded,
                  color: fav ? Sami3aColors.gold : Colors.white60,
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  ctrl.toggleFavoriteAdhkar(widget.category.id);
                },
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          LinearProgressIndicator(
            value: total > 0 ? done / total : 0,
            minHeight: 3,
            backgroundColor: Colors.white10,
            color: Sami3aColors.emerald,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 4),
            child: Row(
              children: [
                Text(
                  '$done / $total complétée${done > 1 ? 's' : ''}',
                  style: const TextStyle(
                    color: Sami3aColors.emerald,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                if (_counts.isNotEmpty)
                  GestureDetector(
                    onTap: () => setState(() => _counts.clear()),
                    child: const Text(
                      'Réinitialiser',
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 36),
              itemCount: widget.category.items.length,
              itemBuilder: (_, i) {
                final item = widget.category.items[i];
                final current = _counts[i] ?? 0;
                final completed = current >= item.repeatCount;
                final ratio = (current / item.repeatCount).clamp(0.0, 1.0);

                return GlassCard(
                  margin: const EdgeInsets.only(bottom: 12),
                  isHighlighted: completed,
                  highlightColor: Sami3aColors.emerald,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Arabic text
                      Text(
                        item.arabic,
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.rtl,
                        style: Sami3aTypography.quran(
                          fontSize: 25,
                          color: Colors.white,
                          height: 1.95,
                        ),
                      ),
                      if (_showPhonetic) ...[
                        const SizedBox(height: 12),
                        Text(
                          item.phonetic,
                          style: const TextStyle(
                            color: Sami3aColors.shazamCyan,
                            fontSize: 12.8,
                            height: 1.45,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Text(
                        item.french,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13.5,
                          height: 1.5,
                        ),
                      ),
                      if (item.virtue != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(11),
                            color: Sami3aColors.gold.withValues(alpha: 0.12),
                            border: Border.all(
                                color: Sami3aColors.gold.withValues(alpha: 0.28)),
                          ),
                          child: Text(
                            '✨ ${item.virtue}',
                            style: const TextStyle(
                              color: Sami3aColors.goldSoft,
                              fontSize: 11.8,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.source,
                              style: const TextStyle(
                                color: Colors.white38,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Copier l\'invocation',
                            icon: const Icon(Icons.copy_rounded,
                                color: Colors.white54, size: 18),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(
                                text: '${item.arabic}\n\n${item.french}\n(${item.source})',
                              ));
                              HapticFeedback.lightImpact();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Invocation copiée')),
                              );
                            },
                          ),
                          const SizedBox(width: 6),
                          // Tap-to-count circular pill
                          AppleTapScale(
                            pressedScale: 0.91,
                            onTap: () {
                              if (completed) return;
                              final next = current + 1;
                              if (next >= item.repeatCount) {
                                HapticFeedback.heavyImpact();
                              } else {
                                HapticFeedback.lightImpact();
                              }
                              setState(() => _counts[i] = next);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(24),
                                gradient: LinearGradient(
                                  colors: completed
                                      ? [Sami3aColors.emerald, const Color(0xFF047A59)]
                                      : [
                                          Sami3aColors.shazamBlueBright,
                                          Sami3aColors.shazamBlueDeep,
                                        ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: (completed
                                            ? Sami3aColors.emerald
                                            : Sami3aColors.shazamBlue)
                                        .withValues(alpha: 0.35),
                                    blurRadius: 12,
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: completed
                                        ? const Icon(Icons.check_rounded,
                                            color: Colors.black, size: 16)
                                        : CircularProgressIndicator(
                                            value: ratio,
                                            strokeWidth: 2.2,
                                            backgroundColor: Colors.white24,
                                            color: Colors.white,
                                          ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    completed
                                        ? 'Validé'
                                        : '$current / ${item.repeatCount}',
                                    style: TextStyle(
                                      color: completed ? Colors.black : Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
