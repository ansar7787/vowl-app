import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';

class _EggPalette {
  _EggPalette._();
  static const Color shellLight = Color(0xFF93C5FD);
  static const Color shellMid = Color(0xFF1D4ED8);
  static const Color shellShadow = Color(0xFF1E3A8A);
  static const Color shellGlow = Color(0xFF60A5FA);
}

/// Stylized animated Vowl egg supporting progressive crack propagation (`0..3`),
/// rotational tremor/shake when hatching, curious eyes, and shell-glow feedback.
class ProgressiveEggWidget extends StatefulWidget {
  /// Crack stage: `0` (pristine), `1` (33%), `2` (66%), `3` (100% golden fissure glow).
  final int crackStage;

  /// Optional explicit width; defaults to a responsive size suitable for Hero stage.
  final double? width;

  /// Whether to strain and rock the egg energetically (e.g. right before hatching).
  final bool isShaking;

  /// Whether cute curious eyes peek through when cracking begins.
  final bool showCuriousEyes;

  /// Optional tap handler.
  final VoidCallback? onTap;

  /// Semantics label for screen readers.
  final String? semanticsLabel;

  /// Enables intense dramatic hatching glow, branching fissures, and strain
  /// wobble (intended for the final hatch reveal screen, while the 3-round
  /// warm-up game uses lighter, crisp standard cracks).
  final bool dramaticHatch;

  const ProgressiveEggWidget({
    super.key,
    this.crackStage = 0,
    this.width,
    this.isShaking = false,
    this.showCuriousEyes = true,
    this.onTap,
    this.semanticsLabel,
    this.dramaticHatch = false,
  });

  @override
  State<ProgressiveEggWidget> createState() => _ProgressiveEggWidgetState();
}

