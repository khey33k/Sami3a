import 'dart:math';
import 'package:flutter/material.dart';
import '../models/quran_models.dart';
import '../services/quran_repository.dart';
import '../theme/sami3a_theme.dart';
import '../widgets/reciter_avatar.dart';
import 'audio_tab.dart';

/// Feature #7B: Apple Music Replay & Apple Fitness-style Spiritual Statistics Dashboard.
///
/// Displays cumulative listening minutes, 30-day activity heatmap, Top Reciters with portraits,
/// Top Surahs ranked bars, Khatma progress, and Academy XP summary.
class Sami3aReplayScreen extends StatefulWidget {
  const Sami3aReplayScreen({super.key});

  @override
  State<Sami3aReplayScreen> createState() => _Sami3aReplayScreenState();
}

class _Sami3aReplayScreenState extends State<Sami3aReplayScreen> {
  final QuranRepository _repo = QuranRepository.instance;
  List<ReciterInfo> _reciters = const [];
  List<SurahInfo> _surahs = const [];

  @override
  void initState() {
    super.initState();
    _loadMetadata();
  }

  Future<void> _loadMetadata() async {
    final res = await Future.wait([
      _repo.fetchAllReciters(),
      _repo.fetchSurahs(),
    ]);
    if (!mounted) return;
    setState(() {
      _reciters = res[0] as List<ReciterInfo>;
      _surahs = res[1] as List<SurahInfo>;
    });
  }

