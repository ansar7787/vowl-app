import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/data/models/phased_quest_model.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/presentation/widgets/elite_rush_hud_parts.dart';

/// Pause-aware arcade speed bar + combo streak + CEFR badge for Mastery.
class MasterySpeedComboBar extends StatelessWidget {
  final AnimationController timerController;
  final Duration totalDuration;
  final int level;
  final String? difficultyTier;
  final double speedMultiplier;
  final int comboStreak;
  final bool isFastSolve;
  final int? bestTimeMs;
  final bool isNewBestTime;
  final bool isAnswered;
  final Color primaryColor;
  final bool isDark;

  const MasterySpeedComboBar({
    super.key,
    required this.timerController,
    required this.totalDuration,
    required this.level,
    this.difficultyTier,
    required this.speedMultiplier,
    required this.comboStreak,
    this.isFastSolve = false,
    this.bestTimeMs,
    this.isNewBestTime = false,
    required this.isAnswered,
    required this.primaryColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final cefr = PhasedQuest.getCefrForLevel(level);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8.w,
          runSpacing: 6.h,
          children: [
            Wrap(
              spacing: 6.w,
              runSpacing: 6.h,
              children: [
                _MetaPill(
                  label: 'CEFR $cefr',
                  color: primaryColor,
                  isDark: isDark,
                ),
                if (difficultyTier != null && difficultyTier!.isNotEmpty)
                  _MetaPill(
                    key: const Key('speed_spelling_difficulty_badge'),
                    label: difficultyTier!.toUpperCase(),
                    color: difficultyTier == 'Rare'
                        ? AppColors.rose500
                        : (difficultyTier == 'Advanced'
                              ? CategoryColors.eliteMastery
                              : AppColors.emerald500),
                    isDark: isDark,
                  ),
                if (speedMultiplier > 1.0)
                  _MetaPill(
                    label: '${speedMultiplier.toStringAsFixed(1)}x Pace',
                    color: CategoryColors.eliteMastery,
                    isDark: isDark,
                  ),
                if (bestTimeMs != null)
                  _MetaPill(
                    key: const Key('speed_spelling_best_time_pill'),
                    label: isNewBestTime
                        ? 'New Best ${(bestTimeMs! / 1000).toStringAsFixed(1)}s'
                        : 'Best ${(bestTimeMs! / 1000).toStringAsFixed(1)}s',
                    color: isNewBestTime ? AppColors.emerald500 : primaryColor,
                    isDark: isDark,
                  ),
              ],
            ),
            if (comboStreak > 0)
              Container(
                key: const Key('speed_spelling_combo_badge'),
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: CategoryColors.eliteMastery.withValues(
                    alpha: isDark ? 0.22 : 0.16,
                  ),
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(
                    color: CategoryColors.eliteMastery.withValues(alpha: 0.65),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.local_fire_department_rounded,
                      size: 14.sp,
                      color: isDark
                          ? CategoryColors.accessibleAccent(
                              CategoryColors.eliteMastery,
                              isDark: true,
                            )
                          : CategoryColors.eliteMasteryDark,
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      isFastSolve
                          ? '${comboStreak}x Streak · Fast'
                          : '${comboStreak}x Streak',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? CategoryColors.accessibleAccent(
                                CategoryColors.eliteMastery,
                                isDark: true,
                              )
                            : CategoryColors.eliteMasteryDark,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        if (!isAnswered) ...[
          SizedBox(height: 10.h),
          AnimatedBuilder(
            animation: timerController,
            builder: (context, _) {
              final remainingFraction = (1.0 - timerController.value).clamp(
                0.0,
                1.0,
              );
              final remainingSeconds =
                  (totalDuration.inMilliseconds * remainingFraction / 1000)
                      .ceil();
              final isUrgent =
                  remainingSeconds <= 3 || remainingFraction <= 0.25;
              final barColor = isUrgent
                  ? AppColors.gameIncorrect
                  : (remainingFraction < 0.45
                        ? CategoryColors.eliteMastery
                        : primaryColor);
              final timerInk = isUrgent
                  ? AppColors.gameIncorrect
                  : (isDark
                        ? CategoryColors.accessibleAccent(
                            CategoryColors.eliteMastery,
                            isDark: true,
                          )
                        : CategoryColors.eliteMasteryDark);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          context.tr(
                            'games.speed_bonus_caps',
                            fallback: 'SPEED BONUS',
                          ),
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.white70 : AppColors.slate600,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Text(
                        '${remainingSeconds}s',
                        key: const Key('speed_spelling_timer_text'),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
                          color: timerInk,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 5.h),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4.r),
                    child: LinearProgressIndicator(
                      value: remainingFraction,
                      backgroundColor: barColor.withValues(alpha: 0.14),
                      valueColor: AlwaysStoppedAnimation<Color>(barColor),
                      minHeight: 6.h,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}

class _MetaPill extends StatelessWidget {
  final String label;
  final Color color;
  final bool isDark;

  const _MetaPill({
    super.key,
    required this.label,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = isDark
        ? CategoryColors.accessibleAccent(color, isDark: true)
        : (color == AppColors.rose500
              ? AppColors.rose700
              : (color == AppColors.emerald500
                    ? AppColors.emerald600
                    : CategoryColors.eliteMasteryDark));

    return EliteMetaPill(
      label: label,
      backgroundColor: color.withValues(alpha: isDark ? 0.18 : 0.12),
      borderColor: color.withValues(alpha: 0.35),
      textColor: textColor,
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
      borderRadius: 8,
      softWrap: false,
      textStyle: TextStyle(
        fontFamily: 'Outfit',
        fontSize: 11.sp,
        fontWeight: FontWeight.w700,
        color: textColor,
        letterSpacing: 0.4,
      ),
    );
  }
}
