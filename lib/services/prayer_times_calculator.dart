import 'dart:math';

/// Calculation conventions for Islamic prayer times (matching Mawaqit / UOIF / MWL / etc.).
enum PrayerCalculationMethod {
  uoifFrance,
  muslimWorldLeague,
  grandeMosqueeParis,
  ummAlQura,
  egyptian,
  isna,
  diyanetTurkey,
}

extension PrayerCalculationMethodMeta on PrayerCalculationMethod {
  String get id => name;

  String get labelFr {
    switch (this) {
      case PrayerCalculationMethod.uoifFrance:
        return 'UOIF — France (12° / 12°)';
      case PrayerCalculationMethod.muslimWorldLeague:
        return 'Ligue Islamique Mondiale (18° / 17°)';
      case PrayerCalculationMethod.grandeMosqueeParis:
        return 'Grande Mosquée de Paris (18° / 18°)';
      case PrayerCalculationMethod.ummAlQura:
        return 'Umm al-Qura — La Mecque (18.5° / 90m)';
      case PrayerCalculationMethod.egyptian:
        return 'Autorité Égyptienne (19.5° / 17.5°)';
      case PrayerCalculationMethod.isna:
        return 'ISNA — Amérique du Nord (15° / 15°)';
      case PrayerCalculationMethod.diyanetTurkey:
        return 'Diyanet — Turquie (18° / 17°)';
    }
  }

  String get shortLabel {
    switch (this) {
      case PrayerCalculationMethod.uoifFrance:
        return 'UOIF 12°';
      case PrayerCalculationMethod.muslimWorldLeague:
        return 'MWL 18°';
      case PrayerCalculationMethod.grandeMosqueeParis:
        return 'GMP 18°';
      case PrayerCalculationMethod.ummAlQura:
        return 'Umm al-Qura';
      case PrayerCalculationMethod.egyptian:
        return 'Égypte';
      case PrayerCalculationMethod.isna:
        return 'ISNA 15°';
      case PrayerCalculationMethod.diyanetTurkey:
        return 'Diyanet';
    }
  }

  double get fajrAngle {
    switch (this) {
      case PrayerCalculationMethod.uoifFrance:
        return 12.0;
      case PrayerCalculationMethod.muslimWorldLeague:
      case PrayerCalculationMethod.grandeMosqueeParis:
      case PrayerCalculationMethod.diyanetTurkey:
        return 18.0;
      case PrayerCalculationMethod.ummAlQura:
        return 18.5;
      case PrayerCalculationMethod.egyptian:
        return 19.5;
      case PrayerCalculationMethod.isna:
        return 15.0;
    }
  }

  /// Null means fixed minutes after Maghrib (e.g. Umm al-Qura = 90 min).
  double? get ishaAngle {
    switch (this) {
      case PrayerCalculationMethod.uoifFrance:
        return 12.0;
      case PrayerCalculationMethod.muslimWorldLeague:
      case PrayerCalculationMethod.diyanetTurkey:
        return 17.0;
      case PrayerCalculationMethod.grandeMosqueeParis:
        return 18.0;
      case PrayerCalculationMethod.ummAlQura:
        return null;
      case PrayerCalculationMethod.egyptian:
        return 17.5;
      case PrayerCalculationMethod.isna:
        return 15.0;
    }
  }

  int get ishaFixedMinutesAfterMaghrib =>
      this == PrayerCalculationMethod.ummAlQura ? 90 : 0;

  static PrayerCalculationMethod fromId(String? id) {
    return PrayerCalculationMethod.values
            .where((m) => m.name == id)
            .firstOrNull ??
        PrayerCalculationMethod.uoifFrance;
  }
}

enum PrayerKind { fajr, sunrise, dhuhr, asr, maghrib, isha }

extension PrayerKindMeta on PrayerKind {
  String get key => name;

  String get labelFr {
    switch (this) {
      case PrayerKind.fajr:
        return 'Fajr';
      case PrayerKind.sunrise:
        return 'Chourouk';
      case PrayerKind.dhuhr:
        return 'Duhr';
      case PrayerKind.asr:
        return 'Asr';
      case PrayerKind.maghrib:
        return 'Maghrib';
      case PrayerKind.isha:
        return 'Isha';
    }
  }

  String get labelAr {
    switch (this) {
      case PrayerKind.fajr:
        return 'الفجر';
      case PrayerKind.sunrise:
        return 'الشروق';
      case PrayerKind.dhuhr:
        return 'الظهر';
      case PrayerKind.asr:
        return 'العصر';
      case PrayerKind.maghrib:
        return 'المغرب';
      case PrayerKind.isha:
        return 'العشاء';
    }
  }

