import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/constants/app_colors.dart';

/// Displays a photo with an optional watermark overlay.
/// When [watermark] is true, a diagonal studio watermark is painted
/// over the image — clients can still see the photo but cannot
/// get a clean copy even via screenshot.
///
/// [memCacheWidth] / [memCacheHeight]: Optimization 3 — Bitmap Downsampling.
/// Pass the *rendered* pixel size of the widget so [CachedNetworkImage] tells
/// the OS to decode only that many pixels into RAM.  A 200×200 cell only needs
/// a 200×200 bitmap; throwing away the surplus cuts per-image RAM by ~96%.
class WatermarkedImage extends StatelessWidget {
  final String imageUrl;
  final BoxFit fit;
  final bool watermark;
  final String watermarkText;
  final int? memCacheWidth;
  final int? memCacheHeight;

  const WatermarkedImage({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.watermark = false,
    this.watermarkText = 'PREVIEW',
    this.memCacheWidth,
    this.memCacheHeight,
  });

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      CachedNetworkImage(
        imageUrl: imageUrl,
        fit: fit,
        // 3. BITMAP DOWNSAMPLING ─ decode at the displayed size only
        memCacheWidth:  memCacheWidth,
        memCacheHeight: memCacheHeight,
        placeholder: (_, __) => Shimmer.fromColors(
          baseColor: AppColors.shimmerBase,
          highlightColor: AppColors.shimmerHighlight,
          child: Container(color: AppColors.shimmerBase),
        ),
        errorWidget: (_, __, ___) => Container(
          color: AppColors.surface,
          child: const Icon(Icons.broken_image, color: AppColors.textHint),
        ),
      ),
      if (watermark) _WatermarkOverlay(text: watermarkText),
    ],
  );
}

class _WatermarkOverlay extends StatelessWidget {
  final String text;
  const _WatermarkOverlay({required this.text});

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _WatermarkPainter(text: text),
  );
}

class _WatermarkPainter extends CustomPainter {
  final String text;
  const _WatermarkPainter({required this.text});

  @override
  void paint(Canvas canvas, Size size) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: Colors.white.withOpacity(0.35),
          fontSize: size.width * 0.08,
          fontWeight: FontWeight.w700,
          letterSpacing: 2,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    canvas.save();
    // Rotate -30° and tile diagonally across the image
    final double spacing = size.width * 0.45;
    final double rows    = (size.height / spacing).ceil() + 2;
    final double cols    = (size.width  / spacing).ceil() + 2;

    for (int row = -1; row < rows; row++) {
      for (int col = -1; col < cols; col++) {
        canvas.save();
        canvas.translate(col * spacing, row * spacing);
        canvas.rotate(-0.5236); // -30°
        textPainter.paint(canvas, Offset.zero);
        canvas.restore();
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WatermarkPainter old) => old.text != text;
}
