import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';
import 'package:web/web.dart' as web;

/// Exports or natively shares a Verse Card PNG:
/// - On iOS Safari / Android Chrome supporting `navigator.share({ files })`: opens the native OS
///   share sheet (AirDrop, WhatsApp, Instagram Stories, Messages)!
/// - On desktop or unsupported browsers: falls back cleanly to instant PNG download.
Future<String> exportVerseCardPng(
  Uint8List pngBytes,
  String filename, {
  String shareTitle = 'Sami3a · Verset du Coran',
  String shareText = '',
}) async {
  final blobParts = <JSAny>[pngBytes.toJS].toJS;
  final blob = web.Blob(blobParts, web.BlobPropertyBag(type: 'image/png'));

  // 1. Try native Web Share API Level 2 (file sharing on iOS Safari 15+ / Android Chrome)
  try {
    final nav = web.window.navigator as JSObject;
    final canShareFn = nav.getProperty('canShare'.toJS);
    final shareFn = nav.getProperty('share'.toJS);
    if (canShareFn != null &&
        !canShareFn.isUndefinedOrNull &&
        shareFn != null &&
        !shareFn.isUndefinedOrNull) {
      final fileCtor = globalContext.getProperty('File'.toJS) as JSFunction;
      final file = fileCtor.callAsConstructor<JSObject>(
        <JSAny>[blob].toJS,
        filename.toJS,
        <String, Object>{'type': 'image/png'}.jsify(),
      );
      final filesArr = <JSAny>[file].toJS;
      final sharePayload = <String, Object?>{
        'files': filesArr,
        'title': shareTitle,
        if (shareText.isNotEmpty) 'text': shareText,
      };
      final payloadJs = JSObject();
      payloadJs.setProperty('files'.toJS, filesArr);
      payloadJs.setProperty('title'.toJS, shareTitle.toJS);
      if (shareText.isNotEmpty) {
        payloadJs.setProperty('text'.toJS, shareText.toJS);
      }
      final canShare = nav.callMethod<JSBoolean>('canShare'.toJS, payloadJs).toDart;
      if (canShare) {
        await nav.callMethod<JSPromise>('share'.toJS, payloadJs).toDart;
        return sharePayload.isNotEmpty ? 'Carte partagée avec succès !' : 'Carte partagée !';
      }
    }
  } catch (e) {
    // If user explicitly cancelled the native share sheet, don't force a file download
    if (e.toString().toLowerCase().contains('abort')) {
      return 'Partage annulé';
    }
  }

  // 2. Clean fallback: direct PNG file download
  final url = web.URL.createObjectURL(blob);
  final anchor = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = url
    ..download = filename
    ..style.display = 'none';
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);
  return 'Image téléchargée ($filename)';
}