  int get defaultIqamaMinutes {
    switch (this) {
      case PrayerKind.fajr:
        return 15;
      case PrayerKind.sunrise:
        return 0;
      case PrayerKind.dhuhr:
        return 10;
      case PrayerKind.asr:
        return 10;
      case PrayerKind.maghrib:
        return 5;
      case PrayerKind.isha:
        return 10;
    }
  }

  bool get isObligatory => this != PrayerKind.sunrise;
}

class DailyPrayerSchedule {
  final DateTime date;
  final DateTime imsak;
  final DateTime fajr;
  final DateTime sunrise;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;
  final DateTime jumua;

  const DailyPrayerSchedule({
    required this.date,
    required this.imsak,
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    required this.jumua,
  });

  DateTime timeFor(PrayerKind kind) {
    switch (kind) {
      case PrayerKind.fajr:
        return fajr;
      case PrayerKind.sunrise:
        return sunrise;
      case PrayerKind.dhuhr:
        return dhuhr;
      case PrayerKind.asr:
        return asr;
      case PrayerKind.maghrib:
        return maghrib;
      case PrayerKind.isha:
        return isha;
    }
  }

  /// Returns the next upcoming obligatory prayer (or Sunrise) relative to [now].
  /// If all today's prayers passed, returns tomorrow's Fajr using [tomorrowSchedule].
  ({PrayerKind kind, DateTime time, bool isTomorrow}) nextPrayer(
    DateTime now,
    DailyPrayerSchedule tomorrowSchedule, {
    bool includeSunrise = false,
  }) {
    final ordered = [
      PrayerKind.fajr,
      if (includeSunrise) PrayerKind.sunrise,
      PrayerKind.dhuhr,
      PrayerKind.asr,
      PrayerKind.maghrib,
      PrayerKind.isha,
    ];
    for (final k in ordered) {
      final t = timeFor(k);
      if (t.isAfter(now)) {
        return (kind: k, time: t, isTomorrow: false);
      }
    }
    return (kind: PrayerKind.fajr, time: tomorrowSchedule.fajr, isTomorrow: true);
  }
}

class HijriDateInfo {
  final int day;
  final int month;
  final int year;

  const HijriDateInfo({
    required this.day,
    required this.month,
    required this.year,
  });

  static const List<String> _monthsFr = [
    'Mouharram',
    'Safar',
    "Rabi' al-Awwal",
    "Rabi' ath-Thani",
    'Joumada al-Oula',
    'Joumada ath-Thania',
    'Rajab',
    "Cha'ban",
    'Ramadan',
    'Chawwal',
    "Dhou al-Qi'da",
    'Dhou al-Hijja',
  ];

  String get monthNameFr => _monthsFr[(month - 1).clamp(0, 11)];
  String get formattedFr => '$day $monthNameFr $year';
}

/// High-precision 100% offline Astronomical Prayer Times, Hijri Date & Qibla Calculator
/// based on Jean Meeus solar ephemeris equations + PrayTimes high-latitude adjustments.
class PrayerTimesCalculator {
  static const double kaabaLat = 21.422487;
  static const double kaabaLng = 39.826206;

  static double _dtr(double d) => d * pi / 180.0;
  static double _rtd(double r) => r * 180.0 / pi;

  static double _fixAngle(double a) {
    var v = a - 360.0 * (a / 360.0).floor();
    if (v < 0) v += 360.0;
    return v;
  }

  static double _fixHour(double a) {
    var v = a - 24.0 * (a / 24.0).floor();
    if (v < 0) v += 24.0;
    return v;
  }

  static double _julianDate(int year, int month, int day) {
    var y = year;
    var m = month;
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = (y / 100.0).floor();
    final b = 2 - a + (a / 4.0).floor();
    return (365.25 * (y + 4716)).floor() +
        (30.6001 * (m + 1)).floor() +
        day +
        b -
        1524.5;
  }

  static ({double decl, double eqt}) _sunPosition(double jd) {
    final d = jd - 2451545.0;
    final g = _fixAngle(357.529 + 0.98560028 * d);
    final q = _fixAngle(280.459 + 0.98564736 * d);
    final l = _fixAngle(q + 1.915 * sin(_dtr(g)) + 0.020 * sin(_dtr(2 * g)));
    final e = 23.439 - 0.00000036 * d;
    final ra = _rtd(atan2(cos(_dtr(e)) * sin(_dtr(l)), cos(_dtr(l)))) / 15.0;
    final eqt = q / 15.0 - _fixHour(ra);
    final decl = _rtd(asin(sin(_dtr(e)) * sin(_dtr(l))));
    return (decl: decl, eqt: eqt);
  }

