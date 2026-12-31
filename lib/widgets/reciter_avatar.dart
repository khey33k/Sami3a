import 'package:flutter/material.dart';
import '../models/quran_models.dart';
import '../theme/sami3a_theme.dart';

/// Deterministic Apple-Music-style ambient palettes shared by reciter avatars & covers.
List<Color> reciterPalette(int seed) {
  const palettes = [
    [Color(0xFF0088FF), Color(0xFF003B99), Color(0xFF040D24)],
    [Color(0xFF00A878), Color(0xFF045B4D), Color(0xFF031718)],
    [Color(0xFF5B4BDB), Color(0xFF2B1C75), Color(0xFF09071F)],
    [Color(0xFFD97724), Color(0xFF7D340C), Color(0xFF1A0B05)],
    [Color(0xFF1B8FB5), Color(0xFF0A4766), Color(0xFF041421)],
    [Color(0xFF9C356C), Color(0xFF4D153B), Color(0xFF160613)],
  ];
  return palettes[seed.abs() % palettes.length];
}

/// Crisp, face-framed reciter portrait widget optimized for locked 60/120fps scrolling:
/// 1. Local bundled `assets/reciters/{id}.jpg` decoded at exact DPR cacheWidth + gaplessPlayback
/// 2. Optional remote `photoUrl` fallback
/// 3. Refined Islamic geometric + Arabic calligraphy medallion when no portrait exists.
class ReciterAvatar extends StatelessWidget {
  final ReciterInfo reciter;
  final double size;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final bool circular;
  final bool highlighted;
  final Color? borderColor;
  final double borderWidth;
  final List<BoxShadow>? shadows;

  const ReciterAvatar({
    super.key,
    required this.reciter,
    this.size = 48,
    this.width,
    this.height,
    this.borderRadius,
    this.circular = false,
    this.highlighted = false,
    this.borderColor,
    this.borderWidth = 1.0,
    this.shadows,
  });

  @override
  Widget build(BuildContext context) {
    final w = width ?? size;
    final h = height ?? size;
    final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 3.0);
    final decodeW = (w * dpr).round().clamp(64, 440);
    final radius = circular
        ? BorderRadius.circular(w > h ? w : h)
        : (borderRadius ?? BorderRadius.circular(14));
    final pal = reciterPalette(reciter.id);
    final effectiveBorder = borderColor ??
        (highlighted
            ? Sami3aColors.gold.withValues(alpha: 0.7)
            : Colors.white.withValues(alpha: 0.18));

    Widget content;
    final asset = reciter.photoAsset;
    final url = reciter.photoUrl;

    if (asset != null && asset.isNotEmpty) {
      content = Image.asset(
        asset,
        width: w,
        height: h,
        cacheWidth: decodeW,
        gaplessPlayback: true,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => url != null && url.isNotEmpty
            ? _buildNetworkImage(url, w, h, decodeW, pal)
            : _buildFallbackArtwork(w, h, pal),
      );
    } else if (url != null && url.isNotEmpty) {
      content = _buildNetworkImage(url, w, h, decodeW, pal);
    } else {
      content = _buildFallbackArtwork(w, h, pal);
    }

    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: highlighted
              ? const [Sami3aColors.gold, Color(0xFFB57A10)]
              : [pal[0], pal[1]],
        ),
        border: borderWidth > 0
            ? Border.all(color: effectiveBorder, width: borderWidth)
            : null,
        boxShadow: shadows,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: content,
      ),
    );
  }

  Widget _buildNetworkImage(String url, double w, double h, int decodeW, List<Color> pal) {
    return Image.network(
      url,
      width: w,
      height: h,
      cacheWidth: decodeW,
      gaplessPlayback: true,
      fit: BoxFit.cover,
      alignment: Alignment.topCenter,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => _buildFallbackArtwork(w, h, pal),
      loadingBuilder: (_, child, progress) {
        if (progress == null) return child;
        return _buildFallbackArtwork(w, h, pal);
      },
    );
  }

  Widget _buildFallbackArtwork(double w, double h, List<Color> pal) {
    final compact = w < 64;
    final initial = reciter.name.isNotEmpty ? reciter.name[0].toUpperCase() : 'ق';
    final arInitial = reciter.nameArabic.trim().isNotEmpty
        ? reciter.nameArabic.trim().split(' ').first
        : '';

    return RepaintBoundary(
      child: Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: highlighted
                ? const [Color(0xFFE5B349), Color(0xFF9C6911)]
                : [pal[0], pal[1], pal[2]],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: IslamicStarPatternPainter(
                color: Colors.white.withValues(alpha: 0.14),
              ),
            ),
            Center(
              child: compact
                  ? Text(
                      initial,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: (w * 0.40).clamp(13.0, 26.0),
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.mosque_rounded,
                          color: Sami3aColors.goldSoft.withValues(alpha: 0.85),
                          size: (w * 0.24).clamp(22.0, 44.0),
                        ),
                        if (arInitial.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              arInitial,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontFamily: Sami3aTypography.arabicUiFontFamily,
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: (w * 0.16).clamp(14.0, 24.0),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
