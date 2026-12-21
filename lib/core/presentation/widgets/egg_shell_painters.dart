import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/egg_porcelain_palette.dart';

export 'egg_porcelain_palette.dart';
export 'egg_shell_burst_overlay.dart';

/// Canonical Vowl organic egg silhouette in [size] bounds.
Path buildSwissEggPath(Size size) {
  final w = size.width;
  final h = size.height;
  return Path()
    ..moveTo(w * 0.50, h * 0.04)
    ..cubicTo(w * 0.74, h * 0.04, w * 0.90, h * 0.34, w * 0.90, h * 0.62)
    ..cubicTo(w * 0.90, h * 0.86, w * 0.72, h * 0.97, w * 0.50, h * 0.97)
    ..cubicTo(w * 0.28, h * 0.97, w * 0.10, h * 0.86, w * 0.10, h * 0.62)
    ..cubicTo(w * 0.10, h * 0.34, w * 0.26, h * 0.04, w * 0.50, h * 0.04)
    ..close();
}

/// Paints the 2-tone Swiss Matte Owl-Crest Porcelain egg shell with continuous
/// Stage 0..3 Owl expression, ceramic rim contour, and sculpted wing band.
class SwissEggShellPainter extends CustomPainter {
  final bool isDark;
  final bool isMidnight;
  final int stage;
  final bool showCuriousEyes;
  final bool isExcited;
  final bool isHatchShake;

