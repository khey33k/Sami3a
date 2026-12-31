import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'location_geo.dart';
import 'prayer_times_calculator.dart';

class MosqueEntry {
  final String id;
  final String name;
  final String arabicName;
  final String city;
  final String address;
  final double latitude;
  final double longitude;
  final Map<PrayerKind, int> iqamaOffsets;
  final String jumuaTime;

  const MosqueEntry({
    required this.id,
    required this.name,
    this.arabicName = '',
    required this.city,
    this.address = '',
    required this.latitude,
    required this.longitude,
    this.iqamaOffsets = const {
      PrayerKind.fajr: 15,
      PrayerKind.dhuhr: 10,
      PrayerKind.asr: 10,
      PrayerKind.maghrib: 5,
      PrayerKind.isha: 10,
    },
    this.jumuaTime = '13:00',
  });

  double distanceKmFrom(double lat, double lng) {
    const r = 6371.0088;
    final dLat = (latitude - lat) * pi / 180.0;
    final dLng = (longitude - lng) * pi / 180.0;
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat * pi / 180.0) *
            cos(latitude * pi / 180.0) *
            sin(dLng / 2) *
            sin(dLng / 2);
    return r * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'arabicName': arabicName,
        'city': city,
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
        'jumuaTime': jumuaTime,
      };

  factory MosqueEntry.fromJson(Map<String, dynamic> m) => MosqueEntry(
        id: (m['id'] as String?) ?? 'custom',
        name: (m['name'] as String?) ?? 'Mosquée',
        arabicName: (m['arabicName'] as String?) ?? '',
        city: (m['city'] as String?) ?? '',
        address: (m['address'] as String?) ?? '',
        latitude: (m['latitude'] as num?)?.toDouble() ?? 48.8566,
        longitude: (m['longitude'] as num?)?.toDouble() ?? 2.3522,
        jumuaTime: (m['jumuaTime'] as String?) ?? '13:00',
      );
}

class CityPreset {
  final String name;
  final String country;
  final double latitude;
  final double longitude;
  final PrayerCalculationMethod suggestedMethod;

  const CityPreset({
    required this.name,
    required this.country,
    required this.latitude,
    required this.longitude,
    this.suggestedMethod = PrayerCalculationMethod.uoifFrance,
  });

  String get fullLabel => '$name, $country';
}

const List<CityPreset> kPopularCities = [
  CityPreset(name: 'Metz', country: 'France', latitude: 49.1193, longitude: 6.1757),
  CityPreset(name: 'Nancy', country: 'France', latitude: 48.6921, longitude: 6.1844),
  CityPreset(name: 'Paris', country: 'France', latitude: 48.8566, longitude: 2.3522),
  CityPreset(name: 'Lyon', country: 'France', latitude: 45.7640, longitude: 4.8357),
  CityPreset(name: 'Marseille', country: 'France', latitude: 43.2965, longitude: 5.3698),
  CityPreset(name: 'Strasbourg', country: 'France', latitude: 48.5734, longitude: 7.7521),
  CityPreset(name: 'Lille', country: 'France', latitude: 50.6292, longitude: 3.0573),
  CityPreset(name: 'Toulouse', country: 'France', latitude: 43.6047, longitude: 1.4442),
  CityPreset(name: 'Bordeaux', country: 'France', latitude: 44.8378, longitude: -0.5792),
  CityPreset(name: 'Bruxelles', country: 'Belgique', latitude: 50.8503, longitude: 4.3517),
  CityPreset(name: 'Genève', country: 'Suisse', latitude: 46.2044, longitude: 6.1432),
  CityPreset(
    name: 'Casablanca',
    country: 'Maroc',
    latitude: 33.5731,
    longitude: -7.5898,
    suggestedMethod: PrayerCalculationMethod.muslimWorldLeague,
  ),
  CityPreset(
    name: 'Alger',
    country: 'Algérie',
    latitude: 36.7538,
    longitude: 3.0588,
    suggestedMethod: PrayerCalculationMethod.muslimWorldLeague,
  ),
  CityPreset(
    name: 'Tunis',
    country: 'Tunisie',
    latitude: 36.8065,
    longitude: 10.1815,
    suggestedMethod: PrayerCalculationMethod.muslimWorldLeague,
  ),
  CityPreset(
    name: 'La Mecque',
    country: 'Arabie Saoudite',
    latitude: 21.4225,
    longitude: 39.8262,
    suggestedMethod: PrayerCalculationMethod.ummAlQura,
  ),
  CityPreset(
    name: 'Médine',
    country: 'Arabie Saoudite',
    latitude: 24.4672,
    longitude: 39.6112,
    suggestedMethod: PrayerCalculationMethod.ummAlQura,
  ),
  CityPreset(
    name: 'Montréal',
    country: 'Canada',
    latitude: 45.5017,
    longitude: -73.5673,
    suggestedMethod: PrayerCalculationMethod.isna,
  ),
];

