import 'prayer_times_calculator.dart';

/// Configuration options for generating an Apple / iOS Calendar (.ics) schedule.
class PrayerIcsExportOptions {
  final DateTime startDate;
  final int daysCount;
  final Set<PrayerKind> includedPrayers;
  final bool includeImsak;
  final int? alarmMinutesBefore; // null = no VALARM, 0 = exact time, 5/10/15 = before
  final String locationLabel;
  final String? mosqueName;
  final String? mosqueAddress;
  final Map<PrayerKind, int> iqamaOffsets;
  final PrayerCalculationMethod method;
  final bool hanafiAsr;
  final double latitude;
  final double longitude;

  const PrayerIcsExportOptions({
    required this.startDate,
    required this.daysCount,
    required this.includedPrayers,
    this.includeImsak = false,
    this.alarmMinutesBefore = 0,
    required this.locationLabel,
    this.mosqueName,
    this.mosqueAddress,
    this.iqamaOffsets = const {},
    required this.method,
    this.hanafiAsr = false,
    required this.latitude,
    required this.longitude,
  });
}

/// Pure RFC 5545 iCalendar (.ics) generator optimized for Apple Calendar (iOS & macOS).
class PrayerIcsGenerator {
  static String _fmtUtc(DateTime localDt) {
    final u = localDt.toUtc();
    String p2(int n) => n.toString().padLeft(2, '0');
    return '${u.year}${p2(u.month)}${p2(u.day)}T${p2(u.hour)}${p2(u.minute)}${p2(u.second)}Z';
  }

  static String _fmtDayId(DateTime d) {
    String p2(int n) => n.toString().padLeft(2, '0');
    return '${d.year}${p2(d.month)}${p2(d.day)}';
  }

  static String _esc(String raw) => raw
      .replaceAll('\\', '\\\\')
      .replaceAll(';', '\\;')
      .replaceAll(',', '\\,')
      .replaceAll('\r\n', '\\n')
      .replaceAll('\n', '\\n');

  static int countEvents(PrayerIcsExportOptions opts) {
    final perDay = opts.includedPrayers.length + (opts.includeImsak ? 1 : 0);
    return perDay * opts.daysCount;
  }

  /// Generates a strictly RFC 5545-compliant `.ics` string with deterministic UIDs
  /// (so re-importing updates existing iOS Calendar events cleanly without duplicates).
  static String generate(PrayerIcsExportOptions opts) {
    final buf = StringBuffer();
    const crlf = '\r\n';
    final nowStamp = _fmtUtc(DateTime.now());
    final qibla = PrayerTimesCalculator.qiblaBearingDegrees(
      opts.latitude,
      opts.longitude,
    );
    final cardinal = PrayerTimesCalculator.cardinalFr(qibla);
    final hasMosque = opts.mosqueName != null && opts.mosqueName!.isNotEmpty;
    final calName = hasMosque
        ? 'Prières Sami3a — ${opts.mosqueName}'
        : 'Prières Sami3a — ${opts.locationLabel}';
    final locString = hasMosque
        ? '${opts.mosqueName}${(opts.mosqueAddress ?? '').isNotEmpty ? ', ${opts.mosqueAddress}' : ', ${opts.locationLabel}'}'
        : opts.locationLabel;

    void line(String l) {
      buf.write(l);
      buf.write(crlf);
    }

    line('BEGIN:VCALENDAR');
    line('VERSION:2.0');
    line('PRODID:-//Sami3a//Horaires de Priere Mawaqit//FR');
    line('CALSCALE:GREGORIAN');
    line('METHOD:PUBLISH');
    line('X-WR-CALNAME:${_esc(calName)}');
    line('X-APPLE-CALENDAR-COLOR:#0088FF');

    final baseStart = DateTime(
      opts.startDate.year,
      opts.startDate.month,
      opts.startDate.day,
    );

    void writeEvent({
      required String uidKey,
      required DateTime day,
      required DateTime start,
      required int durationMinutes,
      required String summary,
      required String description,
    }) {
      final end = start.add(Duration(minutes: durationMinutes));
      line('BEGIN:VEVENT');
      line('UID:sami3a-${_fmtDayId(day)}-$uidKey@sami3a.app');
      line('DTSTAMP:$nowStamp');
      line('DTSTART:${_fmtUtc(start)}');
      line('DTEND:${_fmtUtc(end)}');
      line('SUMMARY:${_esc(summary)}');
      line('LOCATION:${_esc(locString)}');
      line('DESCRIPTION:${_esc(description)}');
      if (opts.alarmMinutesBefore != null) {
        final mins = opts.alarmMinutesBefore!.clamp(0, 60);
        line('BEGIN:VALARM');
        line('ACTION:DISPLAY');
        line('DESCRIPTION:${_esc(summary)}');
        line('TRIGGER:${mins == 0 ? 'PT0S' : '-PT${mins}M'}');
        line('END:VALARM');
      }
      line('END:VEVENT');
    }

    const orderedKinds = [
      PrayerKind.fajr,
      PrayerKind.sunrise,
      PrayerKind.dhuhr,
      PrayerKind.asr,
      PrayerKind.maghrib,
      PrayerKind.isha,
    ];

    for (int d = 0; d < opts.daysCount; d++) {
      final day = baseStart.add(Duration(days: d));
      final sched = PrayerTimesCalculator.calculate(
        date: day,
        latitude: opts.latitude,
        longitude: opts.longitude,
        method: opts.method,
        hanafiAsr: opts.hanafiAsr,
      );
      final hijri = PrayerTimesCalculator.gregorianToHijri(day);
      final isFriday = day.weekday == DateTime.friday;

      if (opts.includeImsak) {
        writeEvent(
          uidKey: 'imsak',
          day: day,
          start: sched.imsak,
          durationMinutes: 10,
          summary: '🌙 Imsak (${PrayerTimesCalculator.formatHm(sched.imsak)})',
          description:
              'Fin du Suhoor · ${hijri.formattedFr}\nMéthode : ${opts.method.labelFr}\nGénéré par Sami3a',
        );
      }

      for (final kind in orderedKinds) {
        if (!opts.includedPrayers.contains(kind)) continue;
        final dt = sched.timeFor(kind);
        final iqama = opts.iqamaOffsets[kind] ?? kind.defaultIqamaMinutes;
        final label = (isFriday && kind == PrayerKind.dhuhr)
            ? "Jumu'a (Duhr)"
            : kind.labelFr;
        final emoji = kind == PrayerKind.sunrise ? '🌅' : '🕌';
        final descLines = [
          '${kind.labelAr} · ${hijri.formattedFr}',
          if (kind.isObligatory) 'Iqama estimée : +$iqama min',
          'Qibla : ${qibla.round()}° $cardinal',
          'Convention : ${opts.method.labelFr}',
          'Généré par Sami3a',
        ];
        writeEvent(
          uidKey: kind.key,
          day: day,
          start: dt,
          durationMinutes: kind.isObligatory ? 20 : 15,
          summary: '$emoji $label · ${PrayerTimesCalculator.formatHm(dt)}',
          description: descLines.join('\n'),
        );
      }
    }

    line('END:VCALENDAR');
    return buf.toString();
  }
}