  const SwissEggShellPainter({
    required this.isDark,
    required this.isMidnight,
    required this.stage,
    required this.showCuriousEyes,
    required this.isExcited,
    required this.isHatchShake,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final eggPath = buildSwissEggPath(size);
    final p = EggPorcelainPalette.resolve(
      isDark: isDark,
      isMidnight: isMidnight,
    );
    final rimColor = isHatchShake
        ? Color.lerp(p.outline, const Color(0xFFF59E0B), 0.45)!
        : p.outline;

    canvas.drawPath(eggPath, Paint()..color = p.shellTop);
    canvas.save();
    canvas.clipPath(eggPath);

    final lowerShadow = Path()
      ..moveTo(w * 0.05, h * 0.63)
      ..quadraticBezierTo(w * 0.50, h * 0.78, w * 0.95, h * 0.58)
      ..lineTo(w * 0.95, h)
      ..lineTo(w * 0.05, h)
      ..close();
    canvas.drawPath(lowerShadow, Paint()..color = p.shellBottom);

    final wingBand = Path()
      ..moveTo(w * 0.08, h * 0.61)
      ..lineTo(w * 0.50, h * 0.76)
      ..lineTo(w * 0.92, h * 0.61)
      ..lineTo(w * 0.92, h * 0.68)
      ..lineTo(w * 0.50, h * 0.83)
      ..lineTo(w * 0.08, h * 0.68)
      ..close();
    canvas.drawPath(
      wingBand,
      Paint()..color = p.wingCol.withValues(alpha: isDark ? 0.72 : 0.78),
    );

    final highlightPaint = Paint()
      ..color = p.highlight
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.036).clamp(1.8, 4.2)
      ..strokeCap = StrokeCap.round;
    final highlightArc = Path()
      ..moveTo(w * 0.24, h * 0.28)
      ..cubicTo(w * 0.28, h * 0.16, w * 0.36, h * 0.11, w * 0.44, h * 0.10);
    canvas.drawPath(highlightArc, highlightPaint);

    _paintOwlFace(canvas, size, p);
    canvas.restore();

    canvas.drawPath(
      eggPath,
      Paint()
        ..color = rimColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = (w * 0.023).clamp(1.7, 2.6)
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _paintOwlFace(Canvas canvas, Size size, EggPorcelainPalette p) {
    final w = size.width;
    final h = size.height;
    final eyeY = h * 0.50;
    final leftX = w * 0.385;
    final rightX = w * 0.615;
    final strokePaint = Paint()
      ..color = p.lidColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.025).clamp(1.5, 2.7)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (isHatchShake) {
      // Straining "> <" squeeze eyes during 1.4s hatch buildup wobble.
      final rx = w * 0.052;
      final ry = h * 0.036;
      final leftEye = Path()
        ..moveTo(leftX - rx, eyeY - ry)
        ..lineTo(leftX + rx * 0.7, eyeY)
        ..lineTo(leftX - rx, eyeY + ry);
      final rightEye = Path()
        ..moveTo(rightX + rx, eyeY - ry)
        ..lineTo(rightX - rx * 0.7, eyeY)
        ..lineTo(rightX + rx, eyeY + ry);
      canvas.drawPath(leftEye, strokePaint);
      canvas.drawPath(rightEye, strokePaint);
    } else if (!showCuriousEyes || stage <= 0) {
      // Stage 0: peaceful sleeping lids.
      for (final cx in [leftX, rightX]) {
        final lid = Path()
          ..moveTo(cx - w * 0.055, eyeY)
          ..quadraticBezierTo(cx, eyeY + h * 0.032, cx + w * 0.055, eyeY);
        canvas.drawPath(lid, strokePaint);
      }
    } else {
      // Stage 1 (curious), Stage 2 (focused brow), Stage 3 (excited sparkle).
      final r = w * 0.072;
      final ry = stage >= 3 ? r * 1.16 : (stage == 2 ? r * 1.08 : r);
      final eyeStroke = Paint()
        ..color = p.outline.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.05;
      for (final (idx, cx) in [leftX, rightX].indexed) {
        final rect = Rect.fromCenter(center: Offset(cx, eyeY), width: r * 2, height: ry * 2);
        canvas.drawOval(rect, Paint()..color = Colors.white);
        canvas.drawOval(rect, eyeStroke);
        final pupilDx = stage == 1 ? r * 0.22 : (idx == 0 ? r * 0.14 : -r * 0.14);
        final pupilDy = stage == 1 ? -r * 0.08 : 0.0;
        canvas.drawCircle(Offset(cx + pupilDx, eyeY + pupilDy), r * 0.54, Paint()..color = const Color(0xFF1C1917));
        canvas.drawCircle(Offset(cx + pupilDx - r * 0.18, eyeY + pupilDy - r * 0.22), r * 0.22, Paint()..color = Colors.white);
        if (stage >= 3) {
          canvas.drawCircle(Offset(cx + pupilDx + r * 0.18, eyeY + pupilDy + r * 0.20), r * 0.12, Paint()..color = Colors.white);
        }
      }
      if (stage >= 2) {
        final browPaint = Paint()..color = p.lidColor..style = PaintingStyle.stroke..strokeWidth = (w * 0.020).clamp(1.2, 2.2)..strokeCap = StrokeCap.round;
        final browY = eyeY - ry - h * 0.022;
        final lift = stage >= 3 ? -h * 0.018 : h * 0.010;
        canvas.drawPath(Path()..moveTo(leftX - r * 0.75, browY)..quadraticBezierTo(leftX, browY + lift, leftX + r * 0.75, browY + (stage == 2 ? h * 0.016 : 0.0)), browPaint);
        canvas.drawPath(Path()..moveTo(rightX - r * 0.75, browY + (stage == 2 ? h * 0.016 : 0.0))..quadraticBezierTo(rightX, browY + lift, rightX + r * 0.75, browY), browPaint);
      }
    }

    final beakTop = eyeY + h * 0.060;
    final beak = Path()
      ..moveTo(w * 0.468, beakTop)
      ..lineTo(w * 0.532, beakTop)
      ..lineTo(w * 0.50, beakTop + h * 0.044)
      ..close();
    canvas.drawPath(beak, Paint()..color = const Color(0xFFF59E0B));
  }

  @override
  bool shouldRepaint(covariant SwissEggShellPainter old) =>
      old.isDark != isDark ||
      old.isMidnight != isMidnight ||
      old.stage != stage ||
      old.showCuriousEyes != showCuriousEyes ||
      old.isExcited != isExcited ||
      old.isHatchShake != isHatchShake;
}

/// Sculpted tonal ceramic crown fissures (`1..3`) matching the porcelain shell.
class EggCrackPainter extends CustomPainter {
  final bool isDark;
  final bool isMidnight;
  final int stage;
  final bool dramatic;
  final double latestStageProgress;
  final double hatchFractureProgress;