/// Curated offline fallback mosques (including Grand Est / France / Maghreb).
const List<MosqueEntry> kCuratedMosques = [
  MosqueEntry(
    id: 'metz_essalam',
    name: 'Mosquée Essalam',
    arabicName: 'مسجد السلام',
    city: 'Metz, France',
    address: 'Metz Borny / Centre, 57070 Metz',
    latitude: 49.1154,
    longitude: 6.2089,
    jumuaTime: '12:50',
  ),
  MosqueEntry(
    id: 'metz_grande',
    name: 'Grande Mosquée de Metz',
    arabicName: 'المسجد الكبير بميتز',
    city: 'Metz, France',
    address: 'Boulevard de la Défense, 57070 Metz',
    latitude: 49.1098,
    longitude: 6.2015,
    jumuaTime: '13:00',
  ),
  MosqueEntry(
    id: 'metz_fath',
    name: 'Mosquée El Fath',
    arabicName: 'مسجد الفتح',
    city: 'Metz, France',
    address: 'Rue de la Grange aux Bois, 57070 Metz',
    latitude: 49.1021,
    longitude: 6.2248,
    jumuaTime: '13:00',
  ),
  MosqueEntry(
    id: 'woippy_clemence',
    name: 'Mosquée de la Clémence de Woippy',
    arabicName: 'مسجد الرحمة',
    city: 'Woippy, France',
    address: '57140 Woippy',
    latitude: 49.1465,
    longitude: 6.1538,
    jumuaTime: '12:55',
  ),
  MosqueEntry(
    id: 'tomblaine_assalam',
    name: 'Mosquée Assalam de Tomblaine',
    arabicName: 'مسجد السلام تومبلين',
    city: 'Tomblaine, France',
    address: '54510 Tomblaine (Nancy)',
    latitude: 48.6851,
    longitude: 6.2155,
    jumuaTime: '12:50',
  ),
  MosqueEntry(
    id: 'nancy_grande',
    name: 'Grande Mosquée de Nancy — Al Ihsane',
    arabicName: 'مسجد الإحسان',
    city: 'Nancy, France',
    address: '54000 Nancy',
    latitude: 48.6982,
    longitude: 6.1691,
    jumuaTime: '13:00',
  ),
  MosqueEntry(
    id: 'paris_gmp',
    name: 'Grande Mosquée de Paris',
    arabicName: 'مسجد باريس الكبير',
    city: 'Paris, France',
    address: '2bis Place du Puits de l\'Ermite, 75005 Paris',
    latitude: 48.8421,
    longitude: 2.3551,
    jumuaTime: '13:15',
  ),
  MosqueEntry(
    id: 'lyon_grande',
    name: 'Grande Mosquée de Lyon',
    arabicName: 'مسجد ليون الكبير',
    city: 'Lyon, France',
    address: '146 Bd Pinel, 69008 Lyon',
    latitude: 45.7368,
    longitude: 4.8886,
    jumuaTime: '13:00',
  ),
  MosqueEntry(
    id: 'strasbourg_grande',
    name: 'Grande Mosquée de Strasbourg',
    arabicName: 'مسجد ستراسبورغ الكبير',
    city: 'Strasbourg, France',
    address: '6 Rue Averroès, 67000 Strasbourg',
    latitude: 48.5736,
    longitude: 7.7575,
    jumuaTime: '13:00',
  ),
  MosqueEntry(
    id: 'marseille_sunna',
    name: 'Mosquée As-Sunna',
    arabicName: 'مسجد السنة',
    city: 'Marseille, France',
    address: '13001 Marseille',
    latitude: 43.3032,
    longitude: 5.3831,
    jumuaTime: '13:00',
  ),
  MosqueEntry(
    id: 'lille_sud',
    name: 'Mosquée Al-Imane de Lille-Sud',
    arabicName: 'مسجد الإيمان',
    city: 'Lille, France',
    address: '59000 Lille',
    latitude: 50.6134,
    longitude: 3.0472,
    jumuaTime: '13:00',
  ),
  MosqueEntry(
    id: 'bruxelles_grande',
    name: 'Grande Mosquée de Bruxelles',
    arabicName: 'المسجد الكبير ببروكسل',
    city: 'Bruxelles, Belgique',
    address: 'Parc du Cinquantenaire 14, 1000 Bruxelles',
    latitude: 50.8428,
    longitude: 4.3891,
    jumuaTime: '13:00',
  ),
];

