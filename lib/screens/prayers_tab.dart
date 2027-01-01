import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/audio_player_controller.dart';
import '../services/ics_calendar_exporter.dart';
import '../services/location_and_mosque_service.dart';
import '../services/prayer_times_calculator.dart';
import '../theme/sami3a_theme.dart';
import '../widgets/mawaqit_solar_dial.dart';
import 'prayers/adhkar_view.dart';
import 'prayers/mosques_finder_view.dart';
import 'prayers/qibla_ar_view.dart';

/// Master Mawaqit-inspired "Prières" Hub combining:
/// 1. Horaires de prière (24-Hour Mawaqit Solar Dial + Live Countdown + Monthly Calendar)
/// 2. Mosquées proches (Interactive map + Iqama times + Mosque selector)
/// 3. Tous les Azkar (3-column Mawaqit Grid + Favorites + Interactive Reader & Tasbih)
/// 4. Qibla & Réalité Augmentée (Magnetic Compass + Live AR Camera 3D Kaaba Beacon)
class PrayersTab extends StatefulWidget {
  const PrayersTab({super.key});

  @override
  State<PrayersTab> createState() => _PrayersTabState();
}

class _PrayersTabState extends State<PrayersTab> {
  final PrayerSpaceController _ctrl = PrayerSpaceController.instance;
  Timer? _clockTimer;
  DateTime _now = DateTime.now();

  /// Sub-section inside Prières tab: 0 = Prières, 1 = Mosquées, 2 = Azkar, 3 = Qibla AR
  int _section = 0;

  /// Inside Prières (0): 0 = Cadran 24h, 1 = Liste, 2 = Calendrier mensuel
  int _prayerSubView = 0;

  /// Active month displayed in the full monthly calendar sub-view.
  late DateTime _calendarMonth;

  static const List<String> _fullMonthsFr = [
    'Janvier',
    'Février',
    'Mars',
    'Avril',
    'Mai',
    'Juin',
    'Juillet',
    'Août',
    'Septembre',
    'Octobre',
    'Novembre',
    'Décembre',
  ];

