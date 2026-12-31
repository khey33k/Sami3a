import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:web/web.dart' as web;
import 'offline_audio_cache.dart';

OfflineAudioCacheBackend createOfflineAudioCacheBackend() => _WebOfflineAudioCache();

/// Browser Cache Storage API backend (`sami3a-offline-audio-v1`) enabling true
/// airplane-mode offline Surah playback on iOS Safari PWA, Android Chrome, and Desktop.
class _WebOfflineAudioCache implements OfflineAudioCacheBackend {
  static const String _cacheName = 'sami3a-offline-audio-v1';
  final Map<String, String> _activeBlobUrls = {};

  Future<JSObject?> _openCache() async {
    try {
      final caches = (web.window as JSObject).getProperty('caches'.toJS);
      if (caches == null || caches.isUndefinedOrNull) return null;
      final promise = (caches as JSObject).callMethod<JSPromise>('open'.toJS, _cacheName.toJS);
      return await promise.toDart as JSObject?;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<int> downloadAndStore(
    String url, {
    void Function(double progress)? onProgress,
  }) async {
    onProgress?.call(0.05);
    final client = http.Client();
    try {
      final req = http.Request('GET', Uri.parse(url));
      final streamed = await client.send(req).timeout(const Duration(minutes: 4));
      if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
        throw Exception('Téléchargement refusé (HTTP ${streamed.statusCode})');
      }

      final total = streamed.contentLength ?? 0;
      final builder = BytesBuilder(copy: false);
      int received = 0;

      await for (final chunk in streamed.stream) {
        builder.add(chunk);
        received += chunk.length;
        if (total > 0) {
          onProgress?.call((received / total).clamp(0.05, 0.96));
        }
      }

      final bytes = builder.takeBytes();
      final cache = await _openCache();
      if (cache == null) {
        throw Exception('Stockage hors-ligne indisponible dans ce navigateur.');
      }

      final blob = web.Blob(
        <JSAny>[bytes.toJS].toJS,
        web.BlobPropertyBag(type: 'audio/mpeg'),
      );
      final respCtor = globalContext.getProperty('Response'.toJS) as JSFunction;
      final init = <String, Object>{
        'status': 200,
        'headers': {'Content-Type': 'audio/mpeg', 'Content-Length': '${bytes.length}'},
      }.jsify();
      final webResp = respCtor.callAsConstructor<JSObject>(blob, init);

      await cache.callMethod<JSPromise>('put'.toJS, url.toJS, webResp).toDart;
      onProgress?.call(1.0);
      return bytes.length;
    } finally {
      client.close();
    }
  }

  @override
  Future<String?> resolveCachedPlayableUrl(String url) async {
    if (_activeBlobUrls.containsKey(url)) {
      return _activeBlobUrls[url];
    }
    final cache = await _openCache();
    if (cache == null) return null;
    try {
      final matched = await cache.callMethod<JSPromise>('match'.toJS, url.toJS).toDart;
      if (matched == null || matched.isUndefinedOrNull) return null;
      final blob = await (matched as JSObject).callMethod<JSPromise>('blob'.toJS).toDart;
      if (blob == null || blob.isUndefinedOrNull) return null;
      final blobUrl = web.URL.createObjectURL(blob as web.Blob);
      _activeBlobUrls[url] = blobUrl;
      return blobUrl;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> hasCached(String url) async {
    final cache = await _openCache();
    if (cache == null) return false;
    try {
      final matched = await cache.callMethod<JSPromise>('match'.toJS, url.toJS).toDart;
      return matched != null && !matched.isUndefinedOrNull;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> removeCached(String url) async {
    final oldBlob = _activeBlobUrls.remove(url);
    if (oldBlob != null) {
      try {
        web.URL.revokeObjectURL(oldBlob);
      } catch (_) {}
    }
    final cache = await _openCache();
    if (cache == null) return;
    try {
      await cache.callMethod<JSPromise>('delete'.toJS, url.toJS).toDart;
    } catch (_) {}
  }

  @override
  Future<void> clearAll() async {
    for (final blobUrl in _activeBlobUrls.values) {
      try {
        web.URL.revokeObjectURL(blobUrl);
      } catch (_) {}
    }
    _activeBlobUrls.clear();
    try {
      final caches = (web.window as JSObject).getProperty('caches'.toJS);
      if (caches != null && !caches.isUndefinedOrNull) {
        await (caches as JSObject).callMethod<JSPromise>('delete'.toJS, _cacheName.toJS).toDart;
      }
    } catch (_) {}
  }
}
