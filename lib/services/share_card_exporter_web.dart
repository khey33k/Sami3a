import 'dart:js_interop';
import 'dart:typed_data';
import 'package:web/web.dart' as web;

Future<String> exportVerseCardPng(Uint8List pngBytes, String filename) async {
  final blobParts = <JSAny>[pngBytes.toJS].toJS;
  final blob = web.Blob(blobParts, web.BlobPropertyBag(type: 'image/png'));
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
