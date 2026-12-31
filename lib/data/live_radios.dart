import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

/// 24/7 Live Quran Radio station backed by official MP3Quran / Qurango audio/mpeg streams.
class QuranRadioStation {
  final int id;
  final String name;
  final String subtitle;
  final String arabicTitle;
  final String streamUrl;
  final IconData icon;
  final List<Color> gradient;
  final int? linkedReciterId;

  const QuranRadioStation({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.arabicTitle,
    required this.streamUrl,
    this.icon = Icons.radio_rounded,
    this.gradient = const [Color(0xFF0088FF), Color(0xFF003B99)],
    this.linkedReciterId,
  });
}

/// Curated flagship 24/7 Live Quran Radios (instant offline metadata, live MP3 streams).
const List<QuranRadioStation> kFeaturedLiveRadios = [
  QuranRadioStation(
    id: 108,
    name: 'Coran Direct 24h/24',
    subtitle: 'Flux continu multi-récitateurs',
    arabicTitle: 'إذاعة القرآن الكريم',
    streamUrl: 'https://backup.qurango.net/radio/mix',
    icon: Icons.podcasts_rounded,
    gradient: [Color(0xFFE53935), Color(0xFF7A0D1C)],
  ),
  QuranRadioStation(
    id: 109,
    name: 'Récitations apaisantes',
    subtitle: 'Voix douces & recueillement',
    arabicTitle: 'تلاوات خاشعة',
    streamUrl: 'https://backup.qurango.net/radio/salma',
    icon: Icons.spa_rounded,
    gradient: [Color(0xFF00A878), Color(0xFF044D40)],
  ),
  QuranRadioStation(
    id: 10902,
    name: 'Versets de sérénité',
    subtitle: 'Sakeenah · Paix du cœur',
    arabicTitle: 'آيات السكينة',
    streamUrl: 'https://backup.qurango.net/radio/sakeenah',
    icon: Icons.nights_stay_rounded,
    gradient: [Color(0xFF4F3BE0), Color(0xFF1A1059)],
  ),
  QuranRadioStation(
    id: 115,
    name: 'Al-Baqarah en continu',
    subtitle: 'Protection du foyer 24h/24',
    arabicTitle: 'سورة البقرة',
    streamUrl: 'https://backup.qurango.net/radio/albaqarah',
    icon: Icons.shield_rounded,
    gradient: [Color(0xFFD9861C), Color(0xFF6B3507)],
  ),
  QuranRadioStation(
    id: 114,
    name: 'Rouqiya Shar\'iya',
    subtitle: 'Guérison & protection',
    arabicTitle: 'الرقية الشرعية',
    streamUrl: 'https://backup.qurango.net/radio/roqiah',
    icon: Icons.favorite_rounded,
    gradient: [Color(0xFFB52D6D), Color(0xFF4D0E33)],
  ),
  QuranRadioStation(
    id: 79,
    name: 'Mishary Al Afasi Live',
    subtitle: 'Radio 24h/24 dédiée',
    arabicTitle: 'مشاري العفاسي',
    streamUrl: 'https://backup.qurango.net/radio/mishary_alafasi',
    icon: Icons.radio_rounded,
    gradient: [Color(0xFF0088FF), Color(0xFF003B99)],
    linkedReciterId: 123,
  ),
  QuranRadioStation(
    id: 63,
    name: 'Maher Al-Muaiqly Live',
    subtitle: 'Radio 24h/24 dédiée',
    arabicTitle: 'ماهر المعيقلي',
    streamUrl: 'https://backup.qurango.net/radio/maher',
    icon: Icons.radio_rounded,
    gradient: [Color(0xFF1B8FB5), Color(0xFF09425E)],
    linkedReciterId: 102,
  ),
  QuranRadioStation(
    id: 58,
    name: 'Yasser Al-Doussari Live',
    subtitle: 'Radio 24h/24 dédiée',
    arabicTitle: 'ياسر الدوسري',
    streamUrl: 'https://backup.qurango.net/radio/yasser_aldosari',
    icon: Icons.radio_rounded,
    gradient: [Color(0xFF009688), Color(0xFF044642)],
    linkedReciterId: 92,
  ),
  QuranRadioStation(
    id: 33,
    name: 'Abderrahmane Soudais Live',
    subtitle: 'Haram de La Mecque · 24h/24',
    arabicTitle: 'عبدالرحمن السديس',
    streamUrl: 'https://backup.qurango.net/radio/abdulrahman_alsudaes',
    icon: Icons.mosque_rounded,
    gradient: [Color(0xFF7B4B94), Color(0xFF34184A)],
    linkedReciterId: 54,
  ),
  QuranRadioStation(
    id: 123,
    name: 'Courtes récitations',
    subtitle: 'Extraits choisis remarquables',
    arabicTitle: 'تلاوات قصيرة',
    streamUrl: 'https://backup.qurango.net/radio/tarateel',
    icon: Icons.auto_awesome_rounded,
    gradient: [Color(0xFF2B6CB0), Color(0xFF102A54)],
  ),
  QuranRadioStation(
    id: 10906,
    name: 'Adhkar du Matin',
    subtitle: 'Invocations matinales 24h/24',
    arabicTitle: 'أذكار الصباح',
    streamUrl: 'https://backup.qurango.net/radio/athkar_sabah',
    icon: Icons.wb_sunny_rounded,
    gradient: [Color(0xFFE08E24), Color(0xFF7D3B09)],
  ),
  QuranRadioStation(
    id: 10907,
    name: 'Adhkar du Soir',
    subtitle: 'Invocations du soir 24h/24',
    arabicTitle: 'أذكار المساء',
    streamUrl: 'https://backup.qurango.net/radio/athkar_masa',
    icon: Icons.bedtime_rounded,
    gradient: [Color(0xFF3A449C), Color(0xFF13194B)],
  ),
  QuranRadioStation(
    id: 116,
    name: 'Tafsir du Coran',
    subtitle: 'Exégèse & explications',
    arabicTitle: 'تفسير القرآن',
    streamUrl: 'https://backup.qurango.net/radio/tafseer',
    icon: Icons.menu_book_rounded,
    gradient: [Color(0xFF2F855A), Color(0xFF14422C)],
  ),
];