  @override
  void initState() {
    super.initState();
    _calendarMonth = DateTime(_now.year, _now.month, 1);
    _ctrl.init();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  void _openIosCalendarExportSheet({DateTime? focusMonth}) {
    final targetMonth = focusMonth ?? _calendarMonth;
    final daysInTargetMonth =
        DateTime(targetMonth.year, targetMonth.month + 1, 0).day;
    final monthName =
        '${_fullMonthsFr[targetMonth.month - 1]} ${targetMonth.year}';

    // Range mode: 'month', '7', '30', '90'
    String rangeMode = focusMonth != null ? 'month' : '30';
    final selectedPrayers = <PrayerKind>{
      PrayerKind.fajr,
      PrayerKind.dhuhr,
      PrayerKind.asr,
      PrayerKind.maghrib,
      PrayerKind.isha,
    };
    bool includeImsak = false;
    int? alarmMinutes = 0;
    bool exporting = false;

    PrayerIcsExportOptions buildOptions() {
      final DateTime start;
      final int days;
      if (rangeMode == 'month') {
        start = DateTime(targetMonth.year, targetMonth.month, 1);
        days = daysInTargetMonth;
      } else {
        start = DateTime(_now.year, _now.month, _now.day);
        days = int.parse(rangeMode);
      }
      final m = _ctrl.selectedMosque;
      return PrayerIcsExportOptions(
        startDate: start,
        daysCount: days,
        includedPrayers: selectedPrayers,
        includeImsak: includeImsak,
        alarmMinutesBefore: alarmMinutes,
        locationLabel: m != null && m.city.isNotEmpty ? m.city : _ctrl.cityLabel,
        mosqueName: m?.name,
        mosqueAddress: m?.address,
        iqamaOffsets: m?.iqamaOffsets ?? const {},
        method: _ctrl.method,
        hanafiAsr: _ctrl.hanafiAsr,
        latitude: m?.latitude ?? _ctrl.latitude,
        longitude: m?.longitude ?? _ctrl.longitude,
      );
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Sami3aColors.bgNavy,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final opts = buildOptions();
          final totalEvents = PrayerIcsGenerator.countEvents(opts);

          Future<void> triggerExport({required bool preferNativeShare}) async {
            if (totalEvents == 0) return;
            final messenger = ScaffoldMessenger.of(context);
            setModalState(() => exporting = true);
            HapticFeedback.mediumImpact();
            try {
              final ics = PrayerIcsGenerator.generate(opts);
              final mStr =
                  opts.startDate.month.toString().padLeft(2, '0');
              final slug = (_ctrl.selectedMosque?.name ?? _ctrl.cityLabel)
                  .toLowerCase()
                  .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
                  .replaceAll(RegExp(r'^_|_$'), '');
              final filename =
                  'sami3a_prieres_${slug.isEmpty ? 'calendrier' : slug}_${opts.startDate.year}$mStr.ics';
              final msg = await exportIcsToCalendar(
                ics,
                filename,
                preferNativeShare: preferNativeShare,
              );
              if (ctx.mounted) Navigator.pop(ctx);
              messenger.showSnackBar(SnackBar(content: Text(msg)));
            } finally {
              if (ctx.mounted) setModalState(() => exporting = false);
            }
          }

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
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(13),
                          gradient: const LinearGradient(
                            colors: [
                              Sami3aColors.shazamBlueBright,
                              Color(0xFF5D34EC),
                            ],
                          ),
                        ),
                        child: const Icon(Icons.event_available_rounded,
                            color: Colors.white, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Exporter vers Calendrier iOS',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${_ctrl.selectedMosque?.name ?? _ctrl.cityLabel} · ${_ctrl.method.shortLabel}',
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
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: Colors.white.withValues(alpha: 0.06),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.1)),
                    ),
                    child: const Text(
                      'Génère un fichier Apple iCalendar (.ics) compatible iPhone, iPad & Mac avec rappels natifs et mise à jour sans doublon.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        height: 1.38,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Period selection
                  const Text(
                    'PÉRIODE À EXPORTER',
                    style: TextStyle(
                      color: Sami3aColors.gold,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ChoiceChip(
                        label: Text('$monthName ($daysInTargetMonth j)'),
                        selected: rangeMode == 'month',
                        onSelected: (_) =>
                            setModalState(() => rangeMode = 'month'),
                      ),
                      ChoiceChip(
                        label: const Text('7 jours'),
                        selected: rangeMode == '7',
                        onSelected: (_) =>
                            setModalState(() => rangeMode = '7'),
                      ),
                      ChoiceChip(
                        label: const Text('30 jours'),
                        selected: rangeMode == '30',
                        onSelected: (_) =>
                            setModalState(() => rangeMode = '30'),
                      ),
                      ChoiceChip(
                        label: const Text('90 jours'),
                        selected: rangeMode == '90',
                        onSelected: (_) =>
                            setModalState(() => rangeMode = '90'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Prayers selection
                  const Text(
                    'PRIÈRES INCLUSES',
                    style: TextStyle(
                      color: Sami3aColors.shazamCyan,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 7,
                    runSpacing: 6,
                    children: [
                      for (final k in PrayerKind.values)
                        FilterChip(
                          label: Text(k.labelFr),
                          selected: selectedPrayers.contains(k),
                          onSelected: (v) {
                            setModalState(() {
                              if (v) {
                                selectedPrayers.add(k);
                              } else if (selectedPrayers.length > 1 ||
                                  includeImsak) {
                                selectedPrayers.remove(k);
                              }
                            });
                          },
                        ),
                      FilterChip(
                        label: const Text('Imsak'),
                        selected: includeImsak,
                        onSelected: (v) =>
                            setModalState(() => includeImsak = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Native iOS Calendar VALARM reminder
                  const Text(
                    'RAPPEL NATIF CALENDRIER iOS',
                    style: TextStyle(
                      color: Sami3aColors.emerald,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 7,
                    runSpacing: 6,
                    children: [
                      for (final opt in const [
                        (0, "À l'heure"),
                        (5, '5 min avant'),
                        (10, '10 min avant'),
                        (15, '15 min avant'),
                        (null, 'Aucun'),
                      ])
                        ChoiceChip(
                          label: Text(opt.$2),
                          selected: alarmMinutes == opt.$1,
                          onSelected: (_) =>
                              setModalState(() => alarmMinutes = opt.$1),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Primary iOS Calendar direct export button
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Sami3aColors.shazamBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: exporting
                        ? null
                        : () => triggerExport(preferNativeShare: false),
                    icon: exporting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.calendar_month_rounded, size: 20),
                    label: Text(
                      'Ajouter au Calendrier iOS ($totalEvents événements · .ics)',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Secondary native iOS Share Sheet button (ideal for standalone Home-Screen PWA)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Sami3aColors.shazamCyan,
                      side: BorderSide(
                          color: Sami3aColors.shazamCyan.withValues(alpha: 0.45)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: exporting
                        ? null
                        : () => triggerExport(preferNativeShare: true),
                    icon: const Icon(Icons.ios_share_rounded, size: 18),
                    label: const Text(
                      'Partager le fichier .ics (AirDrop / iOS)',
                      style: TextStyle(fontWeight: FontWeight.w700),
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

  void _openCityAndMethodSheet() {
    final searchCtrl = TextEditingController();
    List<CityPreset> results = kPopularCities;
    bool searching = false;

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
          initialChildSize: 0.76,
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
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Ville & Méthode de calcul',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Sami3aColors.shazamBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            final ok = await _ctrl.locateViaGps();
                            if (!ctx.mounted) return;
                            if (ok) {
                              Navigator.pop(ctx);
                            } else {
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Autorisez la géolocalisation ou sélectionnez une ville ci-dessous.'),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.my_location_rounded, size: 16),
                          label: const Text('GPS'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: searchCtrl,
                      onChanged: (v) async {
                        setModalState(() => searching = true);
                        final found = await _ctrl.searchCities(v);
                        if (ctx.mounted) {
                          setModalState(() {
                            results = found;
                            searching = false;
                          });
                        }
                      },
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Rechercher une ville (ex: Metz, Paris, Casablanca…)',
                        hintStyle: const TextStyle(
                            color: Sami3aColors.textMuted, fontSize: 13),
                        prefixIcon: const Icon(Icons.search_rounded,
                            color: Sami3aColors.shazamCyan),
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
                child: ListView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  children: [
                    if (searching)
                      const Padding(
                        padding: EdgeInsets.all(14),
                        child: Center(
                          child: CircularProgressIndicator(
                              color: Sami3aColors.shazamCyan, strokeWidth: 2),
                        ),
                      ),
                    const Text(
                      'VILLES',
                      style: TextStyle(
                        color: Sami3aColors.shazamCyan,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final c in results)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.location_city_rounded,
                            color: Colors.white60, size: 20),
                        title: Text(
                          c.fullLabel,
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w700),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded,
                            color: Colors.white38),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          _ctrl.setCity(
                            label: c.fullLabel,
                            lat: c.latitude,
                            lng: c.longitude,
                            newMethod: c.suggestedMethod,
                          );
                          Navigator.pop(ctx);
                        },
                      ),
                    const SizedBox(height: 14),
                    const Text(
                      'CONVENTION DE CALCUL',
                      style: TextStyle(
                        color: Sami3aColors.gold,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final m in PrayerCalculationMethod.values)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          _ctrl.method == m
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          color: _ctrl.method == m
                              ? Sami3aColors.emerald
                              : Colors.white38,
                          size: 20,
                        ),
                        title: Text(
                          m.labelFr,
                          style: TextStyle(
                            color: _ctrl.method == m
                                ? Sami3aColors.emerald
                                : Colors.white,
                            fontWeight: _ctrl.method == m
                                ? FontWeight.w800
                                : FontWeight.w500,
                            fontSize: 13.5,
                          ),
                        ),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          _ctrl.setCalculationMethod(m);
                          setModalState(() {});
                        },
                      ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Asr selon l\'école Hanafite',
                          style: TextStyle(color: Colors.white, fontSize: 14)),
                      value: _ctrl.hanafiAsr,
                      activeThumbColor: Sami3aColors.emerald,
                      onChanged: (v) {
                        _ctrl.setHanafiAsr(v);
                        setModalState(() {});
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_ctrl, AudioPlayerController.instance]),
      builder: (context, _) {
        final today = _ctrl.scheduleFor(_now);
        final tomorrow = _ctrl.scheduleFor(_now.add(const Duration(days: 1)));
        final next = today.nextPrayer(_now, tomorrow);
        final remaining = next.time.difference(_now);

        return Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // Top Mawaqit Sub-Navigation Bar: Prières | Mosquées | Azkar | Qibla AR
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: Colors.white.withValues(alpha: 0.08),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.12)),
                    ),
                    child: Row(
                      children: [
                        _TopSectionPill(
                          icon: Icons.access_time_filled_rounded,
                          label: 'Prières',
                          selected: _section == 0,
                          onTap: () => setState(() => _section = 0),
                        ),
                        _TopSectionPill(
                          icon: Icons.mosque_rounded,
                          label: 'Mosquées',
                          selected: _section == 1,
                          onTap: () => setState(() => _section = 1),
                        ),
                        _TopSectionPill(
                          icon: Icons.volunteer_activism_rounded,
                          label: 'Azkar',
                          selected: _section == 2,
                          onTap: () => setState(() => _section = 2),
                        ),
                        _TopSectionPill(
                          icon: Icons.explore_rounded,
                          label: 'Qibla AR',
                          selected: _section == 3,
                          accent: Sami3aColors.emerald,
                          onTap: () => setState(() => _section = 3),
                        ),
                      ],
                    ),
                  ),
                ),

                Expanded(
                  child: IndexedStack(
                    index: _section,
                    children: [
                      _buildPrayerTimesHome(today, next, remaining),
                      MosquesFinderView(
                        onMosqueSelected: () => setState(() => _section = 0),
                      ),
                      const AdhkarView(),
                      QiblaArView(onTapLocation: _openCityAndMethodSheet),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPrayerTimesHome(
    DailyPrayerSchedule today,
    ({PrayerKind kind, DateTime time, bool isTomorrow}) next,
    Duration remaining,
  ) {
    final hijri = PrayerTimesCalculator.gregorianToHijri(_now);
    final greg = PrayerTimesCalculator.formatGregorianFr(_now);
    final hasMiniPlayer = AudioPlayerController.instance.hasTrack;
    final bottomPad = hasMiniPlayer ? 210.0 : 116.0;
    final mosque = _ctrl.selectedMosque;

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 2, 16, bottomPad),
      children: [
        // 1. Mawaqit Signature Countdown Header: "Maghrib dans 00:40" + Bell + Search
        Row(
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '${next.kind.labelFr} dans ',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      PrayerTimesCalculator.formatCountdown(remaining),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              style: IconButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.10),
              ),
              tooltip: 'Exporter vers Calendrier iOS (.ics)',
              icon: const Icon(
                Icons.event_available_rounded,
                color: Sami3aColors.shazamCyan,
                size: 20,
              ),
              onPressed: () {
                HapticFeedback.selectionClick();
                _openIosCalendarExportSheet();
              },
            ),
            const SizedBox(width: 6),
            IconButton(
              visualDensity: VisualDensity.compact,
              style: IconButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.10),
              ),
              tooltip: 'Rappels Adhan',
              icon: Icon(
                _ctrl.prayerAlerts[next.kind] == true
                    ? Icons.notifications_active_rounded
                    : Icons.notifications_none_rounded,
                color: _ctrl.prayerAlerts[next.kind] == true
                    ? Sami3aColors.goldSoft
                    : Colors.white70,
                size: 20,
              ),
              onPressed: () {
                HapticFeedback.selectionClick();
                _ctrl.togglePrayerAlert(next.kind);
              },
            ),
            const SizedBox(width: 6),
            IconButton(
              visualDensity: VisualDensity.compact,
              style: IconButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.10),
              ),
              tooltip: 'Rechercher une mosquée',
              icon: const Icon(Icons.search_rounded, color: Colors.white, size: 20),
              onPressed: () => setState(() => _section = 1),
            ),
          ],
        ),

        const SizedBox(height: 8),

        // 2. Mosque / City Dropdown Pill (matching Mawaqit "Mosquée Assalam de Tomblaine v")
        AppleTapScale(
          pressedScale: 0.98,
          haptic: true,
          onTap: _openCityAndMethodSheet,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: Colors.white.withValues(alpha: 0.10),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            ),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6B36F4), Sami3aColors.shazamBlue],
                    ),
                  ),
                  child: Icon(
                    mosque != null
                        ? Icons.mosque_rounded
                        : Icons.location_on_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mosque?.name ?? _ctrl.cityLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        '${_ctrl.method.shortLabel}${mosque != null ? ' · ${mosque.city}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Sami3aColors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down_rounded,
                    color: Colors.white70),
              ],
            ),
          ),
        ),

        const SizedBox(height: 8),

        // 3. Dual Hijri & Gregorian Date ("22 Rajab 1448 | jeu. 31 déc.")
        Row(
          children: [
            Text(
              '${hijri.formattedFr}  |  $greg',
              style: const TextStyle(
                color: Sami3aColors.goldSoft,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: () => setState(() => _section = 3),
              child: Text(
                'Qibla ${_ctrl.qiblaBearing.round()}°',
                style: const TextStyle(
                  color: Sami3aColors.shazamCyan,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // 4. Mawaqit Sub-View Pills: Cadran 24h | Liste | Calendrier
        Row(
          children: [
            _SubViewPill(
              label: 'Cadran 24h',
              selected: _prayerSubView == 0,
              onTap: () => setState(() => _prayerSubView = 0),
            ),
            const SizedBox(width: 8),
            _SubViewPill(
              label: 'Horaires',
              selected: _prayerSubView == 1,
              onTap: () => setState(() => _prayerSubView = 1),
            ),
            const SizedBox(width: 8),
            _SubViewPill(
              label: 'Calendrier',
              selected: _prayerSubView == 2,
              onTap: () => setState(() => _prayerSubView = 2),
            ),
          ],
        ),

        const SizedBox(height: 12),

        if (_prayerSubView == 0) ...[
          // 5. THE ICONIC MAWAQIT 24-HOUR SOLAR DIAL
          MawaqitSolarDial(
            schedule: today,
            now: _now,
            nextPrayerKind: next.kind,
            alerts: _ctrl.prayerAlerts,
            iqamaOffsets: mosque?.iqamaOffsets ?? const {},
            onToggleAlert: (k) => _ctrl.togglePrayerAlert(k),
          ),
          const SizedBox(height: 10),
          // Footer: Imsak & Jumu'a (matching Mawaqit screenshot 3!)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Imsak ${PrayerTimesCalculator.formatHm(today.imsak)}',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Jumu\'a ${mosque?.jumuaTime ?? PrayerTimesCalculator.formatHm(today.jumua)}',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ] else if (_prayerSubView == 1) ...[
          _buildPrayerListView(today, next.kind, mosque),
        ] else ...[
          _buildMonthlyCalendarView(),
        ],
      ],
    );
  }

  Widget _buildPrayerListView(
    DailyPrayerSchedule today,
    PrayerKind nextKind,
    MosqueEntry? mosque,
  ) {
    return Column(
      children: [
        for (final k in PrayerKind.values) ...[
          Builder(
            builder: (_) {
              final isNext = k == nextKind;
              final dt = today.timeFor(k);
              final iqama =
                  mosque?.iqamaOffsets[k] ?? k.defaultIqamaMinutes;
              final alertOn = _ctrl.prayerAlerts[k] ?? false;

              return GlassCard(
                margin: const EdgeInsets.only(bottom: 8),
                isHighlighted: isNext,
                highlightColor: const Color(0xFF6B36F4),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                onTap: () {
                  HapticFeedback.selectionClick();
                  _ctrl.togglePrayerAlert(k);
                },
                child: Row(
                  children: [
                    SizedBox(
                      width: 82,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            k.labelFr,
                            style: TextStyle(
                              color: isNext ? Colors.white : Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                            ),
                          ),
                          Text(
                            k.labelAr,
                            style: const TextStyle(
                              fontFamily: Sami3aTypography.arabicUiFontFamily,
                              color: Sami3aColors.goldSoft,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (k.isObligatory)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        margin: const EdgeInsets.only(right: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                        child: Text(
                          'Iqama +$iqama m',
                          style: const TextStyle(
                            color: Sami3aColors.shazamCyan,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    Text(
                      PrayerTimesCalculator.formatHm(dt),
                      style: TextStyle(
                        color: isNext ? Sami3aColors.goldSoft : Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      alertOn
                          ? Icons.notifications_active_rounded
                          : Icons.notifications_off_outlined,
                      color: alertOn ? Sami3aColors.gold : Colors.white38,
                      size: 20,
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildMonthlyCalendarView() {
    final daysInMonth =
        DateTime(_calendarMonth.year, _calendarMonth.month + 1, 0).day;
    final days = List.generate(
      daysInMonth,
      (i) => DateTime(_calendarMonth.year, _calendarMonth.month, i + 1),
    );
    final monthLabel =
        '${_fullMonthsFr[_calendarMonth.month - 1]} ${_calendarMonth.year}';
    final midHijri = PrayerTimesCalculator.gregorianToHijri(
      DateTime(_calendarMonth.year, _calendarMonth.month, 15),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Prominent iOS Calendar Export Banner Card
        AppleTapScale(
          pressedScale: 0.97,
          haptic: true,
          onTap: () => _openIosCalendarExportSheet(focusMonth: _calendarMonth),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0077FF), Color(0xFF5D34EC)],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
              boxShadow: [
                BoxShadow(
                  color: Sami3aColors.shazamBlue.withValues(alpha: 0.34),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                  child: const Icon(Icons.event_available_rounded,
                      color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Exporter vers Calendrier iOS',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Importer $monthLabel (.ics) avec alertes Apple',
                        style: const TextStyle(
                          color: Color(0xD9FFFFFF),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.ios_share_rounded, color: Colors.white, size: 20),
              ],
            ),
          ),
        ),

        // Month Navigation Header + Full Monthly Table
        GlassCard(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _calendarMonth = DateTime(
                            _calendarMonth.year, _calendarMonth.month - 1, 1);
                      });
                    },
                    icon: const Icon(Icons.chevron_left_rounded,
                        color: Colors.white),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          monthLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${midHijri.monthNameFr} ${midHijri.year}',
                          style: const TextStyle(
                            color: Sami3aColors.goldSoft,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _calendarMonth = DateTime(
                            _calendarMonth.year, _calendarMonth.month + 1, 1);
                      });
                    },
                    icon: const Icon(Icons.chevron_right_rounded,
                        color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text('Jour',
                        style: TextStyle(
                            color: Sami3aColors.gold,
                            fontSize: 11,
                            fontWeight: FontWeight.w800)),
                  ),
                  Expanded(
                      child: Text('Fajr',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Colors.white60,
                              fontSize: 11,
                              fontWeight: FontWeight.w700))),
                  Expanded(
                      child: Text('Duhr',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Colors.white60,
                              fontSize: 11,
                              fontWeight: FontWeight.w700))),
                  Expanded(
                      child: Text('Asr',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Colors.white60,
                              fontSize: 11,
                              fontWeight: FontWeight.w700))),
                  Expanded(
                      child: Text('Magh.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Colors.white60,
                              fontSize: 11,
                              fontWeight: FontWeight.w700))),
                  Expanded(
                      child: Text('Isha',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Colors.white60,
                              fontSize: 11,
                              fontWeight: FontWeight.w700))),
                ],
              ),
              const Divider(color: Colors.white12, height: 14),
              for (final d in days)
                Builder(
                  builder: (_) {
                    final s = _ctrl.scheduleFor(d);
                    final isToday = d.year == _now.year &&
                        d.month == _now.month &&
                        d.day == _now.day;
                    final isFriday = d.weekday == DateTime.friday;
                    return Container(
                      padding:
                          const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: isToday
                            ? Sami3aColors.shazamBlue.withValues(alpha: 0.28)
                            : (isFriday
                                ? Sami3aColors.gold.withValues(alpha: 0.08)
                                : Colors.transparent),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              PrayerTimesCalculator.formatGregorianFr(d),
                              style: TextStyle(
                                color: isToday
                                    ? Sami3aColors.shazamCyan
                                    : (isFriday
                                        ? Sami3aColors.goldSoft
                                        : Colors.white),
                                fontSize: 11.5,
                                fontWeight: isToday || isFriday
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                          for (final k in const [
                            PrayerKind.fajr,
                            PrayerKind.dhuhr,
                            PrayerKind.asr,
                            PrayerKind.maghrib,
                            PrayerKind.isha,
                          ])
                            Expanded(
                              child: Text(
                                PrayerTimesCalculator.formatHm(s.timeFor(k)),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: isToday ? Colors.white : Colors.white70,
                                  fontSize: 11,
                                  fontWeight: isToday
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TopSectionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _TopSectionPill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.accent = const Color(0xFF6B36F4),
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: selected ? accent.withValues(alpha: 0.34) : Colors.transparent,
            border: Border.all(
              color: selected ? accent.withValues(alpha: 0.72) : Colors.transparent,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon,
                  size: 17, color: selected ? Colors.white : Colors.white54),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? Colors.white : Colors.white54,
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubViewPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SubViewPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6.5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: selected
              ? const Color(0xFF5D34EC)
              : Colors.white.withValues(alpha: 0.08),
          border: Border.all(
            color: selected
                ? Colors.white.withValues(alpha: 0.35)
                : Colors.white.withValues(alpha: 0.12),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.white70,
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