  String _formatDuration(int totalSeconds) {
    if (totalSeconds < 60) return '${totalSeconds}s';
    final mins = totalSeconds ~/ 60;
    if (mins < 60) return '$mins min';
    final h = mins ~/ 60;
    final remM = mins % 60;
    return '${h}h ${remM.toString().padLeft(2, '0')}m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Sami3aColors.bgDeep,
      appBar: AppBar(
        title: const Text('Sami3a Replay · Statistiques'),
      ),
      body: ListenableBuilder(
        listenable: _repo,
        builder: (context, _) {
          final replay = _repo.replayStats;
          final academy = _repo.academyStats;
          final khatma = _repo.khatmaPlan;

          final recById = {for (final r in _reciters) r.id: r};
          final surahByNum = {for (final s in _surahs) s.number: s};

          final topReciters = replay.reciterSeconds.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          final topSurahs = replay.surahPlayCounts.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
            children: [
              // Apple Music Replay Hero Card
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF0088FF),
                      Color(0xFF3A25B8),
                      Color(0xFF0B1433),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Sami3aColors.shazamBlue.withValues(alpha: 0.35),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ],
                  border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset(
                            'assets/sami3a_logo.png',
                            width: 26,
                            height: 26,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                          child: const Text(
                            'SAMI3A REPLAY',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                        const Spacer(),
                        const Icon(Icons.auto_graph_rounded,
                            color: Sami3aColors.goldSoft, size: 22),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _formatDuration(replay.totalSeconds),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 38,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1.0,
                      ),
                    ),
                    const Text(
                      'Temps d\'écoute du Coran cumulé',
                      style: TextStyle(color: Colors.white70, fontSize: 13.5),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _MiniMetric(
                          value: '${replay.totalSessions}',
                          label: 'Sessions',
                        ),
                        _MiniMetric(
                          value: '${replay.activeDaysLast30}/30',
                          label: 'Jours actifs',
                        ),
                        _MiniMetric(
                          value: '${khatma.percent}%',
                          label: 'Khatma',
                        ),
                        _MiniMetric(
                          value: '${academy.xp} XP',
                          label: 'Niv. ${academy.level}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // 30-Day Activity Heatmap (Apple Fitness / GitHub style)
              GlassCard(
                margin: EdgeInsets.zero,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.calendar_month_rounded,
                            color: Sami3aColors.emerald, size: 18),
                        const SizedBox(width: 8),
                        const Text(
                          'Assiduité · 30 derniers jours',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${replay.activeDaysLast30} j',
                          style: const TextStyle(
                            color: Sami3aColors.emerald,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _build30DayHeatmap(replay.dailySeconds),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Top Reciters (with real portraits!)
              const Text(
                'Vos Récitateurs favoris',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              if (topReciters.isEmpty)
                const GlassCard(
                  margin: EdgeInsets.zero,
                  padding: EdgeInsets.all(18),
                  child: Text(
                    'Lancez quelques sourates dans Écouter pour voir apparaître votre classement personnel de récitateurs !',
                    style: TextStyle(color: Colors.white60, fontSize: 13),
                  ),
                )
              else
                ...topReciters.take(5).toList().asMap().entries.map((entry) {
                  final rank = entry.key + 1;
                  final recId = entry.value.key;
                  final secs = entry.value.value;
                  final maxSec = max(1, topReciters.first.value);
                  final rec = recById[recId];
                  return GlassCard(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    onTap: rec == null
                        ? null
                        : () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => AudioSurahList(reciter: rec)),
                            ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 24,
                          child: Text(
                            '#$rank',
                            style: TextStyle(
                              color: rank == 1 ? Sami3aColors.gold : Colors.white54,
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        if (rec != null)
                          ReciterAvatar(
                            reciter: rec,
                            size: 44,
                            borderRadius: BorderRadius.circular(12),
                            highlighted: rank == 1,
                          ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                rec?.name ?? 'Récitateur #$recId',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                ),
                              ),
                              const SizedBox(height: 5),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: (secs / maxSec).clamp(0.05, 1.0),
                                  minHeight: 5,
                                  backgroundColor: Colors.white12,
                                  color: rank == 1
                                      ? Sami3aColors.gold
                                      : Sami3aColors.shazamCyan,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          _formatDuration(secs),
                          style: const TextStyle(
                            color: Sami3aColors.shazamCyan,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  );
                }),

              const SizedBox(height: 18),

              // Top Surahs
              const Text(
                'Sourates les plus écoutées',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              if (topSurahs.isEmpty)
                const GlassCard(
                  margin: EdgeInsets.zero,
                  padding: EdgeInsets.all(18),
                  child: Text(
                    'Vos sourates les plus écoutées apparaîtront ici automatiquement.',
                    style: TextStyle(color: Colors.white60, fontSize: 13),
                  ),
                )
              else
                ...topSurahs.take(6).toList().asMap().entries.map((entry) {
                  final rank = entry.key + 1;
                  final sNum = entry.value.key;
                  final count = entry.value.value;
                  final maxCount = max(1, topSurahs.first.value);
                  final s = surahByNum[sNum];
                  return GlassCard(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 26,
                          child: Text(
                            '#$rank',
                            style: TextStyle(
                              color: rank == 1 ? Sami3aColors.gold : Colors.white54,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${s?.englishName ?? 'Sourate $sNum'} · $count écoute${count > 1 ? 's' : ''}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 5),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: (count / maxCount).clamp(0.08, 1.0),
                                  minHeight: 5,
                                  backgroundColor: Colors.white12,
                                  color: Sami3aColors.emerald,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (s != null) ...[
                          const SizedBox(width: 10),
                          Text(
                            s.nameArabic,
                            style: Sami3aTypography.quran(
                              fontSize: 19,
                              color: Sami3aColors.goldSoft,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }

  Widget _build30DayHeatmap(Map<String, int> dailySeconds) {
    final now = DateTime.now();
    final cells = <Widget>[];
    for (int i = 29; i >= 0; i--) {
      final dt = now.subtract(Duration(days: i));
      final key =
          '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
      final sec = dailySeconds[key] ?? 0;
      Color bg;
      if (sec >= 900) {
        bg = Sami3aColors.emerald;
      } else if (sec >= 300) {
        bg = Sami3aColors.emerald.withValues(alpha: 0.72);
      } else if (sec >= 60) {
        bg = Sami3aColors.shazamCyan.withValues(alpha: 0.55);
      } else if (sec > 0) {
        bg = Sami3aColors.shazamBlue.withValues(alpha: 0.45);
      } else {
        bg = Colors.white.withValues(alpha: 0.08);
      }
      cells.add(
        Tooltip(
          message: '${dt.day}/${dt.month} : ${_formatDuration(sec)}',
          child: Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              color: bg,
              border: i == 0
                  ? Border.all(color: Sami3aColors.gold, width: 1.4)
                  : null,
            ),
            child: Center(
              child: Text(
                '${dt.day}',
                style: TextStyle(
                  color: sec > 0 ? Colors.white : Colors.white30,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: cells,
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String value;
  final String label;
  const _MiniMetric({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 17,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