/// Fetches all 178 official MP3Quran live 24/7 radio channels on demand.
class LiveRadioService {
  static List<QuranRadioStation>? _allCache;

  static Future<List<QuranRadioStation>> fetchAllRadios() async {
    if (_allCache != null && _allCache!.isNotEmpty) return _allCache!;
    try {
      final resp = await http
          .get(Uri.parse('https://www.mp3quran.net/api/v3/radios?language=fr'))
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode == 200) {
        final rawList = (json.decode(resp.body)['radios'] as List<dynamic>?) ?? const [];
        final featuredById = {for (final r in kFeaturedLiveRadios) r.id: r};
        final out = <QuranRadioStation>[];
        for (final item in rawList) {
          final m = item as Map<String, dynamic>;
          final id = (m['id'] as num?)?.toInt() ?? 0;
          final url = (m['url'] as String?)?.trim() ?? '';
          if (url.isEmpty) continue;
          if (featuredById.containsKey(id)) {
            out.add(featuredById[id]!);
            continue;
          }
          final rawName = ((m['name'] as String?) ?? 'Radio Coran')
              .replaceAll(RegExp(r'^[\-\s]+|[\-\s]+$'), '');
          out.add(QuranRadioStation(
            id: id,
            name: rawName,
            subtitle: 'Flux continu 24h/24',
            arabicTitle: 'مباشر',
            streamUrl: url,
          ));
        }
        if (out.isNotEmpty) {
          _allCache = out;
          return out;
        }
      }
    } catch (_) {}
    return kFeaturedLiveRadios;
  }
}
