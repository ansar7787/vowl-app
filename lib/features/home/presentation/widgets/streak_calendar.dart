import 'package:vowl/core/theme/illustration_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/glass_tile.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';

class _LocalPalette {
  _LocalPalette._();
  static const Color color38bdf8 = Color(0xFF38BDF8);
}

/// Monthly activity heatmap calendar visualizing completed learning days and freezes.
class StreakCalendar extends StatelessWidget {
  /// Current authenticated [user] entity.
  final UserEntity user;

  /// Creates a [StreakCalendar] for [user].
  const StreakCalendar({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final content = GlassTile(
      blur: 0,
      padding: EdgeInsets.all(20.r),
      borderRadius: BorderRadius.circular(24.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(6.r),
                decoration: BoxDecoration(
                  color: (isDark ? Colors.blueAccent : Colors.blue).withValues(
                    alpha: 0.1,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  LucideIcons.calendarDays,
                  size: 14.r,
                  color: isDark ? Colors.blueAccent : const Color(0xFF0284C7),
                ),
              ),
              SizedBox(width: 10.w),
              Flexible(
                child: AutoSizeText(
                  context.tr('streak.this_week', fallback: 'THIS WEEK'),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w900,
                    color: isDark ? AppColors.slate300 : AppColors.slate700,
                    letterSpacing: 1.5,
                  ),
                  maxLines: 1,
                  minFontSize: 6,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Spacer(),
              if (user.level >= 50)
                Tooltip(
                  message: context.tr(
                    'streak.protection_tooltip',
                    fallback:
                        'XP Level 50 Mastery: Permanent Streak Protection Active',
                  ),
                  child: () {
                    final badge = Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.emerald500.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: AppColors.emerald500.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.security_rounded,
                            color: isDark
                                ? AppColors.emerald400
                                : AppColors.emerald600,
                            size: 12.r,
                          ),
                          SizedBox(width: 4.w),
                          AutoSizeText(
                            context.tr(
                              'streak.protected_badge',
                              fallback: 'PROTECTED',
                            ),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 9.sp,
                              fontWeight: FontWeight.w900,
                              color: isDark
                                  ? AppColors.emerald400
                                  : const Color(0xFF047857),
                              letterSpacing: 0.5,
                            ),
                            maxLines: 1,
                            minFontSize: 5,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    );
                    return reduceMotion
                        ? badge
                        : badge.animate().shimmer(
                            duration: 2000.ms,
                            delay: 1000.ms,
                          );
                  }(),
                ),
            ],
          ),
          SizedBox(height: 12.h),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              context.tr(
                'streak.heatmap_description',
                fallback:
                    'Complete a quest and earn XP to light your daily flame.',
              ),
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.sp,
                fontWeight: FontWeight.w500,
                color: isDark ? Colors.white60 : AppColors.slate600,
              ),
            ),
          ),
          SizedBox(height: 12.h),
          _buildModernCalendar(context),
        ],
      ),
    );

    if (!reduceMotion) {
      return content.animate().fadeIn(delay: 200.ms).slideX(begin: 0.05);
    }
    return content;
  }

  /// Determines whether [day] falls within the user's current streak window.
  static bool computeIsStreakDay({
    required DateTime day,
    required DateTime now,
    required DateTime? lastLoginDate,
    required int currentStreak,
  }) {
    final nowAtMidnight = DateTime(now.year, now.month, now.day);
    final dayAtMidnight = DateTime(day.year, day.month, day.day);
    final daysAgo = nowAtMidnight.difference(dayAtMidnight).inDays;
    if (daysAgo < 0) return false;

    final isSameLoginDay =
        lastLoginDate != null &&
        lastLoginDate.day == now.day &&
        lastLoginDate.month == now.month &&
        lastLoginDate.year == now.year;

    if (isSameLoginDay) {
      return daysAgo < currentStreak;
    } else {
      return daysAgo > 0 && daysAgo <= currentStreak;
    }
  }

  Widget _buildModernCalendar(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final locale = Localizations.localeOf(context).toString();
    final now = DateTime.now();
    final history = user.dailyXpHistory;

    // Calculate start: align to Monday of the current week at local midnight
    final nowAtMidnight = DateTime(now.year, now.month, now.day);
    final todayWeekday = nowAtMidnight.weekday; // 1=Mon, 7=Sun
    final startDate = DateTime(
      nowAtMidnight.year,
      nowAtMidnight.month,
      nowAtMidnight.day - (todayWeekday - 1),
    );

    // Day name headers
    final dayHeaders = List.generate(7, (i) {
      final d = DateTime(startDate.year, startDate.month, startDate.day + i);
      return DateFormat('E', locale).format(d);
    });

    return Column(
      children: [
        // Day name headers
        Row(
          children: dayHeaders.map((name) {
            return Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    name.toUpperCase(),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppColors.slate400 : AppColors.slate600,
                      letterSpacing: 1.0,
                    ),
                    maxLines: 1,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        SizedBox(height: 12.h),
        // 1 row of 7 days
        Row(
          children: List.generate(7, (dayOfWeek) {
            final day = DateTime(
              startDate.year,
              startDate.month,
              startDate.day + dayOfWeek,
            );
            final dateKey = DateFormat('yyyy-MM-dd').format(day);
            final xp = history[dateKey] ?? 0;
            final isToday =
                day.day == nowAtMidnight.day &&
                day.month == nowAtMidnight.month &&
                day.year == nowAtMidnight.year;
            final isFuture = day.isAfter(nowAtMidnight);

            final isStreakDay = computeIsStreakDay(
              day: day,
              now: now,
              lastLoginDate: user.lastLoginDate,
              currentStreak: user.currentStreak,
            );

            final bool isPlayed = isToday ? xp > 0 : (xp > 0 || isStreakDay);
            final bool isFrozen = xp == 0 && isStreakDay && !isToday;

            final dayLabel = isFuture
                ? context.tr('streak.day_upcoming', fallback: 'Upcoming')
                : (isFrozen
                      ? context.tr(
                          'streak.day_frozen',
                          fallback: 'Streak freeze used',
                        )
                      : (isPlayed
                            ? context.tr(
                                'streak.day_completed',
                                fallback: 'Completed',
                              )
                            : (isToday
                                  ? context.tr(
                                      'streak.day_today_pending',
                                      fallback: "Today, not played yet",
                                    )
                                  : context.tr(
                                      'streak.day_missed',
                                      fallback: 'Missed',
                                    ))));

            return Expanded(
              child: Semantics(
                label:
                    '${DateFormat('EEEE, MMMM d', locale).format(day)}: $dayLabel',
                child: ExcludeSemantics(
                  child: _buildGridCell(
                    context,
                    isPlayed,
                    isToday,
                    isFuture,
                    xp,
                    isFrozen,
                    day.day,
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildGridCell(
    BuildContext context,
    bool isPlayed,
    bool isToday,
    bool isFuture,
    int xp,
    bool isFrozen,
    int dayNumber,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Gradient? dayGradient;
    if (!isFuture && isPlayed) {
      dayGradient = isFrozen
          ? const LinearGradient(
              colors: [
                _LocalPalette.color38bdf8,
                IllustrationColors.brightBlue,
              ],
            )
          : const LinearGradient(
              colors: [Color(0xFFFB923C), Color(0xFFEA580C)],
            );
    }

    return Column(
      children: [
        Container(
          width: 36.r,
          height: 36.r,
          decoration: BoxDecoration(
            gradient: dayGradient,
            color: isFuture
                ? (isDark
                      ? Colors.white.withValues(alpha: 0.03)
                      : AppColors.slate100)
                : (!isPlayed
                      ? (isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : AppColors.slate200)
                      : null),
            shape: BoxShape.circle,
            border: (isToday && !isFuture)
                ? Border.all(color: Colors.blueAccent, width: 2)
                : null,
            boxShadow: (!isFuture && isPlayed)
                ? [
                    BoxShadow(
                      color: isFrozen
                          ? _LocalPalette.color38bdf8.withValues(alpha: 0.25)
                          : IllustrationColors.warmOrange.withValues(
                              alpha: 0.35,
                            ),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: isFuture
                ? null
                : (isPlayed
                      ? Icon(
                          isFrozen ? LucideIcons.snowflake : LucideIcons.flame,
                          color: Colors.white,
                          size: isFrozen ? 14.r : 16.r,
                        )
                      : (isToday
                            ? (VowlMotion.shouldReduceMotion(context)
                                  ? Icon(
                                      LucideIcons.circle,
                                      color: Colors.blueAccent,
                                      size: 8.r,
                                    )
                                  : Icon(
                                      LucideIcons.circle,
                                      color: Colors.blueAccent,
                                      size: 8.r,
                                    ).animate().scale(
                                      begin: const Offset(0.5, 0.5),
                                      end: const Offset(1, 1),
                                      duration: 800.ms,
                                      curve: Curves.easeOutCubic,
                                    ))
                            : null)),
          ),
        ),
        SizedBox(height: 4.h),
        Text(
          '$dayNumber',
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 9.sp,
            fontWeight: isToday ? FontWeight.w900 : FontWeight.w600,
            color: isToday
                ? (isDark
                      ? const Color(0xFF60A5FA)
                      : const Color(0xFF1D4ED8))
                : (isFuture
                      ? (isDark ? AppColors.slate400 : AppColors.slate500)
                      : (isDark ? AppColors.slate200 : AppColors.slate800)),
          ),
          maxLines: 1,
        ),
      ],
    );
  }
}