  static double _midDay(double jd, double dayFrac) {
    final eqt = _sunPosition(jd + dayFrac).eqt;
    return _fixHour(12.0 - eqt);
  }

  static double? _sunAngleTime(
    double jd,
    double lat,
    double angleDeg,
    double dayFrac, {
    required bool ccw,
  }) {
    final decl = _sunPosition(jd + dayFrac).decl;
    final noon = _midDay(jd, dayFrac);
    final numVal = -sin(_dtr(angleDeg)) - sin(_dtr(decl)) * sin(_dtr(lat));
    final denVal = cos(_dtr(decl)) * cos(_dtr(lat));
    if (denVal.abs() < 1e-9) return null;
    final cosH = numVal / denVal;
    if (cosH < -1.0 || cosH > 1.0) return null;
    final t = _rtd(acos(cosH)) / 15.0;
    return noon + (ccw ? -t : t);
  }

  static double _asrTime(double jd, double lat, double factor, double dayFrac) {
    final decl = _sunPosition(jd + dayFrac).decl;
    final angle = -_rtd(atan(1.0 / (factor + tan(_dtr((lat - decl).abs())))));
    return _sunAngleTime(jd, lat, angle, dayFrac, ccw: false) ??
        (_midDay(jd, dayFrac) + 3.0);
  }

  static DateTime _hoursToDateTime(DateTime day, double hours) {
    final totalSeconds = (hours * 3600.0).round();
    final base = DateTime(day.year, day.month, day.day);
    return base.add(Duration(seconds: totalSeconds));
  }

  /// Calculates accurate local prayer times for [date] at ([latitude], [longitude]).
  static DailyPrayerSchedule calculate({
    required DateTime date,
    required double latitude,
    required double longitude,
    PrayerCalculationMethod method = PrayerCalculationMethod.uoifFrance,
    bool hanafiAsr = false,
    double? timezoneHoursOffset,
  }) {
    final localDay = DateTime(date.year, date.month, date.day);
    final tz = timezoneHoursOffset ??
        (DateTime(date.year, date.month, date.day, 12).timeZoneOffset.inMinutes /
            60.0);
    final jd = _julianDate(localDay.year, localDay.month, localDay.day) -
        longitude / (15.0 * 24.0);

    // 2 refinement passes for sub-minute accuracy
    var fajrH = 5.0 / 24.0;
    var sunriseH = 6.0 / 24.0;
    var dhuhrH = 12.0 / 24.0;
    var asrH = 13.0 / 24.0;
    var sunsetH = 18.0 / 24.0;
    var ishaH = 18.0 / 24.0;

    double sunriseVal = 6.0;
    double sunsetVal = 18.0;
    double dhuhrVal = 12.0;
    double asrVal = 15.0;
    double? fajrVal;
    double? ishaVal;

    for (int pass = 0; pass < 2; pass++) {
      sunriseVal =
          _sunAngleTime(jd, latitude, 0.833, sunriseH, ccw: true) ?? 6.0;
      sunsetVal =
          _sunAngleTime(jd, latitude, 0.833, sunsetH, ccw: false) ?? 18.0;
      dhuhrVal = _midDay(jd, dhuhrH);
      asrVal = _asrTime(jd, latitude, hanafiAsr ? 2.0 : 1.0, asrH);
      fajrVal = _sunAngleTime(jd, latitude, method.fajrAngle, fajrH, ccw: true);
      if (method.ishaAngle != null) {
        ishaVal =
            _sunAngleTime(jd, latitude, method.ishaAngle!, ishaH, ccw: false);
      } else {
        ishaVal = sunsetVal + (method.ishaFixedMinutesAfterMaghrib / 60.0);
      }

      // High-latitude angle-based fallback (e.g. Northern France / Europe in summer)
      final nightDuration = _fixHour(sunriseVal - sunsetVal);
      final fajrPortion = (method.fajrAngle / 60.0) * nightDuration;
      if (fajrVal == null || _fixHour(sunriseVal - fajrVal) > fajrPortion) {
        fajrVal = sunriseVal - fajrPortion;
      }
      if (method.ishaAngle != null) {
        final ishaPortion = (method.ishaAngle! / 60.0) * nightDuration;
        if (ishaVal == null || _fixHour(ishaVal - sunsetVal) > ishaPortion) {
          ishaVal = sunsetVal + ishaPortion;
        }
      }

      fajrH = fajrVal / 24.0;
      sunriseH = sunriseVal / 24.0;
      dhuhrH = dhuhrVal / 24.0;
      asrH = asrVal / 24.0;
      sunsetH = sunsetVal / 24.0;
      ishaH = (ishaVal ?? (sunsetVal + 1.5)) / 24.0;
    }

    final shift = tz - longitude / 15.0;
    final fajrFinal = fajrVal! + shift;
    final sunriseFinal = sunriseVal + shift;
    final dhuhrFinal = dhuhrVal + shift + (2.0 / 60.0); // +2 min safety after zenith
    final asrFinal = asrVal + shift;
    final maghribFinal = sunsetVal + shift + (2.0 / 60.0); // +2 min sunset ihtiyat
    final ishaFinal = (ishaVal ?? (sunsetVal + 1.5)) + shift;

    final fajrDt = _hoursToDateTime(localDay, fajrFinal);
    final dhuhrDt = _hoursToDateTime(localDay, dhuhrFinal);
    final imsakDt = fajrDt.subtract(const Duration(minutes: 10));

    return DailyPrayerSchedule(
      date: localDay,
      imsak: imsakDt,
      fajr: fajrDt,
      sunrise: _hoursToDateTime(localDay, sunriseFinal),
      dhuhr: dhuhrDt,
      asr: _hoursToDateTime(localDay, asrFinal),
      maghrib: _hoursToDateTime(localDay, maghribFinal),
      isha: _hoursToDateTime(localDay, ishaFinal),
      jumua: dhuhrDt,
    );
  }

