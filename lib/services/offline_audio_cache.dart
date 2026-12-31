import 'offline_audio_cache_mobile.dart'
    if (dart.library.js_interop) 'offline_audio_cache_web.dart' as impl;

class DownloadedSurahEntry {
  final int reciterId;
  final int moshafId;
  final int surahNumber;
  final String reciterName;
  final String surahName;
  final String url;
  final int sizeBytes;
  final int downloadedAtMs;

  const DownloadedSurahEntry({
    required this.reciterId,
    required this.moshafId,
    required this.surahNumber,
    required this.reciterName,
    required this.surahName,
    required this.url,
    required this.sizeBytes,
    required this.downloadedAtMs,
  });

  String get cacheKey => '${moshafId}_$surahNumber';
  double get sizeMb => sizeBytes / (1024 * 1024);

  Map<String, dynamic> toJson() => {
        'rid': reciterId,
        'mid': moshafId,
        'sn': surahNumber,
        'rn': reciterName,
        'snm': surahName,
        'url': url,
        'sz': sizeBytes,
        'ts': downloadedAtMs,
      };

  factory DownloadedSurahEntry.fromJson(Map<String, dynamic> j) => DownloadedSurahEntry(
        reciterId: (j['rid'] as num?)?.toInt() ?? 0,
        moshafId: (j['mid'] as num?)?.toInt() ?? 0,
        surahNumber: (j['sn'] as num?)?.toInt() ?? 1,
        reciterName: (j['rn'] as String?) ?? '',
        surahName: (j['snm'] as String?) ?? '',
        url: (j['url'] as String?) ?? '',
        sizeBytes: (j['sz'] as num?)?.toInt() ?? 0,
        downloadedAtMs: (j['ts'] as num?)?.toInt() ?? 0,
      );
}

/// Platform-abstracted offline Surah MP3 cache (Web Cache Storage API / mobile).
abstract class OfflineAudioCacheBackend {
  factory OfflineAudioCacheBackend() => impl.createOfflineAudioCacheBackend();

  Future<int> downloadAndStore(String url, {void Function(double progress)? onProgress});
  Future<String?> resolveCachedPlayableUrl(String url);
  Future<bool> hasCached(String url);
  Future<void> removeCached(String url);
  Future<void> clearAll();
}