/// Persistent state controller for Prayer Location, Selected Mosque, Alerts, Adhkar Favorites & Tasbih.
class PrayerSpaceController extends ChangeNotifier {
  static final PrayerSpaceController instance = PrayerSpaceController._();
  PrayerSpaceController._();

  static const _kCityKey = 'sami3a_prayer_city_v1';
  static const _kLatKey = 'sami3a_prayer_lat_v1';
  static const _kLngKey = 'sami3a_prayer_lng_v1';
  static const _kMethodKey = 'sami3a_prayer_method_v1';
  static const _kHanafiKey = 'sami3a_prayer_hanafi_v1';
  static const _kMosqueKey = 'sami3a_prayer_mosque_v1';
  static const _kAlertsKey = 'sami3a_prayer_alerts_v1';
  static const _kFavAdhkarKey = 'sami3a_fav_adhkar_v1';
  static const _kTasbihTotalKey = 'sami3a_tasbih_total_v1';

  bool _initialized = false;
  bool isLocating = false;
  bool isSearchingMosques = false;

  String cityLabel = 'Paris, France';
  double latitude = 48.8566;
  double longitude = 2.3522;
  PrayerCalculationMethod method = PrayerCalculationMethod.uoifFrance;
  bool hanafiAsr = false;
  MosqueEntry? selectedMosque;
  List<MosqueEntry> nearbyMosques = List<MosqueEntry>.from(kCuratedMosques);

  Map<PrayerKind, bool> prayerAlerts = {
    PrayerKind.fajr: true,
    PrayerKind.sunrise: false,
    PrayerKind.dhuhr: true,
    PrayerKind.asr: true,
    PrayerKind.maghrib: true,
    PrayerKind.isha: true,
  };

  Set<String> favoriteAdhkarIds = {
    'wake_up',
    'morning',
    'evening',
    'sleep',
    'after_prayer',
    'leave_home',
  };

  int freeTasbihCount = 0;

  bool get isReady => _initialized;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      cityLabel = prefs.getString(_kCityKey) ?? cityLabel;
      latitude = prefs.getDouble(_kLatKey) ?? latitude;
      longitude = prefs.getDouble(_kLngKey) ?? longitude;
      method = PrayerCalculationMethodMeta.fromId(prefs.getString(_kMethodKey));
      hanafiAsr = prefs.getBool(_kHanafiKey) ?? false;
      freeTasbihCount = prefs.getInt(_kTasbihTotalKey) ?? 0;

      final mosqueRaw = prefs.getString(_kMosqueKey);
      if (mosqueRaw != null && mosqueRaw.isNotEmpty) {
        selectedMosque = MosqueEntry.fromJson(
          json.decode(mosqueRaw) as Map<String, dynamic>,
        );
      }

      final alertsRaw = prefs.getString(_kAlertsKey);
      if (alertsRaw != null && alertsRaw.isNotEmpty) {
        final decoded = json.decode(alertsRaw) as Map<String, dynamic>;
        for (final k in PrayerKind.values) {
          if (decoded.containsKey(k.key)) {
            prayerAlerts[k] = decoded[k.key] == true;
          }
        }
      }

