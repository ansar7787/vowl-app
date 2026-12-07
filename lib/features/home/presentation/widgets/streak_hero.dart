import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/illustration_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/glass_tile.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:auto_size_text/auto_size_text.dart';

/// Hero banner widget featuring an animated flame icon and streak countdown timer.
class StreakHero extends StatelessWidget {
  /// Current authenticated [user] entity.
  final UserEntity user;

  /// Creates a [StreakHero] banner for [user].
  const StreakHero({super.key, required this.user});

  static String _getTimeRemaining(BuildContext context) {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final difference = tomorrow.difference(now);
    final hours = difference.inHours;
    final minutes = difference.inMinutes % 60;
    if (hours > 0) {
      return context.tr(
        'streak.time_remaining_hours',
        args: [hours.toString(), minutes.toString()],
        fallback: '${hours}h ${minutes}m left to keep your streak!',
      );
    }
    return context.tr(
      'streak.time_remaining_minutes',
      args: [minutes.toString()],
      fallback: '${minutes}m left to keep your streak!',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final streak = user.currentStreak;
    const color = IllustrationColors.warmOrange;
    final flameInk = isDark
        ? const Color(0xFFFB923C)
        : const Color(0xFFEA580C);
    final reduceMotion = VowlMotion.shouldReduceMotion(context);

    final hasPlayedToday = user.hasCompletedDailyGoal;

    final String statusText;
    if (streak >= 30) {
      statusText = context.tr(
        'streak.status_legendary',
        fallback: 'LEGENDARY STREAK!',
      );
    } else if (streak >= 14) {
      statusText = context.tr(
        'streak.status_unstoppable',
        fallback: 'UNSTOPPABLE!',
      );
    } else if (streak > 7) {
      statusText = context.tr(
        'streak.status_on_fire',
        fallback: "YOU'RE ON FIRE!",
      );
    } else if (streak > 3) {
      statusText = context.tr(
        'streak.status_building_momentum',
        fallback: 'BUILDING MOMENTUM!',
      );
    } else if (streak > 0) {
      statusText = context.tr(
        'streak.status_keep_going',
        fallback: 'KEEP GOING!',
      );
    } else {
      statusText = context.tr(
        'streak.status_start',
        fallback: 'START YOUR STREAK!',
      );
    }

    return Semantics(
      label: context.tr(
        'streak.hero_summary_label',
        args: [streak.toString()],
        fallback: '$streak day streak. $statusText',
      ),
      child: GlassTile(
        blur: 0,
        color: color,
        borderColor: color.withValues(alpha: isDark ? 0.35 : 0.28),
        padding: EdgeInsets.all(AppSpacing.cardSpacious),
        borderRadius: BorderRadius.circular(32.r),
        child: ExcludeSemantics(
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    () {
                      final glow = Container(
                        width: 100.r,
                        height: 100.r,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: color.withValues(alpha: 0.3),
                              blurRadius: 40,
                              spreadRadius: 8,
                            ),
                          ],
                        ),
                      );
                      return reduceMotion
                          ? glow
                          : glow
                                .animate()
                                .scale(
                                  begin: const Offset(0.5, 0.5),
                                  end: const Offset(1, 1),
                                  duration: 800.ms,
                                  curve: Curves.easeOutCubic,
                                )
                                .fadeIn(duration: 800.ms);
                    }(),
                    () {
                      final flame = Container(
                        padding: EdgeInsets.all(20.r),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [color, AppColors.red500],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                            width: 4,
                          ),
                        ),
                        child: Icon(
                          LucideIcons.flame,
                          color: Colors.white,
                          size: 40.r,
                        ),
                      );
                      return reduceMotion
                          ? flame
                          : flame.animate().scale(
                              begin: const Offset(0.5, 0.5),
                              end: const Offset(1, 1),
                              duration: 800.ms,
                              curve: Curves.easeOutCubic,
                            );
                    }(),
                  ],
                ),
                SizedBox(height: 24.h),
                Column(
                  children: [
                    () {
                      final count = Text(
                        '$streak',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 80.sp,
                          fontWeight: FontWeight.w900,
                          height: 1,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      );
                      return reduceMotion
                          ? count
                          : count.animate().scale(
                              duration: 600.ms,
                              curve: Curves.easeOutCubic,
                              delay: 200.ms,
                            );
                    }(),
                    SizedBox(height: 4.h),
                    () {
                      final label = Text(
                        context.tr(
                          'streak.day_streak_label',
                          fallback: 'DAY STREAK',
                        ),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w900,
                          color: isDark ? color : flameInk,
                          letterSpacing: 4,
                        ),
                      );
                      return reduceMotion
                          ? label
                          : label.animate().fadeIn(
                              duration: 600.ms,
                              delay: 400.ms,
                            );
                    }(),
                    SizedBox(height: 6.h),
                    () {
                      final status = AutoSizeText(
                        statusText,
                        maxLines: 1,
                        minFontSize: 9,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w800,
                          color: isDark ? color : AppColors.slate900,
                          letterSpacing: 1.5,
                        ),
                      );
                      return reduceMotion
                          ? status
                          : status.animate().fadeIn(
                              duration: 600.ms,
                              delay: 500.ms,
                            );
                    }(),
                  ],
                ),
                if (!hasPlayedToday && streak > 0) ...[
                  SizedBox(height: 14.h),
                  Builder(
                    builder: (context) {
                      Widget container = Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 6.h,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.amber.withValues(alpha: 0.1)
                              : AppColors.amber100,
                          borderRadius: BorderRadius.circular(16.r),
                          border: Border.all(
                            color: isDark
                                ? Colors.amber.withValues(alpha: 0.3)
                                : AppColors.amber500,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              LucideIcons.alertTriangle,
                              color: isDark ? Colors.amber : flameInk,
                              size: 14.r,
                            ),
                            SizedBox(width: 10.w),
                            Flexible(
                              child: StreamBuilder(
                                stream: Stream.periodic(
                                  const Duration(minutes: 1),
                                ),
                                builder: (context, snapshot) {
                                  return AutoSizeText(
                                    _getTimeRemaining(context),
                                    maxLines: 1,
                                    minFontSize: 8,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 11.sp,
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? Colors.amber
                                          : AppColors.slate900,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      );

                      if (!reduceMotion) {
                        container = container
                            .animate(onPlay: (c) => c.repeat(reverse: true))
                            .fadeIn()
                            .then()
                            .fade(begin: 1.0, end: 0.6, duration: 1500.ms);
                      }

                      return container;
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
