import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import '../models/quran_models.dart';
import '../services/share_card_exporter.dart';
import '../theme/sami3a_theme.dart';
import 'reciter_avatar.dart';

/// Unified Apple-style HD Verse Story Card sheet usable from:
/// - MatchResultScreen (Sami3a recognition)
/// - ReaderScreen (Lire)
/// - FullPlayerScreen (Écouter — long-press any synced verse!)
///
/// Supports 4 visual themes, optional Reciter portrait badge, native iOS Web Share API
/// (AirDrop, WhatsApp, Instagram, Messages) with instant PNG download fallback.
void showVerseShareSheet(
  BuildContext context, {
  required String arabicText,
  required String frenchTranslation,
  required String surahNameArabic,
  required String referenceLabel,
  required int surahNumber,
  required int ayahNumber,
  ReciterInfo? reciter,
}) {
  final cardKey = GlobalKey();
  int themeIdx = 0;
  bool exporting = false;
  bool showReciterBadge = reciter != null;

  const themes = [
    (
      name: 'Nuit Shazam',
      colors: [Color(0xFF0088FF), Color(0xFF003B99), Color(0xFF040B1D)],
      textColor: Colors.white,
      subColor: Color(0xE0FFFFFF),
      accent: Sami3aColors.goldSoft,
      isLight: false,
    ),
    (
      name: 'Émeraude & Or',
      colors: [Color(0xFF0D6E55), Color(0xFF063A2E), Color(0xFF041411)],
      textColor: Colors.white,
      subColor: Color(0xE0FFFFFF),
      accent: Sami3aColors.gold,
      isLight: false,
    ),
    (
      name: 'Minuit Royal',
      colors: [Color(0xFF281A5C), Color(0xFF130D33), Color(0xFF060414)],
      textColor: Colors.white,
      subColor: Color(0xE0FFFFFF),
      accent: Sami3aColors.shazamCyan,
      isLight: false,
    ),
    (
      name: 'Parchemin Sacré',
      colors: [Color(0xFFFBF5E6), Color(0xFFF2E6CA), Color(0xFFE7D5B0)],
      textColor: Color(0xFF1E1912),
      subColor: Color(0xFF4A3D2C),
      accent: Color(0xFF8E5B15),
      isLight: true,
    ),
  ];

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Sami3aColors.bgNavy,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          final t = themes[themeIdx];

          Future<void> shareOrDownloadPng() async {
            setModalState(() => exporting = true);
            try {
              final boundary =
                  cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
              if (boundary == null) throw Exception('Rendu indisponible');
              final image = await boundary.toImage(pixelRatio: 3.0);
              final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
              if (byteData == null) throw Exception('Encodage PNG échoué');
              final bytes = byteData.buffer.asUint8List();
              final filename = 'sami3a_s${surahNumber}_v$ayahNumber.png';
              final shareCaption = [
                arabicText,
                if (frenchTranslation.isNotEmpty) '« $frenchTranslation »',
                '— $referenceLabel${reciter != null ? ' · ${reciter.name}' : ''} (Sami3a)',
              ].join('\n');

              final msg = await exportVerseCardPng(
                bytes,
                filename,
                shareTitle: referenceLabel,
                shareText: shareCaption,
              );
              if (!context.mounted) return;
              if (ctx.mounted) Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
            } catch (e) {
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Partage impossible : $e')),
              );
            } finally {
              if (ctx.mounted) setModalState(() => exporting = false);
            }
          }

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Carte Verset HD · Partage',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 4 Theme pills
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    runSpacing: 6,
                    children: List.generate(themes.length, (i) {
                      return ChoiceChip(
                        label: Text(themes[i].name),
                        selected: themeIdx == i,
                        onSelected: (_) => setModalState(() => themeIdx = i),
                      );
                    }),
                  ),

                  if (reciter != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Checkbox(
                          value: showReciterBadge,
                          activeColor: Sami3aColors.shazamBlue,
                          onChanged: (v) =>
                              setModalState(() => showReciterBadge = v ?? true),
                        ),
                        Text(
                          'Afficher le récitateur (${reciter.name})',
                          style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 10),

                  // Exportable 3x High-Res Story Card
                  RepaintBoundary(
                    key: cardKey,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(26),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: t.colors,
                        ),
                        border: Border.all(
                          color: t.isLight
                              ? t.accent.withValues(alpha: 0.35)
                              : Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: IslamicStarPatternPainter(
                                color: (t.isLight ? t.accent : Colors.white)
                                    .withValues(alpha: t.isLight ? 0.08 : 0.06),
                              ),
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      color: (t.isLight ? t.accent : Colors.white)
                                          .withValues(alpha: 0.14),
                                    ),
                                    child: Text(
                                      surahNameArabic,
                                      style: Sami3aTypography.quran(
                                        fontSize: 16,
                                        color: t.accent,
                                        height: 1.3,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    ayahNumber > 0 ? 'Verset $ayahNumber' : 'Basmala',
                                    style: TextStyle(
                                      color: t.subColor,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              Text(
                                arabicText,
                                textAlign: TextAlign.center,
                                textDirection: TextDirection.rtl,
                                style: Sami3aTypography.quran(
                                  fontSize: 27,
                                  color: t.textColor,
                                  height: 2.0,
                                ),
                              ),
                              if (frenchTranslation.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                Text(
                                  '« $frenchTranslation »',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: t.subColor,
                                    fontSize: 13.8,
                                    height: 1.5,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                              if (reciter != null && showReciterBadge) ...[
                                const SizedBox(height: 18),
                                Center(
                                  child: Container(
                                    padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(24),
                                      color: (t.isLight ? t.accent : Colors.white)
                                          .withValues(alpha: 0.12),
                                      border: Border.all(
                                        color: (t.isLight ? t.accent : Colors.white)
                                            .withValues(alpha: 0.2),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        ReciterAvatar(
                                          reciter: reciter,
                                          size: 26,
                                          circular: true,
                                          borderWidth: 1,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          reciter.name,
                                          style: TextStyle(
                                            color: t.textColor,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 18),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      referenceLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: t.accent,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(5),
                                        child: Image.asset(
                                          'assets/sami3a_logo.png',
                                          width: 18,
                                          height: 18,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'SAMI3A',
                                        style: TextStyle(
                                          color: t.subColor.withValues(alpha: 0.72),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            final text = [
                              arabicText,
                              if (frenchTranslation.isNotEmpty) '\n$frenchTranslation',
                              '\n— $referenceLabel ($surahNameArabic)',
                            ].join();
                            Clipboard.setData(ClipboardData(text: text));
                            HapticFeedback.lightImpact();
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Verset copié')),
                            );
                          },
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          label: const Text('Copier'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: exporting ? null : shareOrDownloadPng,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Sami3aColors.shazamBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          icon: exporting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.ios_share_rounded, size: 18),
                          label: const Text('Partager / PNG HD'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