      final favs = prefs.getStringList(_kFavAdhkarKey);
      if (favs != null) {
        favoriteAdhkarIds = favs.toSet();
      }
    } catch (_) {}

    _sortNearbyMosques();
    notifyListeners();
  }

  DailyPrayerSchedule scheduleFor(DateTime date) {
    final lat = selectedMosque?.latitude ?? latitude;
    final lng = selectedMosque?.longitude ?? longitude;
    return PrayerTimesCalculator.calculate(
      date: date,
      latitude: lat,
      longitude: lng,
      method: method,
      hanafiAsr: hanafiAsr,
    );
  }

  double get qiblaBearing =>
      PrayerTimesCalculator.qiblaBearingDegrees(latitude, longitude);

  double get distanceToKaabaKm =>
      PrayerTimesCalculator.distanceToKaabaKm(latitude, longitude);

  Future<bool> locateViaGps() async {
    isLocating = true;
    notifyListeners();
    try {
      final pos = await getCurrentBrowserPosition();
      if (pos == null) return false;
      latitude = pos.latitude;
      longitude = pos.longitude;
      selectedMosque = null;

      // Reverse geocode via free CORS BigDataCloud API
      try {
        final url = Uri.parse(
          'https://api.bigdatacloud.net/data/reverse-geocode-client'
          '?latitude=$latitude&longitude=$longitude&localityLanguage=fr',
        );
        final resp = await http.get(url).timeout(const Duration(seconds: 6));
        if (resp.statusCode == 200) {
          final data = json.decode(resp.body) as Map<String, dynamic>;
          final city = (data['city'] as String?)?.trim().isNotEmpty == true
              ? data['city'] as String
              : (data['locality'] as String?) ?? '';
          final country = (data['countryName'] as String?) ?? '';
          if (city.isNotEmpty) {
            cityLabel = country.isNotEmpty ? '$city, $country' : city;
          }
        }
      } catch (_) {}

      await _persistLocation();
      await fetchNearbyMosques();
      return true;
    } finally {
      isLocating = false;
      notifyListeners();
    }
  }

  Future<void> setCity({
    required String label,
    required double lat,
    required double lng,
    PrayerCalculationMethod? newMethod,
  }) async {
    cityLabel = label;
    latitude = lat;
    longitude = lng;
    selectedMosque = null;
    if (newMethod != null) method = newMethod;
    _sortNearbyMosques();
    notifyListeners();
    await _persistLocation();
    fetchNearbyMosques();
  }

  Future<void> selectMosque(MosqueEntry mosque) async {
    selectedMosque = mosque;
    latitude = mosque.latitude;
    longitude = mosque.longitude;
    if (mosque.city.isNotEmpty) cityLabel = mosque.city;
    notifyListeners();
    await _persistLocation();
  }

  Future<void> clearSelectedMosque() async {
    selectedMosque = null;
    notifyListeners();
    await _persistLocation();
  }

  Future<void> setCalculationMethod(PrayerCalculationMethod m) async {
    method = m;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kMethodKey, m.id);
  }

  Future<void> setHanafiAsr(bool v) async {
    hanafiAsr = v;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kHanafiKey, v);
  }

  Future<void> togglePrayerAlert(PrayerKind kind) async {
    prayerAlerts[kind] = !(prayerAlerts[kind] ?? true);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kAlertsKey,
      json.encode({for (final e in prayerAlerts.entries) e.key.key: e.value}),
    );
  }

  Future<void> toggleFavoriteAdhkar(String id) async {
    if (favoriteAdhkarIds.contains(id)) {
      favoriteAdhkarIds.remove(id);
    } else {
      favoriteAdhkarIds.add(id);
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kFavAdhkarKey, favoriteAdhkarIds.toList());
  }

  Future<void> incrementFreeTasbih({bool reset = false}) async {
    freeTasbihCount = reset ? 0 : freeTasbihCount + 1;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kTasbihTotalKey, freeTasbihCount);
  }

  /// Queries OpenStreetMap Overpass API for real mosques within 15 km around current coordinates.
  Future<void> fetchNearbyMosques() async {
    isSearchingMosques = true;
    notifyListeners();
    try {
      final query = '''
[out:json][timeout:8];
(
  node["amenity"="place_of_worship"]["religion"="muslim"](around:15000,$latitude,$longitude);
  way["amenity"="place_of_worship"]["religion"="muslim"](around:15000,$latitude,$longitude);
);
out center 25;
''';
      final resp = await http
          .post(
            Uri.parse('https://overpass-api.de/api/interpreter'),
            body: {'data': query},
          )
          .timeout(const Duration(seconds: 9));

      if (resp.statusCode == 200) {
        final decoded = json.decode(resp.body) as Map<String, dynamic>;
        final elements = (decoded['elements'] as List<dynamic>?) ?? const [];
        final fetched = <MosqueEntry>[];
        final seenNames = <String>{};

        for (final el in elements) {
          final m = el as Map<String, dynamic>;
          final tags = (m['tags'] as Map<String, dynamic>?) ?? const {};
          final rawName =
              (tags['name:fr'] as String?) ?? (tags['name'] as String?) ?? '';
          if (rawName.trim().isEmpty) continue;
          final key = rawName.trim().toLowerCase();
          if (seenNames.contains(key)) continue;
          seenNames.add(key);

          final lat = (m['lat'] as num?)?.toDouble() ??
              ((m['center'] as Map<String, dynamic>?)?['lat'] as num?)
                  ?.toDouble();
          final lng = (m['lon'] as num?)?.toDouble() ??
              ((m['center'] as Map<String, dynamic>?)?['lon'] as num?)
                  ?.toDouble();
          if (lat == null || lng == null) continue;

          final street = (tags['addr:street'] as String?) ?? '';
          final city = (tags['addr:city'] as String?) ?? cityLabel;
          fetched.add(MosqueEntry(
            id: 'osm_${m['id']}',
            name: rawName.trim(),
            arabicName: (tags['name:ar'] as String?) ?? '',
            city: city,
            address: street.isNotEmpty ? '$street, $city' : city,
            latitude: lat,
            longitude: lng,
          ));
        }

        if (fetched.isNotEmpty) {
          // Merge with curated nearby entries if within 25km
          for (final c in kCuratedMosques) {
            if (c.distanceKmFrom(latitude, longitude) < 25 &&
                !seenNames.contains(c.name.toLowerCase())) {
              fetched.add(c);
            }
          }
          nearbyMosques = fetched;
          _sortNearbyMosques();
          return;
        }
      }
    } catch (_) {}

    // Fallback to curated list sorted by proximity
    nearbyMosques = List<MosqueEntry>.from(kCuratedMosques);
    _sortNearbyMosques();
    isSearchingMosques = false;
    notifyListeners();
  }

  /// Searches worldwide cities via OpenStreetMap Nominatim (falls back to popular cities offline).
  Future<List<CityPreset>> searchCities(String query) async {
    final q = query.trim();
    final localMatches = kPopularCities
        .where((c) =>
            c.name.toLowerCase().contains(q.toLowerCase()) ||
            c.country.toLowerCase().contains(q.toLowerCase()))
        .toList();
    if (q.length < 2) return localMatches;

    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/search'
        '?format=json&limit=8&accept-language=fr&q=${Uri.encodeQueryComponent(q)}',
      );
      final resp = await http.get(uri).timeout(const Duration(seconds: 6));
      if (resp.statusCode == 200) {
        final arr = json.decode(resp.body) as List<dynamic>;
        final remote = <CityPreset>[];
        for (final item in arr) {
          final m = item as Map<String, dynamic>;
          final display = (m['display_name'] as String?) ?? '';
          final parts = display.split(',').map((s) => s.trim()).toList();
          final lat = double.tryParse('${m['lat']}');
          final lng = double.tryParse('${m['lon']}');
          if (lat == null || lng == null || parts.isEmpty) continue;
          remote.add(CityPreset(
            name: parts.first,
            country: parts.length > 1 ? parts.last : '',
            latitude: lat,
            longitude: lng,
          ));
        }
        if (remote.isNotEmpty) return remote;
      }
    } catch (_) {}

    return localMatches;
  }

  void _sortNearbyMosques() {
    nearbyMosques.sort((a, b) => a
        .distanceKmFrom(latitude, longitude)
        .compareTo(b.distanceKmFrom(latitude, longitude)));
    isSearchingMosques = false;
  }

  Future<void> _persistLocation() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kCityKey, cityLabel);
      await prefs.setDouble(_kLatKey, latitude);
      await prefs.setDouble(_kLngKey, longitude);
      await prefs.setString(_kMethodKey, method.id);
      if (selectedMosque != null) {
        await prefs.setString(_kMosqueKey, json.encode(selectedMosque!.toJson()));
      } else {
        await prefs.remove(_kMosqueKey);
      }
    } catch (_) {}
  }
}
