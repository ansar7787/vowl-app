import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/egg_porcelain_palette.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';

/// Crisp Swiss eggshell shard burst played once on reveal, color-matched to the
/// porcelain egg and isolated in a [RepaintBoundary] for native 120Hz.
class EggShellBurstOverlay extends StatefulWidget {
  final double size;

  const EggShellBurstOverlay({super.key, required this.size});

  @override
  State<EggShellBurstOverlay> createState() => _EggShellBurstOverlayState();
}

class _EggShellBurstOverlayState extends State<EggShellBurstOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _hasStarted = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 780),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hasStarted && !VowlMotion.shouldReduceMotion(context)) {
      _hasStarted = true;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (VowlMotion.shouldReduceMotion(context)) return const SizedBox.shrink();
    final isDark = context.isDark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final palette = EggPorcelainPalette.resolve(
      isDark: isDark,
      isMidnight: isMidnight,
    );

    return RepaintBoundary(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            if (_controller.isCompleted) return const SizedBox.shrink();
            return CustomPaint(
              size: Size.square(widget.size),
              painter: _EggShellBurstPainter(
                progress: _controller.value,
                shellFillColor: palette.shellTop,
                shellEdgeColor: palette.outline,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _EggShellBurstPainter extends CustomPainter {
  final double progress;
  final Color shellFillColor;
  final Color shellEdgeColor;

  const _EggShellBurstPainter({
    required this.progress,
    required this.shellFillColor,
    required this.shellEdgeColor,
  });

  static const _shards =
      <({double angle, double distFactor, double rot, double scale})>[
        (angle: -2.6, distFactor: 0.62, rot: -1.6, scale: 1.05),
        (angle: -1.9, distFactor: 0.72, rot: -1.1, scale: 0.85),
        (angle: -1.2, distFactor: 0.68, rot: 1.3, scale: 0.95),
        (angle: -0.45, distFactor: 0.74, rot: 1.8, scale: 1.1),
        (angle: 0.35, distFactor: 0.68, rot: 1.4, scale: 0.9),
        (angle: 1.05, distFactor: 0.56, rot: 0.9, scale: 0.8),
        (angle: 2.15, distFactor: 0.58, rot: -1.2, scale: 0.95),
        (angle: 2.8, distFactor: 0.64, rot: -1.7, scale: 1.0),
      ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = Curves.easeOutCubic.transform(progress);
    final opacity = (1.0 - Curves.easeIn.transform(progress)).clamp(0.0, 1.0);
    if (opacity <= 0.01) return;

    final center = Offset(size.width / 2, size.height / 2);
    final ringPaint = Paint()
      ..color = AppColors.amber500.withValues(alpha: 0.45 * opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (2.8 * (1.0 - t)).clamp(1.0, 2.8);
    canvas.drawCircle(
      center,
      (size.width * 0.22) + (size.width * 0.42 * t),
      ringPaint,
    );

    final shellFill = Paint()..color = shellFillColor.withValues(alpha: 0.96 * opacity);
    final shellEdge = Paint()
      ..color = shellEdgeColor.withValues(alpha: 0.88 * opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    for (final shard in _shards) {
      final travel = size.width * 0.46 * shard.distFactor * t;
      final pos = Offset(
        center.dx + math.cos(shard.angle) * travel,
        center.dy + math.sin(shard.angle) * travel + (16.0 * progress * progress),
      );
      final s = 11.0 * shard.scale * (1.0 - 0.25 * progress);
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(shard.angle + shard.rot * t);
      final path = Path()
        ..moveTo(-s * 0.65, -s * 0.35)
        ..lineTo(s * 0.75, 0)
        ..lineTo(-s * 0.15, s * 0.65)
        ..lineTo(-s * 0.45, s * 0.15)
        ..close();
      canvas.drawPath(path, shellFill);
      canvas.drawPath(path, shellEdge);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _EggShellBurstPainter old) =>
      old.progress != progress ||
      old.shellFillColor != shellFillColor ||
      old.shellEdgeColor != shellEdgeColor;
}
