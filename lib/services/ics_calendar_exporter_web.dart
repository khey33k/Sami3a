import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';
import 'package:web/web.dart' as web;

Future<String> exportIcsToCalendar(
  String icsContent,
  String filename, {
  bool preferNativeShare = false,
}) async {
  final bytes = Uint8List.fromList(utf8.encode(icsContent));
  final jsPart = bytes.toJS;

  // 1. Optional iOS Native Share Sheet path (lets user tap "Calendrier" or AirDrop from PWA)
  if (preferNativeShare) {
    try {
      final nav = web.window.navigator;
      final canShareProp = nav.getProperty('canShare'.toJS);
      final shareProp = nav.getProperty('share'.toJS);
      if (canShareProp != null &&
          !canShareProp.isUndefinedOrNull &&
          shareProp != null &&
          !shareProp.isUndefinedOrNull) {
        final file = web.File(
          [jsPart].toJS,
          filename,
          web.FilePropertyBag(type: 'text/calendar;charset=utf-8'),
        );
        final shareData = web.ShareData(
          files: [file].toJS,
          title: 'Horaires de prière Sami3a',
          text: 'Importer les horaires de prière dans Calendrier iOS',
        );
        if (nav.canShare(shareData)) {
          await nav.share(shareData).toDart;
          return 'Partagé vers Calendrier iOS ✓';
        }
      }
    } catch (e) {
      final msg = e.toString().toLowerCase();
      if (msg.contains('abort') || msg.contains('cancel')) {
        return 'Partage annulé';
      }
    }
  }

  // 2. Direct RFC 5545 text/calendar download/open:
  // On iOS Safari, opening a text/calendar Blob/data URI launches the native
  // Apple Calendar "Ajouter tous les événements" sheet automatically!
  try {
    final blob = web.Blob(
      [jsPart].toJS,
      web.BlobPropertyBag(type: 'text/calendar;charset=utf-8'),
    );
    final url = web.URL.createObjectURL(blob);
    final anchor = web.HTMLAnchorElement()
      ..href = url
      ..download = filename
      ..rel = 'noopener'
      ..style.display = 'none';
    web.document.body?.append(anchor);
    anchor.click();
    anchor.remove();
    Future<void>.delayed(const Duration(seconds: 6), () {
      try {
        web.URL.revokeObjectURL(url);
      } catch (_) {}
    });
    return 'Calendrier .ics prêt — touchez « Ajouter tout » dans Calendrier iOS ✓';
  } catch (e) {
    return 'Erreur lors de l\'export .ics : $e';
  }
}