class _ProgressiveEggWidgetState extends State<ProgressiveEggWidget>
    with TickerProviderStateMixin {
  late final AnimationController _crackController;
  late final AnimationController _shakeController;
  int _lastAnimatedStage = 0;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _crackController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
      value: widget.crackStage > 0 ? 1.0 : 0.0,
    );
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _lastAnimatedStage = widget.crackStage.clamp(0, 3);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = VowlMotion.shouldReduceMotion(context);
    _syncShakeAnimation();
  }

  void _syncShakeAnimation() {
    if (widget.isShaking && widget.dramaticHatch && !_reduceMotion) {
      if (!_shakeController.isAnimating) {
        _shakeController.repeat();
      }
    } else if (_shakeController.isAnimating || _shakeController.value != 0.0) {
      _shakeController.stop();
      _shakeController.value = 0.0;
    }
  }

  @override
  void didUpdateWidget(covariant ProgressiveEggWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextStage = widget.crackStage.clamp(0, 3);
    if (nextStage > _lastAnimatedStage) {
      _lastAnimatedStage = nextStage;
      if (_reduceMotion || !widget.dramaticHatch) {
        _crackController.value = 1.0;
      } else {
        _crackController.forward(from: 0.0);
      }
    } else if (nextStage == 0 && oldWidget.crackStage > 0) {
      _lastAnimatedStage = 0;
      _crackController.value = 0.0;
    } else if (widget.isShaking && !oldWidget.isShaking && widget.dramaticHatch) {
      if (_reduceMotion) {
        _crackController.value = 1.0;
      } else {
        _crackController.forward(from: 0.0);
      }
    }

    _syncShakeAnimation();
  }

  @override
  void dispose() {
    _crackController.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final maxAllowed = MediaQuery.of(context).size.width * 0.50;
    final eggW = (widget.width ?? 180.r).clamp(72.0, maxAllowed);
    final eggH = eggW * (240 / 180);
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final clampedStage = widget.crackStage.clamp(0, 3);

    Widget buildEggShell(double crackProgress, double tremorPhase) {
      final isDramatic = widget.dramaticHatch;
      final glowPulse = (isDramatic && widget.isShaking)
          ? 0.38 + 0.22 * math.sin(tremorPhase * math.pi * 2)
          : (clampedStage >= 3 ? (isDramatic ? 0.40 : 0.36) : 0.16);
      final isGoldenBorder =
          clampedStage >= 3 || (isDramatic && widget.isShaking);

      return AnimatedContainer(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 300),
        width: eggW,
        height: eggH,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.only(
            topLeft: Radius.elliptical(eggW / 2, eggH * 0.583),
            topRight: Radius.elliptical(eggW / 2, eggH * 0.583),
            bottomLeft: Radius.elliptical(eggW / 2, eggH * 0.417),
            bottomRight: Radius.elliptical(eggW / 2, eggH * 0.417),
          ),
          border: Border.all(
            color: isGoldenBorder
                ? AppColors.amber400.withValues(alpha: isDramatic ? 0.88 : 0.75)
                : Colors.white.withValues(alpha: isDramatic ? 0.44 : 0.42),
            width: isGoldenBorder ? (isDramatic ? 2.4 : 2.2) : 1.5,
          ),
          gradient: RadialGradient(
            center: const Alignment(-0.35, -0.35),
            radius: 0.85,
            colors: [
              Colors.white.withValues(alpha: isDramatic ? 0.82 : 0.78),
              _EggPalette.shellLight.withValues(alpha: isDramatic ? 0.48 : 0.45),
              _EggPalette.shellMid.withValues(alpha: isDramatic ? 0.62 : 0.58),
            ],
            stops: const [0.0, 0.42, 1.0],
          ),
          boxShadow: [
            BoxShadow(
              color: _EggPalette.shellShadow.withValues(
                alpha: isDramatic ? 0.24 : 0.22,
              ),
              blurRadius: 20,
              offset: const Offset(0, 12),
            ),
            BoxShadow(
              color: (clampedStage >= 2 || (isDramatic && widget.isShaking)
                      ? AppColors.amber400
                      : _EggPalette.shellGlow)
                  .withValues(alpha: glowPulse.clamp(0.1, 0.75)),
              blurRadius: (isDramatic && widget.isShaking)
                  ? 34
                  : (clampedStage >= 3 ? (isDramatic ? 26 : 24) : 12),
              spreadRadius: (isDramatic && widget.isShaking)
                  ? 6
                  : (clampedStage >= 3 ? 2 : -2),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Warm inner fissure glow bleeding through only on final hatch screen
            if (isDramatic && clampedStage >= 2)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.elliptical(eggW / 2, eggH * 0.583),
                      topRight: Radius.elliptical(eggW / 2, eggH * 0.583),
                      bottomLeft: Radius.elliptical(eggW / 2, eggH * 0.417),
                      bottomRight: Radius.elliptical(eggW / 2, eggH * 0.417),
                    ),
                    gradient: RadialGradient(
                      colors: [
                        AppColors.amber400.withValues(
                          alpha: widget.isShaking ? 0.34 : 0.14,
                        ),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            Center(
              child: widget.showCuriousEyes && clampedStage >= 1
                  ? _CuriousEggEyes(
                      size: eggW * 0.34,
                      isExcited:
                          clampedStage >= 2 || (isDramatic && widget.isShaking),
                    )
                  : Icon(
                      Icons.auto_awesome,
                      color: Colors.white.withValues(alpha: 0.72),
                      size: eggW * 0.24,
                    ),
            ),
            if (clampedStage >= 1)
              Positioned.fill(
                child: CustomPaint(
                  painter: EggCrackPainter(
                    stage: clampedStage,
                    dramatic: isDramatic,
                    latestStageProgress:
                        (!isDramatic || reduceMotion) ? 1.0 : crackProgress,
                    hatchFractureProgress: (isDramatic && widget.isShaking)
                        ? (reduceMotion ? 1.0 : crackProgress)
                        : 0.0,
                  ),
                ),
              ),
          ],
        ),
      );
    }

    Widget egg = AnimatedBuilder(
      animation: Listenable.merge([_crackController, _shakeController]),
      builder: (context, _) {
        final crackT = Curves.easeOutCubic.transform(_crackController.value);
        final shakeT = _shakeController.value;
        final double dx;
        final double angle;
        final double scale;
        if (widget.isShaking && widget.dramaticHatch && !reduceMotion) {
          dx = math.sin(shakeT * math.pi * 6) * 6.5;
          angle = math.sin(shakeT * math.pi * 4) * 0.11;
          scale = 1.0 + 0.055 * (0.5 - 0.5 * math.cos(shakeT * math.pi * 4));
        } else {
          dx = 0.0;
          angle = 0.0;
          scale = 1.0;
        }
        return Transform.translate(
          offset: Offset(dx, 0),
          child: Transform.rotate(
            angle: angle,
            alignment: const Alignment(0, 0.4),
            child: Transform.scale(
              scale: scale,
              child: buildEggShell(crackT, shakeT),
            ),
          ),
        );
      },
    );

    if (!reduceMotion && !(widget.dramaticHatch && widget.isShaking)) {
      var animatedEgg = egg
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .moveY(begin: -6, end: 6, duration: 2000.ms, curve: Curves.easeInOut);
      if (clampedStage == 0) {
        animatedEgg = animatedEgg.shimmer(
          color: Colors.white.withValues(alpha: 0.25),
          duration: 2400.ms,
        );
      }
      if (!widget.dramaticHatch && widget.isShaking) {
        animatedEgg = animatedEgg.shake(hz: 8, duration: 750.ms);
      }
      egg = animatedEgg;
    }

    if (widget.onTap != null || widget.semanticsLabel != null) {
      egg = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Semantics(
          label: widget.semanticsLabel,
          button: widget.onTap != null,
          child: egg,
        ),
      );
    }

    return egg;
  }
}

