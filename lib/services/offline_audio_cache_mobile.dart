import 'dart:io';
import 'package:http/http.dart' as http;
import 'offline_audio_cache.dart';

OfflineAudioCacheBackend createOfflineAudioCacheBackend() => _MobileOfflineAudioCache();

class _MobileOfflineAudioCache implements OfflineAudioCacheBackend {
  String _pathFor(String url) {
    final safe = url.hashCode.abs().toString();
    return '${Directory.systemTemp.path}/sami3a_audio_$safe.mp3';
  }

  @override
  Future<int> downloadAndStore(
    String url, {
    void Function(double progress)? onProgress,
  }) async {
    onProgress?.call(0.1);
    final resp = await http.get(Uri.parse(url)).timeout(const Duration(minutes: 4));
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('Téléchargement impossible (HTTP ${resp.statusCode})');
    }
    final file = File(_pathFor(url));
    await file.writeAsBytes(resp.bodyBytes);
    onProgress?.call(1.0);
    return resp.bodyBytes.length;
  }

  @override
  Future<String?> resolveCachedPlayableUrl(String url) async {
    final file = File(_pathFor(url));
    return await file.exists() ? file.path : null;
  }

  @override
  Future<bool> hasCached(String url) => File(_pathFor(url)).exists();

  @override
  Future<void> removeCached(String url) async {
    final file = File(_pathFor(url));
    if (await file.exists()) await file.delete();
  }

  @override
  Future<void> clearAll() async {
    final dir = Directory.systemTemp;
    await for (final entity in dir.list()) {
      if (entity is File && entity.path.contains('sami3a_audio_')) {
        await entity.delete();
      }
    }
  }
}
