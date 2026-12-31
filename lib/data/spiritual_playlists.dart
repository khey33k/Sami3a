import 'package:flutter/material.dart';

/// Curated Apple-Music-style editorial spiritual playlists & user-created playlists.
class SpiritualPlaylist {
  final String id;
  final String title;
  final String subtitle;
  final String arabicTitle;
  final IconData icon;
  final List<Color> gradient;
  final int reciterId;
  final List<int> surahNumbers;
  final bool isUserCreated;

  const SpiritualPlaylist({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.arabicTitle,
    required this.icon,
    required this.gradient,
    required this.reciterId,
    required this.surahNumbers,
    this.isUserCreated = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'ar': arabicTitle,
        'rid': reciterId,
        's': surahNumbers,
      };

  factory SpiritualPlaylist.fromUserJson(Map<String, dynamic> j) => SpiritualPlaylist(
        id: (j['id'] as String?) ?? 'pl_${DateTime.now().millisecondsSinceEpoch}',
        title: (j['title'] as String?) ?? 'Ma playlist',
        subtitle: (j['subtitle'] as String?) ?? 'Playlist personnelle',
        arabicTitle: (j['ar'] as String?) ?? 'قائمتي',
        icon: Icons.queue_music_rounded,
        gradient: const [Color(0xFF0088FF), Color(0xFF003B99)],
        reciterId: (j['rid'] as num?)?.toInt() ?? 123,
        surahNumbers: ((j['s'] as List<dynamic>?) ?? const [1])
            .map((e) => (e as num).toInt())
            .toList(),
        isUserCreated: true,
      );
}

const List<SpiritualPlaylist> kEditorialPlaylists = [
  SpiritualPlaylist(
    id: 'friday_kahf',
    title: 'Vendredi · Al-Kahf',
    subtitle: 'Lumière du Jumu\'ah',
    arabicTitle: 'سورة الكهف',
    icon: Icons.wb_sunny_rounded,
    gradient: [Color(0xFFD9861C), Color(0xFF6B3507)],
    reciterId: 123, // Mishary Al Afasi
    surahNumbers: [18, 1, 112, 113, 114],
  ),
  SpiritualPlaylist(
    id: 'before_sleep',
    title: 'Avant de dormir',
    subtitle: 'Al-Mulk · As-Sajda · Paix',
    arabicTitle: 'أذكار النوم',
    icon: Icons.nightlight_round,
    gradient: [Color(0xFF4C3AE3), Color(0xFF1A1059)],
    reciterId: 102, // Maher Al Meaqli
    surahNumbers: [67, 32, 112, 113, 114],
  ),
  SpiritualPlaylist(
    id: 'protection_ruqyah',
    title: 'Protection & Ruqyah',
    subtitle: 'Al-Fatiha · Al-Baqara · Mu\'awwidhat',
    arabicTitle: 'الرقية والتحصين',
    icon: Icons.shield_rounded,
    gradient: [Color(0xFF00A878), Color(0xFF034B3D)],
    reciterId: 92, // Yasser Al Doussari
    surahNumbers: [1, 2, 112, 113, 114],
  ),
  SpiritualPlaylist(
    id: 'juz_amma_meditation',
    title: 'Sérénité · Juz Amma',
    subtitle: 'Sourates courtes apaisantes',
    arabicTitle: 'جزء عمّ',
    icon: Icons.spa_rounded,
    gradient: [Color(0xFF0E87B8), Color(0xFF063854)],
    reciterId: 253, // Islâm Subhî
    surahNumbers: [78, 87, 93, 94, 97, 103, 108, 112, 113, 114],
  ),
  SpiritualPlaylist(
    id: 'heart_of_quran',
    title: 'Cœur du Coran',
    subtitle: 'Ya-Sin · Ar-Rahman · Al-Waqia',
    arabicTitle: 'قلب القرآن',
    icon: Icons.favorite_rounded,
    gradient: [Color(0xFFB52D6D), Color(0xFF4A0D32)],
    reciterId: 54, // Abderrahmane Soudais
    surahNumbers: [36, 55, 56],
  ),
  SpiritualPlaylist(
    id: 'golden_egypt',
    title: 'Tajwid d\'Or · Égypte',
    subtitle: 'Voix légendaires du Caire',
    arabicTitle: 'المدرسة المصرية',
    icon: Icons.auto_awesome_rounded,
    gradient: [Color(0xFF0077E6), Color(0xFF052461)],
    reciterId: 112, // Mohamed Seddik El Manchaoui
    surahNumbers: [1, 19, 36, 55, 67],
  ),
];
