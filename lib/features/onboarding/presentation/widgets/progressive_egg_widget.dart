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

/// Stylized animated Vowl egg supporting progressive crack stages (`0..3`),
/// reactive wobble/eyes, and reduced-motion accessibility compliance.
class ProgressiveEggWidget extends StatelessWidget {
  /// Crack stage: `0` (pristine), `1` (33%), `2` (66%), `3` (100% golden glow).
  final int crackStage;

  /// Optional explicit width; defaults to a responsive size suitable for Hero stage.
  final double? width;

  /// Whether to shake the egg energetically (e.g. right before hatching).
  final bool isShaking;

  /// Whether cute curious eyes peek through when cracking begins.
  final bool showCuriousEyes;

  /// Optional tap handler.
  final VoidCallback? onTap;

  /// Semantics label for screen readers.
  final String? semanticsLabel;

  const ProgressiveEggWidget({
    super.key,
    this.crackStage = 0,
    this.width,
    this.isShaking = false,
    this.showCuriousEyes = true,
    this.onTap,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final maxAllowed = MediaQuery.of(context).size.width * 0.50;
    final eggW = (width ?? 180.r).clamp(72.0, maxAllowed);
    final eggH = eggW * (240 / 180);
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final clampedStage = crackStage.clamp(0, 3);

    Widget egg = Container(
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
          color: clampedStage >= 3
              ? AppColors.amber400.withValues(alpha: 0.75)
              : Colors.white.withValues(alpha: 0.42),
          width: clampedStage >= 3 ? 2.2 : 1.5,
        ),
        gradient: RadialGradient(
          center: const Alignment(-0.35, -0.35),
          radius: 0.85,
          colors: [
            Colors.white.withValues(alpha: 0.78),
            _EggPalette.shellLight.withValues(alpha: 0.45),
            _EggPalette.shellMid.withValues(alpha: 0.58),
          ],
          stops: const [0.0, 0.42, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: _EggPalette.shellShadow.withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: (clampedStage >= 2
                    ? AppColors.amber400
                    : _EggPalette.shellGlow)
                .withValues(alpha: clampedStage >= 3 ? 0.36 : 0.16),
            blurRadius: clampedStage >= 3 ? 24 : 12,
            spreadRadius: clampedStage >= 3 ? 2 : -2,
          ),
        ],
      ),
      child: Stack(
        children: [
          Center(
            child: showCuriousEyes && clampedStage >= 1
                ? _CuriousEggEyes(
                    size: eggW * 0.34,
                    isExcited: clampedStage >= 2,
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
                painter: EggCrackPainter(stage: clampedStage),
              ),
            ),
        ],
      ),
    );

    if (!reduceMotion) {
      var animatedEgg = egg
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .moveY(begin: -6, end: 6, duration: 2000.ms, curve: Curves.easeInOut);
      if (clampedStage == 0) {
        animatedEgg = animatedEgg.shimmer(
          color: Colors.white.withValues(alpha: 0.25),
          duration: 2400.ms,
        );
      }
      if (isShaking) {
        animatedEgg = animatedEgg.shake(hz: 10, duration: 1200.ms);
      }
      egg = animatedEgg;
    }

    if (onTap != null || semanticsLabel != null) {
      egg = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Semantics(
          label: semanticsLabel,
          button: onTap != null,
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
      height: isExcited ? eyeSize * 1.1 : eyeSize,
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
class EggCrackPainter extends CustomPainter {
  final int stage;

  const EggCrackPainter({this.stage = 3});

  @override
  void paint(Canvas canvas, Size size) {
    final isFinal = stage >= 3;
    final paint = Paint()
      ..color = isFinal ? const Color(0xFFFDE047) : AppColors.amber400
      ..strokeWidth = isFinal ? 3.4 : 2.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final glowPaint = Paint()
      ..color = AppColors.amber400.withValues(alpha: isFinal ? 0.55 : 0.35)
      ..strokeWidth = isFinal ? 7.5 : 5.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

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

    final activePaths = <Path>[
      if (stage >= 1) crack1,
      if (stage >= 2) crack2,
      if (stage >= 3) crack3,
    ];

    for (final p in activePaths) {
      canvas.drawPath(p, glowPaint);
      canvas.drawPath(p, paint);
    }
  }

  @override
  bool shouldRepaint(covariant EggCrackPainter oldDelegate) =>
      oldDelegate.stage != stage;
}