class _CuriousEggEyes extends StatelessWidget {
  final double size;
  final bool isExcited;

  const _CuriousEggEyes({required this.size, required this.isExcited});

  @override
  Widget build(BuildContext context) {
    final eyeSize = size * 0.34;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _singleEye(eyeSize),
        SizedBox(width: size * 0.22),
        _singleEye(eyeSize),
      ],
    );
  }

  Widget _singleEye(double eyeSize) {
    return Container(
      width: eyeSize,
      height: isExcited ? eyeSize * 1.12 : eyeSize,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.indigo500.withValues(alpha: 0.28),
            blurRadius: 6,
          ),
        ],
      ),
      alignment: const Alignment(0.15, -0.1),
      child: Container(
        width: eyeSize * 0.52,
        height: eyeSize * 0.52,
        decoration: const BoxDecoration(
          color: Color(0xFF0F172A),
          shape: BoxShape.circle,
        ),
        alignment: const Alignment(-0.35, -0.35),
        child: Container(
          width: eyeSize * 0.18,
          height: eyeSize * 0.18,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

/// Draws progressive glowing crack lines across the egg (`stage` 1, 2, or 3).
///
/// The base 3 crack lines are identical between the 3-round challenge and the
/// pre-tap `HatchingPage` so the shell matches seamlessly. When actively
/// hatching (`hatchFractureProgress > 0`), additional branching fissures grow
/// outward from the existing cracks.
class EggCrackPainter extends CustomPainter {
  final int stage;
  final bool dramatic;
  final double latestStageProgress;
  final double hatchFractureProgress;

  const EggCrackPainter({
    this.stage = 3,
    this.dramatic = false,
    this.latestStageProgress = 1.0,
    this.hatchFractureProgress = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final isFinal = stage >= 3;
    final isHatchingBurst = dramatic && hatchFractureProgress > 0.0;
    final paint = Paint()
      ..color = isFinal
          ? (isHatchingBurst
                ? const Color(0xFFFEF08A)
                : const Color(0xFFFDE047))
          : AppColors.amber400
      ..strokeWidth = isFinal ? (isHatchingBurst ? 3.6 : 3.4) : 2.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final glowPaint = Paint()
      ..color = AppColors.amber400.withValues(
        alpha: isFinal ? (isHatchingBurst ? 0.68 : 0.55) : 0.35,
      )
      ..strokeWidth = isFinal ? (isHatchingBurst ? 8.5 : 7.5) : 5.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Canonical 3-stage crack lines shared between EggChallengePage & HatchingPage
    final crack1 = Path()
      ..moveTo(size.width * 0.50, size.height * 0.28)
      ..lineTo(size.width * 0.45, size.height * 0.43)
      ..lineTo(size.width * 0.55, size.height * 0.57)
      ..lineTo(size.width * 0.48, size.height * 0.72);

    final crack2 = Path()
      ..moveTo(size.width * 0.45, size.height * 0.43)
      ..lineTo(size.width * 0.29, size.height * 0.47)
      ..lineTo(size.width * 0.20, size.height * 0.52);

    final crack3 = Path()
      ..moveTo(size.width * 0.55, size.height * 0.57)
      ..lineTo(size.width * 0.73, size.height * 0.55)
      ..lineTo(size.width * 0.82, size.height * 0.62);

    final stagePaths = <(int, Path)>[
      if (stage >= 1) (1, crack1),
      if (stage >= 2) (2, crack2),
      if (stage >= 3) (3, crack3),
    ];

    for (final (crackLevel, path) in stagePaths) {
      final fraction =
          dramatic && crackLevel == stage && !isHatchingBurst
              ? latestStageProgress.clamp(0.0, 1.0)
              : 1.0;
      if (fraction <= 0.0) continue;

      final drawPath =
          fraction >= 0.999 ? path : _extractPartialPath(path, fraction);
      canvas.drawPath(drawPath, glowPaint);
      canvas.drawPath(drawPath, paint);
    }

    // Extra branching fissures animated during active hatching tap/shake
    if (isHatchingBurst) {
      final burstFraction = hatchFractureProgress.clamp(0.0, 1.0);
      final hatchBranches = Path()
        ..moveTo(size.width * 0.50, size.height * 0.28)
        ..lineTo(size.width * 0.47, size.height * 0.18)
        ..moveTo(size.width * 0.45, size.height * 0.43)
        ..lineTo(size.width * 0.64, size.height * 0.35)
        ..lineTo(size.width * 0.75, size.height * 0.27)
        ..moveTo(size.width * 0.20, size.height * 0.52)
        ..lineTo(size.width * 0.12, size.height * 0.48)
        ..moveTo(size.width * 0.82, size.height * 0.62)
        ..lineTo(size.width * 0.90, size.height * 0.58)
        ..moveTo(size.width * 0.48, size.height * 0.72)
        ..lineTo(size.width * 0.53, size.height * 0.82);

      final drawBurst = burstFraction >= 0.999
          ? hatchBranches
          : _extractPartialPath(hatchBranches, burstFraction);
      canvas.drawPath(drawBurst, glowPaint);
      canvas.drawPath(drawBurst, paint);
    }
  }

  static Path _extractPartialPath(Path fullPath, double fraction) {
    final result = Path();
    for (final metric in fullPath.computeMetrics()) {
      final extractLen = metric.length * fraction;
      if (extractLen > 0) {
        result.addPath(metric.extractPath(0, extractLen), Offset.zero);
      }
    }
    return result;
  }

  @override
  bool shouldRepaint(covariant EggCrackPainter oldDelegate) =>
      oldDelegate.stage != stage ||
      oldDelegate.dramatic != dramatic ||
      oldDelegate.latestStageProgress != latestStageProgress ||
      oldDelegate.hatchFractureProgress != hatchFractureProgress;
}

/// Explosive outward eggshell shards + golden shockwave ring played once when
/// the egg breaks open into fragments during Stage 2 reveal.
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
      duration: const Duration(milliseconds: 850),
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
    if (VowlMotion.shouldReduceMotion(context)) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          if (_controller.isCompleted) return const SizedBox.shrink();
          return CustomPaint(
            size: Size.square(widget.size),
            painter: _EggShellBurstPainter(progress: _controller.value),
          );
        },
      ),
    );
  }
}

