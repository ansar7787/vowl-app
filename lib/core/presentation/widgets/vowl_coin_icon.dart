import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Visual variant for [VowlCoinIcon].
enum VowlCoinVariant {
  /// Single minted Vowl gold medallion for compact HUDs, stakes, and flying coins.
  single,

  /// Two staggered coins for treasuries, store packs, chests, and coin rewards.
  stack,
}

/// Custom vector currency emblem for Vowl Coins.
///
/// Renders synchronously via [CustomPaint] with crisp scale-aware geometry across
/// Light, Charcoal Dark, and Midnight themes — zero asset-loading flicker and
/// high visual distinction from `10dp` inline badges up to `48dp` reward heroes.
class VowlCoinIcon extends StatelessWidget {
  /// Logical square bounding size (both width and height).
  final double size;

  /// Whether to render a single coin or stacked coin emblem.
  final VowlCoinVariant variant;

  /// Optional solid monochrome override (e.g. `Colors.white` inside a colored
  /// button). When `null`, renders the signature multi-tone minted gold coin.
  final Color? color;

  /// Adds a subtle grounding shadow below the medallion (useful on floating coins
  /// and large hero rewards).
  final bool showShadow;

  /// Creates a single [VowlCoinIcon] medallion.
  const VowlCoinIcon({
    super.key,
    this.size = 16.0,
    this.variant = VowlCoinVariant.single,
    this.color,
    this.showShadow = false,
  });

  /// Creates a stacked-coins [VowlCoinIcon] for treasuries, packs, and rewards.
  const VowlCoinIcon.stack({
    super.key,
    this.size = 20.0,
    this.color,
    this.showShadow = false,
  }) : variant = VowlCoinVariant.stack;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _VowlCoinPainter(
            variant: variant,
            isDark: isDark,
            monochromeColor: color,
            showShadow: showShadow,
          ),
        ),
      ),
    );
  }
}

class _VowlCoinPainter extends CustomPainter {
  final VowlCoinVariant variant;
  final bool isDark;
  final Color? monochromeColor;
  final bool showShadow;

  const _VowlCoinPainter({
    required this.variant,
    required this.isDark,
    required this.monochromeColor,
    required this.showShadow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    if (s <= 0) return;

    if (variant == VowlCoinVariant.single) {
      _paintCoin(
        canvas: canvas,
        center: Offset(s * 0.5, s * 0.5),
        radius: s * 0.46,
        isBackCoin: false,
      );
      return;
    }

    final backCenter = Offset(s * 0.61, s * 0.39);
    final backRadius = s * 0.34;
    final frontCenter = Offset(s * 0.39, s * 0.61);
    final frontRadius = s * 0.36;
    final gap = (s * 0.065).clamp(1.0, 2.4);

    // Clip the back coin away from the front coin + cutout gap so separation
    // is razor-sharp on any surface without leaving an outer halo around the
    // front coin.
    final backClipPath = Path.combine(
      PathOperation.difference,
      Path()..addOval(
        Rect.fromCircle(center: backCenter, radius: backRadius + 1.0),
      ),
      Path()..addOval(
        Rect.fromCircle(center: frontCenter, radius: frontRadius + gap),
      ),
    );
    canvas.save();
    canvas.clipPath(backClipPath);
    _paintCoin(
      canvas: canvas,
      center: backCenter,
      radius: backRadius,
      isBackCoin: true,
    );
    canvas.restore();

    // Front hero coin (lower-leading)
    _paintCoin(
      canvas: canvas,
      center: frontCenter,
      radius: frontRadius,
      isBackCoin: false,
    );
  }

  void _paintCoin({
    required Canvas canvas,
    required Offset center,
    required double radius,
    required bool isBackCoin,
  }) {
    final diameter = radius * 2;
    final outerRect = Rect.fromCircle(center: center, radius: radius);

    if (monochromeColor != null) {
      final mono = monochromeColor!;
      final fillAlpha = isBackCoin ? 0.14 : 0.24;
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = mono.withValues(alpha: fillAlpha),
      );
      canvas.drawCircle(
        center,
        radius - (diameter * 0.055),
        Paint()
          ..color = mono
          ..style = PaintingStyle.stroke
          ..strokeWidth = (diameter * 0.105).clamp(1.1, 3.6),
      );
      if (!isBackCoin) {
        _drawVowlCrest(canvas, center, radius, mono, null);
      }
      return;
    }

    // Ground shadow when requested (disabled on tiny HUD icons for crisp flatness)
    if (showShadow && !isBackCoin) {
      canvas.drawCircle(
        center.translate(0, diameter * 0.05),
        radius * 0.98,
        Paint()
          ..color = const Color(0xFFB45309).withValues(alpha: isDark ? 0.38 : 0.24)
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            (diameter * 0.10).clamp(1.0, 4.0),
          ),
      );
    }

