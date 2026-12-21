import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:vowl/core/presentation/widgets/egg_shell_painters.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';

export 'egg_shell_painters.dart';

/// Unified 2027 Clean-White Swiss Matte Owl-Crest Porcelain Vowl egg.
///
/// Renders identical vector proportions, Owl expression, ceramic contour, and
/// engraved crown fissures across compact (`52dp` Level Check) and hero
/// (`96–170dp` Meet Buddy Hatching & Mastery Duel) surfaces, composited on an
/// isolated [RepaintBoundary] for smooth native 60/120Hz display refresh rates.
class ProgressiveEggWidget extends StatefulWidget {
  final int crackStage;
  final double? width;
  final bool isShaking;
  final bool showCuriousEyes;
  final VoidCallback? onTap;
  final String? semanticsLabel;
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
      duration: const Duration(milliseconds: 480),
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
      if (!_shakeController.isAnimating) _shakeController.repeat();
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
    final maxAllowed = MediaQuery.sizeOf(context).width * 0.50;
    final eggW = (widget.width ?? 140.0).clamp(44.0, maxAllowed);
    final eggH = eggW * 1.26;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final clampedStage = widget.crackStage.clamp(0, 3);
    final isDark = context.isDark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final isHatchShake = widget.isShaking && widget.dramaticHatch;

    // Paint cracks inside an inner AnimatedBuilder so GPU transforms can run at
    // 120fps without re-recording the shell bitmap when shakeController ticks.
    final eggBitmap = RepaintBoundary(
      child: AnimatedBuilder(
        animation: _crackController,
        builder: (context, _) {
          final crackT = Curves.easeOutCubic.transform(_crackController.value);
          return SizedBox(
            width: eggW,
            height: eggH,
            child: CustomPaint(
              painter: SwissEggShellPainter(
                isDark: isDark,
                isMidnight: isMidnight,
                stage: clampedStage,
                showCuriousEyes: widget.showCuriousEyes,
                isExcited: clampedStage >= 2 || isHatchShake,
                isHatchShake: isHatchShake,
              ),
              foregroundPainter: clampedStage >= 1
                  ? EggCrackPainter(
                      isDark: isDark,
                      isMidnight: isMidnight,
                      stage: clampedStage,
                      dramatic: widget.dramaticHatch,
                      latestStageProgress: (!widget.dramaticHatch || reduceMotion)
                          ? 1.0
                          : crackT,
                      hatchFractureProgress: isHatchShake
                          ? (reduceMotion ? 1.0 : crackT)
                          : 0.0,
                    )
                  : null,
            ),
          );
        },
      ),
    );

    Widget egg = AnimatedBuilder(
      animation: _shakeController,
      child: eggBitmap,
      builder: (context, child) {
        final shakeT = _shakeController.value;
        double dx = 0.0;
        double angle = 0.0;
        double scale = 1.0;
        if (isHatchShake && !reduceMotion) {
          dx = math.sin(shakeT * math.pi * 6) * 5.0;
          angle = math.sin(shakeT * math.pi * 4) * 0.08;
          scale = 1.0 + 0.04 * (0.5 - 0.5 * math.cos(shakeT * math.pi * 4));
        }
        return Transform.translate(
          offset: Offset(dx, 0),
          child: Transform.rotate(
            angle: angle,
            alignment: const Alignment(0, 0.4),
            child: Transform.scale(scale: scale, child: child),
          ),
        );
      },
    );

    if (!reduceMotion && !isHatchShake) {
      var animatedEgg = egg
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .moveY(begin: -3.5, end: 3.5, duration: 2200.ms, curve: Curves.easeInOut);
      if (!widget.dramaticHatch && widget.isShaking) {
        animatedEgg = animatedEgg.shake(hz: 8, duration: 600.ms);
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
