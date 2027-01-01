import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/audio_player_controller.dart';
import '../../services/location_and_mosque_service.dart';
import '../../services/prayer_times_calculator.dart';
import '../../theme/sami3a_theme.dart';

/// Mawaqit-inspired Nearby Mosques Finder with interactive dark tactical map canvas,
/// live OpenStreetMap mosque lookup, GPS relocate, city search, and Iqama cards.
class MosquesFinderView extends StatefulWidget {
  final VoidCallback onMosqueSelected;
  const MosquesFinderView({super.key, required this.onMosqueSelected});

  @override
  State<MosquesFinderView> createState() => _MosquesFinderViewState();
}

class _MosquesFinderViewState extends State<MosquesFinderView> {
  final PrayerSpaceController _ctrl = PrayerSpaceController.instance;
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  int _focusedIndex = 0;

  @override
  void initState() {
    super.initState();
    _ctrl.fetchNearbyMosques();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_ctrl, AudioPlayerController.instance]),
      builder: (context, _) {
        final q = _query.trim().toLowerCase();
        final mosques = _ctrl.nearbyMosques.where((m) {
          if (q.isEmpty) return true;
          return m.name.toLowerCase().contains(q) ||
              m.city.toLowerCase().contains(q) ||
              m.arabicName.contains(_query.trim());
        }).toList();

        final safeIdx =
            mosques.isEmpty ? 0 : _focusedIndex.clamp(0, mosques.length - 1);
        final featured = mosques.isNotEmpty ? mosques[safeIdx] : null;

        return Column(
          children: [
            // Top Search Bar + GPS Locate Button (inspired by Mawaqit screenshot 4)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (v) => setState(() {
                        _query = v;
                        _focusedIndex = 0;
                      }),
                      style: const TextStyle(color: Colors.white, fontSize: 13.5),
                      decoration: InputDecoration(
                        hintText: 'Recherchez une mosquée ou ville…',
                        hintStyle: const TextStyle(
                            color: Sami3aColors.textMuted, fontSize: 13),
                        prefixIcon:
                            const Icon(Icons.search_rounded, color: Colors.white60),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded,
                                    color: Colors.white54, size: 18),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() => _query = '');
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.09),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AppleTapScale(
                    pressedScale: 0.92,
                    haptic: true,
                    onTap: () async {
                      final ok = await _ctrl.locateViaGps();
                      if (!context.mounted) return;
                      if (!ok) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Position GPS non autorisée — choisissez une ville dans la barre ci-dessus.',
                            ),
                          ),
                        );
                      }
                    },
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Sami3aColors.shazamBlue.withValues(alpha: 0.25),
                        border: Border.all(
                            color: Sami3aColors.shazamCyan.withValues(alpha: 0.5)),
                      ),
                      child: _ctrl.isLocating
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Sami3aColors.shazamCyan,
                              ),
                            )
                          : const Icon(Icons.my_location_rounded,
                              color: Sami3aColors.shazamCyan, size: 20),
                    ),
                  ),
                ],
              ),
            ),

            // Interactive Dark Mawaqit-Style Mosque Pin Map Canvas
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: SizedBox(
                  height: 196,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomPaint(
                        painter: _MosqueRadarMapPainter(
                          userLat: _ctrl.latitude,
                          userLng: _ctrl.longitude,
                        ),
                      ),
                      // User Blue Position Dot
                      Center(
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Sami3aColors.shazamBlueBright,
                            border: Border.all(color: Colors.white, width: 2.5),
                            boxShadow: [
                              BoxShadow(
                                color: Sami3aColors.shazamBlueBright
                                    .withValues(alpha: 0.7),
                                blurRadius: 14,
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Interactive Mosque Pins plotted by relative bearing & distance
                      // Paint unselected pins first, then focused pin ON TOP so callout never collides
                      for (final i in [
                        ...List.generate(min(mosques.length, 6), (idx) => idx)
                            .where((idx) => idx != safeIdx),
                        if (safeIdx < min(mosques.length, 6)) safeIdx,
                      ])
                        Builder(
                          builder: (_) {
                            final m = mosques[i];
                            final selected = i == safeIdx;
                            final dLat = m.latitude - _ctrl.latitude;
                            final dLng = m.longitude - _ctrl.longitude;
                            final angle = atan2(dLng, dLat);
                            final dist = m.distanceKmFrom(_ctrl.latitude, _ctrl.longitude);
                            final normR = (log(dist + 1.1) / log(22.0)).clamp(0.22, 0.80);
                            final alignX = (sin(angle) * normR).clamp(-0.74, 0.74);
                            final alignY = (-cos(angle) * normR).clamp(-0.62, 0.72);

                            return Align(
                              alignment: Alignment(alignX, alignY),
                              child: GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _focusedIndex = i);
                                },
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (selected)
                                      Container(
                                        constraints: const BoxConstraints(maxWidth: 210),
                                        margin: const EdgeInsets.only(bottom: 3),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 9, vertical: 3.5),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(10),
                                          color: Colors.white,
                                          boxShadow: const [
                                            BoxShadow(
                                              color: Colors.black54,
                                              blurRadius: 10,
                                            ),
                                          ],
                                        ),
                                        child: Text(
                                          m.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Color(0xFF0A1429),
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    AnimatedContainer(
                                      duration: const Duration(milliseconds: 200),
                                      width: selected ? 36 : 28,
                                      height: selected ? 36 : 28,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: selected
                                            ? const Color(0xFF6B36F4)
                                            : Colors.white,
                                        border: Border.all(
                                          color: selected
                                              ? Colors.white
                                              : const Color(0xFF6B36F4),
                                          width: 2.2,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.45),
                                            blurRadius: 10,
                                          ),
                                        ],
                                      ),
                                      child: Icon(
                                        Icons.mosque_rounded,
                                        size: selected ? 18 : 14,
                                        color: selected
                                            ? Colors.white
                                            : const Color(0xFF5D34EC),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      // Top-left zone badge
                      Positioned(
                        left: 10,
                        top: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: Colors.black.withValues(alpha: 0.60),
                          ),
                          child: Text(
                            _ctrl.isSearchingMosques
                                ? 'Recherche mosquées…'
                                : '${_ctrl.cityLabel} · ${mosques.length} mosquées',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 10),

            // Mosque Cards List (Mawaqit bottom sheet style with 5 times + Iqama + Add button)
            Expanded(
              child: ListView.builder(
                padding: EdgeInsets.fromLTRB(
                  16,
                  0,
                  16,
                  AudioPlayerController.instance.hasTrack ? 210.0 : 116.0,
                ),
                itemCount: mosques.length,
                itemBuilder: (_, i) {
                  final m = mosques[i];
                  final dist = m.distanceKmFrom(_ctrl.latitude, _ctrl.longitude);
                  final isCurrent = _ctrl.selectedMosque?.id == m.id;
                  final isFocused = featured?.id == m.id;
                  final sched = PrayerTimesCalculator.calculate(
                    date: DateTime.now(),
                    latitude: m.latitude,
                    longitude: m.longitude,
                    method: _ctrl.method,
                    hanafiAsr: _ctrl.hanafiAsr,
                  );

                  return GlassCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    isHighlighted: isCurrent || isFocused,
                    highlightColor:
                        isCurrent ? Sami3aColors.emerald : const Color(0xFF6B36F4),
                    padding: const EdgeInsets.all(14),
                    onTap: () => setState(() => _focusedIndex = i),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF6B36F4), Sami3aColors.shazamBlue],
                                ),
                              ),
                              child: const Icon(Icons.mosque_rounded,
                                  color: Colors.white, size: 21),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    m.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  Text(
                                    '${m.city} · ${dist < 1 ? '${(dist * 1000).round()} m' : '${dist.toStringAsFixed(1)} km'} · Jumu\'a ${m.jumuaTime}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Sami3aColors.textMuted,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (m.arabicName.isNotEmpty)
                              Text(
                                m.arabicName,
                                style: const TextStyle(
                                  fontFamily: Sami3aTypography.arabicUiFontFamily,
                                  color: Sami3aColors.goldSoft,
                                  fontSize: 14,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // 5 Prayer Times + Iqama offsets row (just like Mawaqit!)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (final k in const [
                              PrayerKind.fajr,
                              PrayerKind.dhuhr,
                              PrayerKind.asr,
                              PrayerKind.maghrib,
                              PrayerKind.isha,
                            ])
                              Column(
                                children: [
                                  Text(
                                    PrayerTimesCalculator.formatHm(sched.timeFor(k)),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  Text(
                                    '+${m.iqamaOffsets[k] ?? k.defaultIqamaMinutes}',
                                    style: const TextStyle(
                                      color: Sami3aColors.shazamCyan,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isCurrent
                                ? Sami3aColors.emerald
                                : const Color(0xFF5D34EC),
                            foregroundColor:
                                isCurrent ? Colors.black : Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () async {
                            HapticFeedback.mediumImpact();
                            await _ctrl.selectMosque(m);
                            widget.onMosqueSelected();
                          },
                          icon: Icon(
                            isCurrent
                                ? Icons.check_circle_rounded
                                : Icons.add_location_alt_rounded,
                            size: 18,
                          ),
                          label: Text(
                            isCurrent
                                ? 'Mosquée active'
                                : 'Sélectionner cette mosquée',
                            style: const TextStyle(fontWeight: FontWeight.w800),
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
    );
  }
}

class _MosqueRadarMapPainter extends CustomPainter {
  final double userLat;
  final double userLng;
  const _MosqueRadarMapPainter({required this.userLat, required this.userLng});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Deep Mawaqit-style dark teal/navy map surface
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF10324A), Color(0xFF0A2034), Color(0xFF071426)],
        ).createShader(rect),
    );

    // Subtle urban street grid + winding river aesthetic
    final roadPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..strokeWidth = 1.1;
    for (double x = 22; x < size.width; x += 42) {
      canvas.drawLine(Offset(x, 0), Offset(x + 14, size.height), roadPaint);
    }
    for (double y = 24; y < size.height; y += 36) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y - 10), roadPaint);
    }

    // Concentric distance rings around user
    final center = Offset(size.width / 2, size.height / 2);
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = Sami3aColors.shazamCyan.withValues(alpha: 0.14)
      ..strokeWidth = 1.0;
    for (final r in [36.0, 74.0, 118.0]) {
      canvas.drawCircle(center, r, ringPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _MosqueRadarMapPainter old) =>
      old.userLat != userLat || old.userLng != userLng;
}