  /// Great-circle Qibla bearing in degrees clockwise from true North (0°..360°).
  static double qiblaBearingDegrees(double latitude, double longitude) {
    final phi1 = _dtr(latitude);
    final phi2 = _dtr(kaabaLat);
    final dLambda = _dtr(kaabaLng - longitude);
    final y = sin(dLambda) * cos(phi2);
    final x = cos(phi1) * sin(phi2) - sin(phi1) * cos(phi2) * cos(dLambda);
    return (_rtd(atan2(y, x)) + 360.0) % 360.0;
  }

  /// Exact Haversine surface distance in km from ([latitude], [longitude]) to the Kaaba.
  static double distanceToKaabaKm(double latitude, double longitude) {
    const earthRadiusKm = 6371.0088;
    final dLat = _dtr(kaabaLat - latitude);
    final dLng = _dtr(kaabaLng - longitude);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_dtr(latitude)) *
            cos(_dtr(kaabaLat)) *
            sin(dLng / 2) *
            sin(dLng / 2);
    return earthRadiusKm * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  /// Cardinal French compass abbreviation for a bearing (N, NE, E, SE, S, SO, O, NO).
  static String cardinalFr(double bearingDeg) {
    const dirs = ['N', 'NE', 'E', 'SE', 'S', 'SO', 'O', 'NO'];
    final idx = ((bearingDeg % 360) / 45.0).round() % 8;
    return dirs[idx];
  }

  /// Accurate Tabular/Kuwaiti Islamic Hijri date conversion (matches standard French calendars).
  static HijriDateInfo gregorianToHijri(DateTime date, {int dayOffset = 0}) {
    final d = DateTime(date.year, date.month, date.day)
        .add(Duration(days: dayOffset));
    final jd = (_julianDate(d.year, d.month, d.day) + 0.5).floor();
    var l = jd - 1948440 + 10632;
    final n = ((l - 1) / 10631).floor();
    l = l - 10631 * n + 354;
    final j = ((10985 - l) / 5316).floor() * ((50 * l) / 17719).floor() +
        (l / 5670).floor() * ((43 * l) / 15238).floor();
    l = l -
        ((30 - j) / 15).floor() * ((17719 * j) / 50).floor() -
        (j / 16).floor() * ((15238 * j) / 43).floor() +
        29;
    final month = ((24 * l) / 709).floor();
    final day = l - ((709 * month) / 24).floor();
    final year = 30 * n + j - 30;
    return HijriDateInfo(day: day, month: month, year: year);
  }

  /// French formatted Gregorian date matching Mawaqit (`jeu. 31 déc.`).
  static String formatGregorianFr(DateTime date) {
    const weekdays = ['lun.', 'mar.', 'mer.', 'jeu.', 'ven.', 'sam.', 'dim.'];
    const months = [
      'janv.',
      'févr.',
      'mars',
      'avr.',
      'mai',
      'juin',
      'juil.',
      'août',
      'sept.',
      'oct.',
      'nov.',
      'déc.',
    ];
    return '${weekdays[date.weekday - 1]} ${date.day} ${months[date.month - 1]}';
  }

  static String formatHm(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  static String formatCountdown(Duration d) {
    if (d.isNegative) return '00:00';
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (h > 0) return '${h.toString().padLeft(2, '0')}:$m:$s';
    return '$m:$s';
  }
}
