import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/game_mechanics/shared/speed_challenge_timer.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_surface_style.dart';
import 'package:vowl/features/elite_mastery/presentation/widgets/elite_rush_hud_parts.dart';

/// Top Rush HUD displaying category topic tag, solve speed / PB / streak pills,
/// and depleting [SpeedChallengeTimer] bar.
class IdiomRushHud extends StatelessWidget {
  final GlobalKey<SpeedChallengeTimerState> timerKey;
  final int durationSeconds;
  final int comboStreak;
  final int? lastSolveMs;
  final bool isFastSolve;
  final int? bestSolveMs;
  final String? difficultyTier;
  final Color primaryColor;
  final VoidCallback onTimeUp;

  const IdiomRushHud({
    super.key,
    required this.timerKey,
    required this.durationSeconds,
    required this.comboStreak,
    this.lastSolveMs,
    this.isFastSolve = false,
    this.bestSolveMs,
    required this.difficultyTier,
    required this.primaryColor,
    required this.onTimeUp,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final catAccent = IdiomSurfaceStyle.categoryAccent(context);
    final catTextInk = IdiomSurfaceStyle.categoryTextInk(context);
    final hasStreak = comboStreak >= 2;
    final tierLabel = (difficultyTier ?? 'Everyday idioms').trim();

    final Widget streakBadge = EliteComboStreakBadge(
      key: const Key('idiom_rush_streak_pill'),
      streak: comboStreak,
      icon: hasStreak
          ? Icons.local_fire_department_rounded
          : Icons.bolt_rounded,
      label: hasStreak
          ? '${comboStreak}x streak'
          : (comboStreak == 1
                ? '1x streak'
                : context.tr(
                    'games.idiom_match_fast_target',
                    fallback: 'Fast < 8s',
                  )),
      backgroundColor: hasStreak
          ? catAccent.withValues(alpha: isDark ? 0.2 : 0.14)
          : (isDark ? AppColors.slate800 : AppColors.slate100),
      borderColor: hasStreak
          ? catAccent
          : (isDark ? AppColors.slate700 : AppColors.slate300),
      foregroundColor: hasStreak
          ? catTextInk
          : (isDark ? AppColors.slate200 : AppColors.slate700),
      animateOnChange: hasStreak,
      animationDuration: VowlMotion.fast,
      beginScale: const Offset(0.92, 0.92),
      animationCurve: VowlMotion.bounceCurve,
    );

    return RepaintBoundary(
      child: Container(
        key: const Key('idiom_rush_hud'),
        padding: EdgeInsets.all(14.r),
        decoration: IdiomSurfaceStyle.flatCard(
          context,
          borderColor: catAccent.withValues(alpha: isDark ? 0.35 : 0.3),
          radius: 16,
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
                    color: catAccent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Text(
                    tierLabel,
                    softWrap: true,
                    style: IdiomSurfaceStyle.eyebrowStyle(catTextInk),
                  ),
                ),
                Wrap(
                  spacing: 6.w,
                  runSpacing: 6.h,
                  children: [
                    if (lastSolveMs != null && isFastSolve)
                      EliteMetaPill(
                        key: const Key('idiom_rush_speed_badge'),
                        icon: Icons.flash_on_rounded,
                        label:
                            'Fast! ${(lastSolveMs! / 1000).toStringAsFixed(1)}s',
                        backgroundColor: AppColors.emerald500.withValues(
                          alpha: isDark ? 0.2 : 0.12,
                        ),
                        borderColor: AppColors.emerald500,
                        textColor: isDark
                            ? AppColors.emerald400
                            : AppColors.emerald600,
                      )
                    else if (bestSolveMs != null)
                      EliteMetaPill(
                        key: const Key('idiom_rush_pb_pill'),
                        icon: Icons.timer_outlined,
                        label:
                            '${context.tr('games.idiom_match_best_time', fallback: 'Best')} ${(bestSolveMs! / 1000).toStringAsFixed(1)}s',
                        backgroundColor: catAccent.withValues(alpha: 0.12),
                        borderColor: catAccent.withValues(alpha: 0.4),
                        textColor: catTextInk,
                      ),
                    streakBadge,
                  ],
                ),
              ],
            ),
            SizedBox(height: 10.h),
            SpeedChallengeTimer(
              key: timerKey,
              durationSeconds: durationSeconds,
              primaryColor: catAccent,
              onTimeUp: onTimeUp,
            ),
          ],
        ),
      ),
    );
  }
}