    // 1. Metallic outer bezel gradient
    final rimColors = isBackCoin
        ? (isDark
              ? const [Color(0xFFF59E0B), Color(0xFFB45309)]
              : const [Color(0xFFD97706), Color(0xFF92400E)])
        : (isDark
              ? const [Color(0xFFFEF08A), Color(0xFFFBBF24), Color(0xFFD97706)]
              : const [Color(0xFFFDE047), Color(0xFFF59E0B), Color(0xFFD97706)]);
    final rimPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: rimColors,
      ).createShader(outerRect);
    canvas.drawCircle(center, radius, rimPaint);

    // 2. Crisp edge definition stroke
    final edgePaint = Paint()
      ..color = isDark
          ? const Color(0xFFFEF08A).withValues(alpha: isBackCoin ? 0.30 : 0.55)
          : const Color(0xFF92400E).withValues(alpha: isBackCoin ? 0.45 : 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (diameter * 0.05).clamp(0.65, 1.8);
    canvas.drawCircle(center, radius - edgePaint.strokeWidth * 0.5, edgePaint);

    // 3. Recessed stamped inner medallion face
    final innerRadius = radius * 0.72;
    final innerRect = Rect.fromCircle(center: center, radius: innerRadius);
    final innerPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isBackCoin
            ? const [Color(0xFF92400E), Color(0xFFB45309)]
            : (isDark
                  ? const [Color(0xFFD97706), Color(0xFFF59E0B)]
                  : const [Color(0xFFB45309), Color(0xFFF59E0B)]),
      ).createShader(innerRect);
    canvas.drawCircle(center, innerRadius, innerPaint);

    // Subtle specular highlight arc on the top-left bevel
    if (!isBackCoin) {
      final highlightArc = Paint()
        ..color = const Color(0xFFFFFBEB).withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = (diameter * 0.045).clamp(0.7, 1.6);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius * 0.84),
        -math.pi * 0.82,
        math.pi * 0.46,
        false,
        highlightArc,
      );

      // 4. Center Kit3 Owl Crest (wavy double-arch brow + V beak from vowl_logo)
      _drawVowlCrest(
        canvas,
        center,
        radius,
        const Color(0xFFFFFBEB),
        const Color(0xFF78350F).withValues(alpha: 0.38),
      );
    }
  }

  /// Stamps the minimalist Kit3 Owl emblem (wavy double-arch brow over the
  /// rounded `V` beak from `vowl_logo.webp`) centered inside the medallion face.
  void _drawVowlCrest(
    Canvas canvas,
    Offset center,
    double radius,
    Color crestColor,
    Color? dropShadowColor,
  ) {
    final browStroke = (radius * 0.165).clamp(1.05, 3.8);
    final beakStroke = (radius * 0.185).clamp(1.15, 4.3);
    final shadowDy = radius * 0.045;

    final browHalfW = radius * 0.37;
    final browEndY = center.dy - radius * 0.18;
    final browMidY = center.dy - radius * 0.16;
    final browCtrlY = center.dy - radius * 0.40;
    final browPeakOffset = radius * 0.185;

    Path buildBrowPath(double dyOffset) => Path()
      ..moveTo(center.dx - browHalfW, browEndY + dyOffset)
      ..quadraticBezierTo(
        center.dx - browPeakOffset,
        browCtrlY + dyOffset,
        center.dx,
        browMidY + dyOffset,
      )
      ..quadraticBezierTo(
        center.dx + browPeakOffset,
        browCtrlY + dyOffset,
        center.dx + browHalfW,
        browEndY + dyOffset,
      );

    final beakHalfW = radius * 0.19;
    final beakTopY = center.dy + radius * 0.05;
    final beakBottomY = center.dy + radius * 0.29;

    Path buildBeakPath(double dyOffset) => Path()
      ..moveTo(center.dx - beakHalfW, beakTopY + dyOffset)
      ..lineTo(center.dx, beakBottomY + dyOffset)
      ..lineTo(center.dx + beakHalfW, beakTopY + dyOffset);

    void drawStroke(Path path, Color color, double strokeWidth) {
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = strokeWidth,
      );
    }

    if (dropShadowColor != null) {
      drawStroke(buildBrowPath(shadowDy), dropShadowColor, browStroke);
      drawStroke(buildBeakPath(shadowDy), dropShadowColor, beakStroke);
    }

    drawStroke(buildBrowPath(0), crestColor, browStroke);
    drawStroke(buildBeakPath(0), crestColor, beakStroke);
  }

  @override
  bool shouldRepaint(covariant _VowlCoinPainter oldDelegate) =>
      oldDelegate.variant != variant ||
      oldDelegate.isDark != isDark ||
      oldDelegate.monochromeColor != monochromeColor ||
      oldDelegate.showShadow != showShadow;
}