  const EggCrackPainter({
    this.isDark = false,
    this.isMidnight = false,
    this.stage = 3,
    this.dramatic = false,
    this.latestStageProgress = 1.0,
    this.hatchFractureProgress = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final isHatchingBurst = dramatic && hatchFractureProgress > 0.0;
    final baseStroke = (w * 0.025).clamp(1.9, 3.1);
    final p = EggPorcelainPalette.resolve(isDark: isDark, isMidnight: isMidnight);

    final bevelPaint = Paint()
      ..color = isHatchingBurst ? const Color(0xFFFBBF24).withValues(alpha: 0.90) : p.bevel
      ..strokeWidth = baseStroke * 1.45
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final groovePaint = Paint()
      ..color = isHatchingBurst ? p.outline : p.groove
      ..strokeWidth = baseStroke * 0.72
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final crack1 = Path()
      ..moveTo(w * 0.50, h * 0.05)
      ..lineTo(w * 0.455, h * 0.18)
      ..lineTo(w * 0.545, h * 0.27)
      ..lineTo(w * 0.47, h * 0.36);
    final crack2 = Path()
      ..moveTo(w * 0.455, h * 0.18)
      ..lineTo(w * 0.30, h * 0.24)
      ..lineTo(w * 0.20, h * 0.33);
    final crack3 = Path()
      ..moveTo(w * 0.545, h * 0.27)
      ..lineTo(w * 0.70, h * 0.23)
      ..lineTo(w * 0.81, h * 0.32)
      ..moveTo(w * 0.47, h * 0.36)
      ..lineTo(w * 0.52, h * 0.43);

    final paths = <(int, Path)>[if (stage >= 1) (1, crack1), if (stage >= 2) (2, crack2), if (stage >= 3) (3, crack3)];
    canvas.save();
    canvas.clipPath(buildSwissEggPath(size));
    for (final (level, path) in paths) {
      final frac = dramatic && level == stage && !isHatchingBurst ? latestStageProgress.clamp(0.0, 1.0) : 1.0;
      if (frac <= 0.0) continue;
      final draw = frac >= 0.999 ? path : _extractPartialPath(path, frac);
      canvas.save();
      canvas.translate(0.9, 1.0);
      canvas.drawPath(draw, bevelPaint);
      canvas.restore();
      canvas.drawPath(draw, groovePaint);
    }

    if (isHatchingBurst) {
      final burst = Path()
        ..moveTo(w * 0.20, h * 0.33)
        ..lineTo(w * 0.12, h * 0.42)
        ..moveTo(w * 0.81, h * 0.32)
        ..lineTo(w * 0.88, h * 0.40);
      final draw = _extractPartialPath(burst, hatchFractureProgress.clamp(0.0, 1.0));
      canvas.drawPath(draw, bevelPaint);
      canvas.drawPath(draw, groovePaint);
    }
    canvas.restore();
  }

  static Path _extractPartialPath(Path fullPath, double fraction) {
    final result = Path();
    for (final metric in fullPath.computeMetrics()) {
      final len = metric.length * fraction;
      if (len > 0) result.addPath(metric.extractPath(0, len), Offset.zero);
    }
    return result;
  }

  @override
  bool shouldRepaint(covariant EggCrackPainter old) =>
      old.isDark != isDark ||
      old.isMidnight != isMidnight ||
      old.stage != stage ||
      old.dramatic != dramatic ||
      old.latestStageProgress != latestStageProgress ||
      old.hatchFractureProgress != hatchFractureProgress;
}
