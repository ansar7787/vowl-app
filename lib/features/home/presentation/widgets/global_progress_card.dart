import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/constants/app_constants.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/leaderboard/presentation/pages/leaderboard_screen.dart';

/// A precision telemetry card displaying macro curriculum mastery and global leaderboard rank.
///
/// Refactored to Concept 4 (The Apex Macro-Mastery Cockpit):
/// - Tactical route lockup with accessible typography.
/// - Prestige Leaderboard rank pill with clear navigation affordance.
/// - Authentic mathematical stage telemetry (100% real data, zero fake numbers).
/// - Pure solid brand indigo track (zero forbidden multi-color gradients).
/// - Responsive and resilient down to compact 320dp viewports.
class GlobalProgressCard extends StatelessWidget {
  /// Current authenticated [user] entity.
  final UserEntity user;

  /// Current global ranking position, or `null` if unranked.
  final int? globalRank;

  /// Creates a [GlobalProgressCard] for [user] with optional [globalRank].
  const GlobalProgressCard({super.key, required this.user, this.globalRank});

  /// Total available curriculum levels across all main game types.
  static const int totalLevels = AppConstants.totalCurriculumLevels;

  void _triggerHaptic() {
    try {
      di.sl<HapticService>().selection();
    } catch (_) {}
  }

  static int _getCurriculumStageNumber(int completed) {
    if (completed < 50) return 1;
    if (completed < 200) return 2;
    if (completed < 1000) return 3;
    return 4;
  }

  static String _getCurriculumStageName(BuildContext context, int completed) {
    if (completed < 50) {
      return context.tr('home.stage_foundation', fallback: 'Foundation');
    }
    if (completed < 200) {
      return context.tr('home.stage_intermediate', fallback: 'Intermediate');
    }
    if (completed < 1000) {
      return context.tr('home.stage_advanced', fallback: 'Advanced');
    }
    return context.tr('home.stage_mastery', fallback: 'Mastery');
  }

