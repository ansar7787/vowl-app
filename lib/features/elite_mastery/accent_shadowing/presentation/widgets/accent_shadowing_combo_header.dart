import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/game_mechanics/shared/speed_challenge_timer.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Mastery top bar uniting [SpeedChallengeTimer], CEFR/pace tier badge,
/// and a live combo streak flame badge (`2x`, `3x`).
class AccentShadowingComboHeader extends StatelessWidget {
  final GlobalKey<SpeedChallengeTimerState> timerKey;
  final int durationSeconds;
  final int comboCount;
  final String tierLabel;
  final Color primaryColor;
  final bool isDark;
  final VoidCallback onTimeUp;

  const AccentShadowingComboHeader({
    super.key,
    required this.timerKey,
    required this.durationSeconds,
    required this.comboCount,
    required this.tierLabel,
    required this.primaryColor,
    required this.isDark,
    required this.onTimeUp,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final showCombo = comboCount >= 2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8.w,
          runSpacing: 6.h,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: isDark ? 0.18 : 0.10),
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(color: primaryColor.withValues(alpha: 0.35)),
              ),
              child: Text(
                tierLabel.isNotEmpty ? tierLabel : 'Timed Challenge',
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : AppColors.slate900,
                ),
              ),
            ),
            if (showCombo) _buildComboPill(reduceMotion),
          ],
        ),
        SizedBox(height: 10.h),
        SpeedChallengeTimer(
          key: timerKey,
          durationSeconds: durationSeconds,
          primaryColor: primaryColor,
          onTimeUp: onTimeUp,
        ),
      ],
    );
  }

  Widget _buildComboPill(bool reduceMotion) {
    final pillColor = isDark
        ? AppColors.amber400
        : CategoryColors.eliteMasteryDark;
    final pill = Container(
      key: const Key('mastery_combo_badge'),
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: CategoryColors.eliteMastery.withValues(
          alpha: isDark ? 0.22 : 0.14,
        ),
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(
          color: CategoryColors.eliteMastery.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_fire_department_rounded,
            size: 15.sp,
            color: pillColor,
          ),
          SizedBox(width: 4.w),
          Flexible(
            child: Text(
              '$comboCount in a row',
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: pillColor,
              ),
            ),
          ),
        ],
      ),
    );

    if (reduceMotion) return pill;
    return pill
        .animate(key: ValueKey(comboCount))
        .scale(
          begin: const Offset(0.9, 0.9),
          end: const Offset(1.0, 1.0),
          duration: 200.ms,
        );
  }
}

/// Compact contextual pill used inside the Mastery stage header.
class ShadowingInfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool isDark;

  const ShadowingInfoPill({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14.sp, color: color),
          SizedBox(width: 5.w),
          Flexible(
            child: Text(
              label,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : AppColors.slate800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Draws the animated 0–100% live radial fluency ring.
class FluencyArcPainter extends CustomPainter {
  final double progress;
  final Color activeColor;
  final Color trackColor;

  FluencyArcPainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 6;
    const strokeWidth = 8.0;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final activePaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        activePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant FluencyArcPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.trackColor != trackColor;
  }
}

/// Speaker trigger tile placed next to the radial Fluency Ring in Mastery.
class NativeCueListenButton extends StatelessWidget {
  final bool isPlayingAudio;
  final bool isDark;
  final Color primaryColor;
  final Color goldInk;
  final VoidCallback onListenTap;

  const NativeCueListenButton({
    super.key,
    required this.isPlayingAudio,
    required this.isDark,
    required this.primaryColor,
    required this.goldInk,
    required this.onListenTap,
  });

  @override
  Widget build(BuildContext context) {
    return ScaleButton(
      key: const Key('accent_shadowing_listen_button'),
      onTap: onListenTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: isPlayingAudio
                ? primaryColor
                : primaryColor.withValues(alpha: isDark ? 0.18 : 0.10),
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(color: primaryColor.withValues(alpha: 0.4)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.volume_up_rounded,
                color: isPlayingAudio ? Colors.white : goldInk,
                size: 24.r,
              ),
              SizedBox(height: 4.h),
              Text(
                context.tr(
                  'games.accent_shadowing_native_cue',
                  fallback: 'Listen',
                ),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: isPlayingAudio
                      ? Colors.white
                      : (isDark ? Colors.white : AppColors.slate900),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact step indicator dot used alongside the Practice tempo sweep bar.
class PassStepDot extends StatelessWidget {
  final bool active;
  final bool done;
  final Color color;
  final String label;

  const PassStepDot({
    super.key,
    required this.active,
    required this.done,
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final secondaryInk = ElitePhaseHelper.secondaryInk(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          done
              ? Icons.check_circle_rounded
              : (active ? Icons.circle : Icons.circle_outlined),
          size: 12.sp,
          color: active ? color : secondaryInk,
        ),
        SizedBox(width: 4.w),
        Flexible(
          child: Text(
            label,
            softWrap: true,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              color: active ? color : secondaryInk,
            ),
          ),
        ),
      ],
    );
  }
}
