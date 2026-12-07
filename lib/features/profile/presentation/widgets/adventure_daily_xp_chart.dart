import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Bar chart widget visualizing daily experience point gains over the active week.
class AdventureDailyXpChart extends StatelessWidget {
  /// Map of ISO date strings (`yyyy-MM-dd`) to experience points earned on that date.
  final Map<String, int> history;

  /// Creates an [AdventureDailyXpChart] with [history].
  const AdventureDailyXpChart({super.key, required this.history});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final cardSurface = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final trackSurface = isMidnight
        ? Colors.black
        : (isDark ? AppColors.slate900 : AppColors.slate100);
    final todayColor = isDark ? AppColors.indigo400 : AppColors.indigo600;

    final now = DateTime.now();
    final startOfWeek = DateTime(
      now.year,
      now.month,
      now.day - (now.weekday - 1),
    );

    int maxXP = 100;
    final last7DaysXP = List.generate(7, (index) {
      final date = DateTime(
        startOfWeek.year,
        startOfWeek.month,
        startOfWeek.day + index,
      );
      final dateKey = DateFormat('yyyy-MM-dd').format(date);
      final xp = history[dateKey] ?? 0;
      if (xp > maxXP) maxXP = xp;
      return xp;
    });

    final weeklyTotal = last7DaysXP.fold(0, (total, xp) => total + xp);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Section header with weekly total ──
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.tr(
                  'adventure.daily_xp_history',
                  fallback: 'DAILY XP HISTORY',
                ),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w900,
                  color: tokens.textSecondary,
                  letterSpacing: 1.5,
                ),
              ),
              if (weeklyTotal > 0)
                Text(
                  '${NumberFormat('#,###').format(weeklyTotal)} XP',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w800,
                    color: todayColor,
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: 14.h),

        // ── Chart or empty state ──
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          child: Container(
            padding: EdgeInsets.all(20.r),
            decoration: BoxDecoration(
              color: cardSurface,
              borderRadius: BorderRadius.circular(24.r),
              border: Border.all(
                color: isMidnight
                    ? Colors.white.withValues(alpha: 0.12)
                    : tokens.borderSubtle,
              ),
            ),
            child: weeklyTotal == 0
                ? Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 16.r),
                      child: Text(
                        context.tr(
                          'adventure.chart_empty',
                          fallback: 'Complete a quest to start tracking!',
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(7, (index) {
                      final xp = last7DaysXP[index];
                      final heightFactor = (xp / maxXP).clamp(0.08, 1.0);
                      final barDate = DateTime(
                        startOfWeek.year,
                        startOfWeek.month,
                        startOfWeek.day + index,
                      );
                      final isToday =
                          barDate.year == now.year &&
                          barDate.month == now.month &&
                          barDate.day == now.day;
                      final dayLabel = DateFormat.E(
                        Localizations.localeOf(context).toString(),
                      ).format(barDate);

                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 3.w),
                          child: Semantics(
                            label:
                                '$dayLabel: $xp XP${isToday ? ', ${context.tr('adventure.today', fallback: 'today')}' : ''}',
                            child: Column(
                              children: [
                                SizedBox(
                                  height: 16.r,
                                  child: xp > 0
                                      ? FittedBox(
                                          child: Text(
                                            '$xp',
                                            style: TextStyle(
                                              fontFamily: 'Outfit',
                                              fontSize: 9.5.sp,
                                              fontWeight: FontWeight.w800,
                                              color: isToday
                                                  ? todayColor
                                                  : tokens.textSecondary,
                                            ),
                                          ),
                                        )
                                      : const SizedBox.shrink(),
                                ),
                                SizedBox(height: 4.r),
                                Container(
                                  height: 82.r,
                                  width: double.infinity,
                                  constraints: BoxConstraints(maxWidth: 34.r),
                                  decoration: BoxDecoration(
                                    color: trackSurface,
                                    borderRadius: BorderRadius.circular(10.r),
                                  ),
                                  alignment: Alignment.bottomCenter,
                                  child: xp > 0
                                      ? FractionallySizedBox(
                                          heightFactor: heightFactor,
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: isToday
                                                  ? (isDark
                                                        ? AppColors.indigo500
                                                        : AppColors.indigo600)
                                                  : AppColors.indigo500
                                                        .withValues(
                                                          alpha: isDark
                                                              ? 0.55
                                                              : 0.45,
                                                        ),
                                              borderRadius:
                                                  BorderRadius.circular(10.r),
                                            ),
                                          ),
                                        )
                                      : null,
                                ),
                                SizedBox(height: 8.r),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    dayLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 10.sp,
                                      fontWeight: isToday
                                          ? FontWeight.w900
                                          : FontWeight.w700,
                                      color: isToday
                                          ? todayColor
                                          : tokens.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
          ),
        ),
      ],
    );
  }
}