class _EggShellBurstPainter extends CustomPainter {
  final double progress;

  const _EggShellBurstPainter({required this.progress});

  static const _shards = <({double angle, double distFactor, double rot, double scale})>[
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

    // 1. Expanding golden shockwave ring
    final ringRadius = (size.width * 0.22) + (size.width * 0.42 * t);
    final ringPaint = Paint()
      ..color = AppColors.amber400.withValues(alpha: 0.55 * opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (4.5 * (1.0 - t)).clamp(1.0, 4.5);
    canvas.drawCircle(center, ringRadius, ringPaint);

    // 2. Flying jagged shell shards
    final shellFill = Paint()
      ..color = _EggPalette.shellLight.withValues(alpha: 0.95 * opacity)
      ..style = PaintingStyle.fill;
    final shellEdge = Paint()
      ..color = AppColors.amber400.withValues(alpha: 0.85 * opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    for (final shard in _shards) {
      final travel = size.width * 0.46 * shard.distFactor * t;
      final gravityY = 18.0 * progress * progress;
      final pos = Offset(
        center.dx + math.cos(shard.angle) * travel,
        center.dy + math.sin(shard.angle) * travel + gravityY,
      );
      final s = 12.0 * shard.scale * (1.0 - 0.25 * progress);

      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(shard.angle + shard.rot * t);

      final shardPath = Path()
        ..moveTo(-s * 0.65, -s * 0.35)
        ..lineTo(s * 0.75, 0)
        ..lineTo(-s * 0.15, s * 0.65)
        ..lineTo(-s * 0.45, s * 0.15)
        ..close();

      canvas.drawPath(shardPath, shellFill);
      canvas.drawPath(shardPath, shellEdge);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _EggShellBurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
