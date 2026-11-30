import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/game_mechanics/shared/speed_challenge_timer.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';

/// Top arcade HUD combining [SpeedChallengeTimer], quest counter, combo streak,
/// and optional missed-word review vault trigger.
class MasteryComboBar extends StatelessWidget {
  final GlobalKey<SpeedChallengeTimerState>? timerKey;
  final int level;
  final int questIndex;
  final int totalQuests;
  final int streak;
  final int weakWordsCount;
  final Color primaryColor;
  final VoidCallback onTimeUp;
  final VoidCallback? onOpenVault;

  const MasteryComboBar({
    super.key,
    required this.timerKey,
    required this.level,
    required this.questIndex,
    required this.totalQuests,
    required this.streak,
    this.weakWordsCount = 0,
    required this.primaryColor,
    required this.onTimeUp,
    this.onOpenVault,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final hasFire = streak >= 2;

    Widget streakBadge = Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: hasFire
            ? AppColors.amber400.withValues(alpha: isDark ? 0.22 : 0.16)
            : (isDark ? AppColors.slate800 : AppColors.slate100),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: hasFire
              ? AppColors.amber500
              : (isDark ? AppColors.slate700 : AppColors.slate200),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            hasFire ? Icons.local_fire_department_rounded : Icons.bolt_rounded,
            size: 15.r,
            color: hasFire ? AppColors.amber500 : primaryColor,
          ),
          SizedBox(width: 4.w),
          Flexible(
            child: Text(
              streak > 0 ? '${streak}x Streak' : 'Level $level',
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: hasFire
                    ? (isDark ? AppColors.amber200 : AppColors.amber900)
                    : (isDark ? AppColors.slate200 : AppColors.slate800),
              ),
            ),
          ),
        ],
      ),
    );

    if (hasFire && !reduceMotion) {
      streakBadge = streakBadge
          .animate(key: ValueKey('streak_$streak'))
          .scale(
            begin: const Offset(1.12, 1.12),
            end: const Offset(1.0, 1.0),
            duration: 240.ms,
            curve: Curves.easeOutBack,
          );
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8.w,
                  runSpacing: 4.h,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Question ${questIndex + 1} of $totalQuests',
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.slate300 : AppColors.slate600,
                      ),
                    ),
                    if (weakWordsCount > 0 && onOpenVault != null)
                      ScaleButton(
                        debounceDuration: const Duration(milliseconds: 140),
                        onTap: onOpenVault,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.indigo500.withValues(
                              alpha: isDark ? 0.2 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(10.r),
                            border: Border.all(
                              color: AppColors.indigo500.withValues(
                                alpha: 0.45,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.bookmarks_rounded,
                                size: 13.r,
                                color: AppColors.indigo500,
                              ),
                              SizedBox(width: 4.w),
                              Text(
                                'Review ($weakWordsCount)',
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? AppColors.indigo400
                                      : AppColors.indigo600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Flexible(child: streakBadge),
            ],
          ),
          SizedBox(height: 8.h),
          SpeedChallengeTimer(
            key: timerKey,
            durationSeconds: 30,
            primaryColor: primaryColor,
            onTimeUp: onTimeUp,
          ),
        ],
      ),
    );
  }
}
