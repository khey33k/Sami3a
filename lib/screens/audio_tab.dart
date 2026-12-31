import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import '../models/quran_models.dart';
import '../services/quran_repository.dart';
import '../theme/sami3a_theme.dart';

/// Upgraded Audio / Récitateurs tab with expanded reciters, surah search,
/// and a sleek Shazam/Apple-Music-inspired full-screen player.
class AudioTab extends StatelessWidget {
  const AudioTab({super.key});

  static const List<ReciterInfo> reciters = [
    ReciterInfo(
      key: 'afs',
      name: 'Mishary Rashid Alafasy',
      style: 'Hafs · Voix claire & mélodieuse',
      server: '8',
    ),
    ReciterInfo(
      key: 'sds',
      name: 'Abdul Rahman Al-Sudais',
      style: 'Imam de La Mecque · Masjid Al-Haram',
      server: '11',
    ),
    ReciterInfo(
      key: 'maher',
      name: 'Maher Al-Muaiqly',
      style: 'Imam de La Mecque · Récitation posée',
      server: '12',
    ),
    ReciterInfo(
      key: 'yasser',
      name: 'Yasser Al-Dosari',
      style: 'Imam de La Mecque · Style émouvant',
      server: '11',
    ),
    ReciterInfo(
      key: 'shur',
      name: 'Saud Al-Shuraim',
      style: 'Hafs · Rythme fluide',
      server: '7',
    ),
    ReciterInfo(
      key: 's_gmd',
      name: 'Saad Al-Ghamdi',
      style: 'Hafs · Idéal pour la mémorisation',
      server: '7',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 14, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Écouter',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Récitateurs renommés · Audio haute qualité',
                    style: TextStyle(color: Sami3aColors.textMuted, fontSize: 13),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 100),
                itemCount: reciters.length,
                itemBuilder: (ctx, i) {
                  final reciter = reciters[i];
                  return GlassCard(
                    onTap: () => Navigator.push(
                      ctx,
                      MaterialPageRoute(
                        builder: (_) => AudioSurahList(reciter: reciter),
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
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
                                color: Sami3aColors.shazamBlue.withValues(alpha: 0.3),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.graphic_eq_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                reciter.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                reciter.style,
                                style: const TextStyle(
                                  color: Sami3aColors.textMuted,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Sami3aColors.shazamBlue.withValues(alpha: 0.2),
                          ),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            color: Sami3aColors.shazamBlueBright,
                            size: 24,
                          ),
                        ),
                      ],
                    ),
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

class AudioSurahList extends StatefulWidget {
  final ReciterInfo reciter;
  const AudioSurahList({super.key, required this.reciter});

  @override
  State<AudioSurahList> createState() => _AudioSurahListState();
}

class _AudioSurahListState extends State<AudioSurahList> {
  late Future<List<SurahInfo>> _surahsFuture;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _surahsFuture = QuranRepository.instance.fetchSurahs();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Sami3aColors.bgDeep,
      appBar: AppBar(title: Text(widget.reciter.name)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Filtrer une sourate…',
                hintStyle: const TextStyle(color: Sami3aColors.textMuted),
                prefixIcon: const Icon(Icons.search_rounded, color: Sami3aColors.shazamBlueBright),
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
                final allSurahs = snap.data!;
                final filtered = _query.isEmpty
                    ? allSurahs
                    : allSurahs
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
                    return GlassCard(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                      onTap: () => Navigator.push(
                        ctx,
                        MaterialPageRoute(
                          builder: (_) => FullPlayerScreen(
                            reciter: widget.reciter,
                            surahs: allSurahs,
                            initialIndex: surah.number - 1,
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
                                  '${surah.numberOfAyahs} versets',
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
                              color: Sami3aColors.goldSoft,
                              fontSize: 18,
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

class FullPlayerScreen extends StatefulWidget {
  final ReciterInfo reciter;
  final List<SurahInfo> surahs;
  final int initialIndex;

  const FullPlayerScreen({
    super.key,
    required this.reciter,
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
  bool _isLooping = false;
  double _playbackRate = 1.0;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;

  SurahInfo get _surah => widget.surahs[_currentIndex];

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
      if (mounted) setState(() => _isPlaying = s == PlayerState.playing);
    });
    _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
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
    });
    await _player.play(UrlSource(widget.reciter.surahAudioUrl(_surah.number)));
    await _player.setPlaybackRate(_playbackRate);
  }

  Future<void> _cycleSpeed() async {
    const speeds = [0.75, 1.0, 1.25, 1.5];
    final nextIdx = (speeds.indexOf(_playbackRate) + 1) % speeds.length;
    setState(() => _playbackRate = speeds[nextIdx]);
    await _player.setPlaybackRate(_playbackRate);
  }

  @override
  void dispose() {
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
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Text(
                        'EN LECTURE',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white60,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
                const Spacer(),
                // Artwork Card
                Container(
                  width: 240,
                  height: 240,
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
                              style: const TextStyle(
                                color: Sami3aColors.goldSoft,
                                fontSize: 34,
                                fontWeight: FontWeight.bold,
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
                const SizedBox(height: 28),
                Text(
                  _surah.englishName,
                  style: const TextStyle(
                    fontSize: 26,
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.reciter.name,
                  style: const TextStyle(
                    fontSize: 15,
                    color: Sami3aColors.shazamCyan,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 22),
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
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      icon: Icon(
                        Icons.repeat_rounded,
                        color: _isLooping ? Sami3aColors.shazamCyan : Colors.white38,
                      ),
                      onPressed: () => setState(() => _isLooping = !_isLooping),
                    ),
                    IconButton(
                      icon: const Icon(Icons.skip_previous_rounded, size: 36, color: Colors.white),
                      onPressed: _currentIndex > 0
                          ? () {
                              setState(() => _currentIndex--);
                              _playCurrent();
                            }
                          : null,
                    ),
                    GestureDetector(
                      onTap: () => _isPlaying ? _player.pause() : _player.resume(),
                      child: Container(
                        width: 74,
                        height: 74,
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
                        child: Icon(
                          _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                          size: 42,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.skip_next_rounded, size: 36, color: Colors.white),
                      onPressed: _currentIndex + 1 < widget.surahs.length
                          ? () {
                              setState(() => _currentIndex++);
                              _playCurrent();
                            }
                          : null,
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
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
