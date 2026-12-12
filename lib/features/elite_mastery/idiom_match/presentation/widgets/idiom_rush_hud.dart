import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/game_mechanics/shared/speed_challenge_timer.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';

/// Top Rush HUD displaying difficulty tier, live combo streak pill, and
/// depleting [SpeedChallengeTimer] bar.
class IdiomRushHud extends StatelessWidget {
  final GlobalKey<SpeedChallengeTimerState> timerKey;
  final int durationSeconds;
  final int comboStreak;
  final String? difficultyTier;
  final Color primaryColor;
  final VoidCallback onTimeUp;

  const IdiomRushHud({
    super.key,
    required this.timerKey,
    required this.durationSeconds,
    required this.comboStreak,
    required this.difficultyTier,
    required this.primaryColor,
    required this.onTimeUp,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final hasStreak = comboStreak >= 2;
    final tierLabel = (difficultyTier ?? 'Elite Rush').trim();

    Widget streakBadge = Container(
      key: const Key('idiom_rush_streak_pill'),
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: hasStreak
            ? AppColors.amber500.withValues(alpha: isDark ? 0.22 : 0.15)
            : (isDark ? AppColors.slate800 : AppColors.slate100),
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(
          color: hasStreak
              ? AppColors.amber500
              : (isDark ? AppColors.slate700 : AppColors.slate300),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            hasStreak
                ? Icons.local_fire_department_rounded
                : Icons.bolt_rounded,
            size: 14.sp,
            color: hasStreak
                ? (isDark ? AppColors.amber400 : AppColors.amber600)
                : (isDark ? AppColors.slate300 : AppColors.slate700),
          ),
          SizedBox(width: 4.w),
          Text(
            hasStreak ? '${comboStreak}x Streak' : 'Streak $comboStreak',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 11.5.sp,
              fontWeight: FontWeight.w800,
              color: hasStreak
                  ? (isDark ? AppColors.amber400 : AppColors.amber600)
                  : (isDark ? AppColors.slate200 : AppColors.slate800),
            ),
          ),
        ],
      ),
    );

    if (!reduceMotion && hasStreak) {
      streakBadge = streakBadge
          .animate(key: ValueKey('streak_$comboStreak'))
          .scale(
            begin: const Offset(0.92, 0.92),
            end: const Offset(1.0, 1.0),
            duration: VowlMotion.fast,
            curve: VowlMotion.bounceCurve,
          );
    }

    return RepaintBoundary(
      child: Container(
        key: const Key('idiom_rush_hud'),
        padding: EdgeInsets.all(12.r),
        decoration: BoxDecoration(
          color: isDark ? AppColors.slate900 : Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: primaryColor.withValues(alpha: isDark ? 0.32 : 0.24),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8.w,
              runSpacing: 6.h,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 5.h,
                  ),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Text(
                    tierLabel.toUpperCase(),
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 10.5.sp,
                      fontWeight: FontWeight.w800,
                      color: primaryColor,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
                streakBadge,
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
        ),
      ),
    );
  }
}