  static String _getMilestoneRemainingText(
    BuildContext context,
    int completed,
  ) {
    final nextTarget = completed < 50
        ? 50
        : (completed < 200 ? 200 : (completed < 1000 ? 1000 : totalLevels));
    final remaining = (nextTarget - completed).clamp(0, totalLevels);
    if (remaining == 0) {
      return context.tr(
        'home.curriculum_completed',
        fallback: 'Curriculum Mastered!',
      );
    }
    return context.tr(
      'home.remaining_to_stage_target',
      fallback: '$remaining to Next Target',
      args: [remaining.toString()],
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = context.isDark;
    final isMidnight = context.isMidnight;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final completed = user.totalLevelsCompleted;
    final progress = totalLevels > 0
        ? (completed / totalLevels).clamp(0.0, 1.0)
        : 0.0;
    final percentage = (progress * 100).toStringAsFixed(1);

    final title = context.tr(
      'home.curriculum_mastery_title',
      fallback: 'Curriculum Mastery',
    );
    final subtitle = context.tr(
      'home.curriculum_mastery_subtitle',
      fallback: 'Global Journey & Rank',
    );
    final rankText = globalRank != null ? '#$globalRank' : '—';
    final rankLabel = globalRank != null
        ? context.tr('home.rank_label', fallback: 'Rank')
        : context.tr('home.unranked', fallback: 'Unranked');
    final totalClearedText = context.tr(
      'home.total_levels_cleared',
      fallback: 'Total Levels Cleared',
    );

    Widget card = Semantics(
      button: true,
      label:
          '$title. $totalClearedText: $completed / $totalLevels ($percentage%). $rankLabel $rankText.',
      child: ScaleButton(
        onTap: () {
          _triggerHaptic();
          context.push(
            '${AppRouter.leaderboardRoute}?tab=global',
            extra: LeaderboardTimeframe.allTime,
          );
        },
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
          decoration: BoxDecoration(
            color: isMidnight
                ? AppColors.midnightSurface
                : (isDark ? const Color(0xFF131A29) : tokens.surface),
            borderRadius: BorderRadius.circular(22.r),
            border: Border.all(
              color: isMidnight
                  ? Colors.white.withValues(alpha: 0.14)
                  : (isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : tokens.border),
              width: 1.r,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row: Tactical Route Lockup + Prestige Rank Pill
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 38.r,
                    height: 38.r,
                    decoration: BoxDecoration(
                      color: AppColors.indigo500.withValues(
                        alpha: isDark ? 0.16 : 0.10,
                      ),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: indigoAccent.withValues(
                          alpha: isDark ? 0.32 : 0.22,
                        ),
                        width: 1.r,
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.alt_route_rounded,
                        color: indigoAccent,
                        size: 20.r,
                      ),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 14.5.sp,
                            fontWeight: FontWeight.w900,
                            color: tokens.textPrimary,
                            letterSpacing: -0.2,
                            height: 1.15,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w600,
                            color: tokens.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8.w),

                  // Prestige Leaderboard Rank Action Pill
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 9.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.indigo500.withValues(
                        alpha: isDark ? 0.14 : 0.09,
                      ),
                      borderRadius: BorderRadius.circular(100.r),
                      border: Border.all(
                        color: indigoAccent.withValues(
                          alpha: isDark ? 0.30 : 0.20,
                        ),
                        width: 1.r,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          rankText,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w900,
                            color: indigoAccent,
                            height: 1,
                          ),
                          maxLines: 1,
                        ),
                        SizedBox(width: 4.w),
                        Text(
                          rankLabel,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 10.5.sp,
                            fontWeight: FontWeight.w700,
                            color: tokens.textSecondary,
                            height: 1,
                          ),
                          maxLines: 1,
                        ),
                        SizedBox(width: 2.w),
                        Icon(
                          isRtl
                              ? Icons.chevron_left_rounded
                              : Icons.chevron_right_rounded,
                          size: 14.r,
                          color: indigoAccent,
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              SizedBox(height: 14.h),

              // Metric Row: Large Count + Percentage Badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '$completed',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 22.sp,
                            fontWeight: FontWeight.w900,
                            color: indigoAccent,
                            height: 1,
                          ),
                        ),
                        SizedBox(width: 4.w),
                        Flexible(
                          child: Text(
                            context.tr(
                              'home.levels_suffix',
                              fallback: '/ $totalLevels Levels',
                              args: [totalLevels.toString()],
                            ),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 11.5.sp,
                              fontWeight: FontWeight.w700,
                              color: tokens.textSecondary,
                              height: 1,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 6.w),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 7.w,
                      vertical: 3.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.indigo500.withValues(
                        alpha: isDark ? 0.16 : 0.10,
                      ),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      context.tr(
                        'home.percent_complete',
                        fallback: '$percentage% Cleared',
                        args: [percentage],
                      ),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w800,
                        color: indigoAccent,
                        height: 1.1,
                      ),
                      maxLines: 1,
                    ),
                  ),
                ],
              ),

              SizedBox(height: 10.h),

              // Solid Precision Progress Track (Zero Gradients)
              RepaintBoundary(
                child: Container(
                  height: 7.h,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : AppColors.slate200,
                    borderRadius: BorderRadius.circular(100.r),
                  ),
                  child: FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: completed == 0
                        ? 0.0
                        : progress.clamp(0.02, 1.0),
                    child: Container(
                      decoration: BoxDecoration(
                        color: indigoAccent,
                        borderRadius: BorderRadius.circular(100.r),
                      ),
                    ),
                  ),
                ),
              ),

              SizedBox(height: 10.h),

              // Milestone Sub-Footer
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8.w,
                  runSpacing: 4.h,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          size: 13.r,
                          color: indigoAccent,
                        ),
                        SizedBox(width: 4.w),
                        Flexible(
                          child: Text(
                            'Stage ${_getCurriculumStageNumber(completed)}: ${_getCurriculumStageName(context, completed)}',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w800,
                              color: indigoAccent,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      _getMilestoneRemainingText(context, completed),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                        color: tokens.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!VowlMotion.shouldReduceMotion(context)) {
      card = card.animate().fadeIn(duration: 400.ms).slideY(begin: 0.06);
    }

    return card;
  }
}
