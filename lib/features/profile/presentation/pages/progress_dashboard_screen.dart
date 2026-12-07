import 'dart:math' as math;
import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:vowl/core/data/constants/curriculum_manifest.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Resolves a WCAG AA button/tile fill (`>= 4.5:1` with `Colors.white`).
Color _accessibleBadgeFill(Color base) {
  final hsl = HSLColor.fromColor(base);
  var current = base;
  var lightness = hsl.lightness;
  while ((1.05 / (current.computeLuminance() + 0.05)) < 4.5 &&
      lightness > 0.14) {
    lightness = (lightness - 0.05).clamp(0.14, 1.0);
    current = hsl
        .withSaturation((hsl.saturation + 0.06).clamp(0.0, 1.0))
        .withLightness(lightness)
        .toColor();
  }
  return current;
}

/// Comprehensive curriculum progress dashboard screen showing skill mastery and stats.
class ProgressDashboardScreen extends StatelessWidget {
  /// Creates a [ProgressDashboardScreen].
  const ProgressDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          final user = state.user;
          if (user == null) {
            return const Center(child: CircularProgressIndicator());
          }

          return Stack(
            children: [
              const MeshGradientBackground(showLetters: false),
              SafeArea(
                child: Column(
                  children: [
                    _buildHeader(context, isDark, isMidnight),
                    Expanded(
                      child: RefreshIndicator(
                        color: AppColors.indigo500,
                        onRefresh: () async {
                          context.read<AuthBloc>().add(const AuthRefreshUser());
                          await Future<void>.delayed(
                            const Duration(milliseconds: 350),
                          );
                        },
                        child: SingleChildScrollView(
                          padding: EdgeInsets.symmetric(horizontal: 20.w),
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(height: 12.h),
                              // Section 1: Weekly XP Trend
                              _WeeklyXpChart(
                                user: user,
                                isDark: isDark,
                                isMidnight: isMidnight,
                              ),
                              SizedBox(height: 20.h),
                              // Section 2: Cross-Category Mastery
                              _CategoryMasteryOverview(
                                user: user,
                                isDark: isDark,
                                isMidnight: isMidnight,
                              ),
                              SizedBox(height: 20.h),
                              // Section 3: Continue Learning
                              _ContinueLearningSection(
                                user: user,
                                isDark: isDark,
                                isMidnight: isMidnight,
                              ),
                              SizedBox(height: 40.h),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isDark, bool isMidnight) {
    final tokens = context.tokens;
    final buttonSurface = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);

    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 12.h),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: context.tr('common.back', fallback: 'Back'),
            child: ScaleButton(
              onTap: () =>
                  context.canPop() ? context.pop() : context.go('/home'),
              child: Container(
                width: 40.r,
                height: 40.r,
                decoration: BoxDecoration(
                  color: buttonSurface,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(color: tokens.borderSubtle),
                ),
                child: Icon(
                  Icons.arrow_back_rounded,
                  size: 20.r,
                  color: tokens.textPrimary,
                ),
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              context.tr(
                'profile.learning_report',
                fallback: 'Learning Report',
              ),
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 22.sp,
                fontWeight: FontWeight.w900,
                color: tokens.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// Section 1: Weekly XP Bar Chart
// =============================================================================

class _WeeklyXpChart extends StatelessWidget {
  final UserEntity user;
  final bool isDark;
  final bool isMidnight;

  const _WeeklyXpChart({
    required this.user,
    required this.isDark,
    required this.isMidnight,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final locale = Localizations.localeOf(context).toString();
    final now = DateTime.now();
    final history = user.dailyXpHistory;

    // Build 7-day data (calendar-day safe across DST)
    final days = List.generate(7, (i) {
      final day = DateTime(now.year, now.month, now.day - (6 - i));
      final key = DateFormat('yyyy-MM-dd').format(day);
      return _DayXp(
        day: day,
        xp: history[key] ?? 0,
        label: DateFormat('E', locale).format(day),
        isToday: i == 6,
      );
    });

    final maxXp = days.map((d) => d.xp).reduce(math.max);
    final totalXp = days.fold<int>(0, (sum, d) => sum + d.xp);
    final activeDays = days.where((d) => d.xp > 0).length;

    final cardSurface = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final trackColor = isMidnight
        ? Colors.black
        : (isDark ? AppColors.slate900 : AppColors.slate100);
    final todayColor = isDark ? AppColors.indigo400 : AppColors.indigo600;

    final card = Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(7.r),
                decoration: BoxDecoration(
                  color: AppColors.indigo500.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.insights_rounded,
                  size: 15.r,
                  color: todayColor,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: AutoSizeText(
                  context.tr(
                    'report.weekly_xp_trend',
                    fallback: 'WEEKLY XP TREND',
                  ),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.5.sp,
                    fontWeight: FontWeight.w900,
                    color: tokens.textSecondary,
                    letterSpacing: 1.4,
                  ),
                  maxLines: 1,
                  minFontSize: 8,
                ),
              ),
              SizedBox(width: 8.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: AppColors.emerald500.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: AutoSizeText(
                  '$totalXp XP',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.5.sp,
                    fontWeight: FontWeight.w900,
                    color: isDark
                        ? AppColors.emerald400
                        : const Color(0xFF047857),
                  ),
                  maxLines: 1,
                  minFontSize: 8,
                ),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            context.tr(
              'report.weekly_xp_description',
              fallback: '$activeDays of 7 days active this week.',
              args: [activeDays.toString()],
            ),
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.5.sp,
              fontWeight: FontWeight.w500,
              color: tokens.textSecondary,
            ),
          ),
          SizedBox(height: 18.h),
          // Bar Chart
          SizedBox(
            height: 128.h,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: days.map((day) {
                final fraction = maxXp > 0
                    ? (day.xp / maxXp).clamp(0.0, 1.0)
                    : 0.0;
                final heightFactor = day.xp > 0
                    ? fraction.clamp(0.14, 1.0)
                    : 0.08;

                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4.w),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        SizedBox(
                          height: 16.h,
                          child: day.xp > 0
                              ? FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '${day.xp}',
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 10.sp,
                                      fontWeight: FontWeight.w800,
                                      color: day.isToday
                                          ? todayColor
                                          : tokens.textSecondary,
                                    ),
                                  ),
                                )
                              : null,
                        ),
                        SizedBox(height: 4.h),
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: FractionallySizedBox(
                              heightFactor: heightFactor,
                              widthFactor: 1.0,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: day.xp > 0
                                      ? (day.isToday
                                            ? (isDark
                                                  ? AppColors.indigo500
                                                  : AppColors.indigo600)
                                            : AppColors.indigo500.withValues(
                                                alpha: isDark ? 0.55 : 0.45,
                                              ))
                                      : trackColor,
                                  borderRadius: BorderRadius.circular(7.r),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 6.h),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            day.label,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 10.5.sp,
                              fontWeight: day.isToday
                                  ? FontWeight.w900
                                  : FontWeight.w600,
                              color: day.isToday
                                  ? todayColor
                                  : tokens.textSecondary,
                            ),
                            maxLines: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
    if (VowlMotion.shouldReduceMotion(context)) return card;
    return card.animate().fadeIn(delay: 100.ms).slideY(begin: 0.05);
  }
}

class _DayXp {
  final DateTime day;
  final int xp;
  final String label;
  final bool isToday;
  const _DayXp({
    required this.day,
    required this.xp,
    required this.label,
    required this.isToday,
  });
}

// =============================================================================
// Section 2: Cross-Category Mastery Overview
// =============================================================================

class _CategoryMasteryOverview extends StatelessWidget {
  final UserEntity user;
  final bool isDark;
  final bool isMidnight;

  const _CategoryMasteryOverview({
    required this.user,
    required this.isDark,
    required this.isMidnight,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final categories = QuestType.values.toList();

    int totalCleared = 0;
    int totalMax = 0;
    final categoryData = <_CategoryProgress>[];

    for (final cat in categories) {
      int cleared = 0;
      for (final subtype in cat.subtypes) {
        cleared += user.completedLevels[subtype.name]?.length ?? 0;
      }
      final max = user.getMaxCategoryLevels(cat);
      totalCleared += cleared;
      totalMax += max;
      final progress = max > 0 ? (cleared / max).clamp(0.0, 1.0) : 0.0;
      final baseColor = LevelThemeHelper.getCategoryBaseColor(cat.name);
      categoryData.add(
        _CategoryProgress(
          type: cat,
          cleared: cleared,
          max: max,
          progress: progress,
          color: CategoryColors.accessibleAccent(baseColor, isDark: isDark),
          icon: LevelThemeHelper.getCategoryTheme(cat.name).icon,
        ),
      );
    }

    final overallProgress = totalMax > 0
        ? (totalCleared / totalMax).clamp(0.0, 1.0)
        : 0.0;
    final overallPercent = (overallProgress * 100).toStringAsFixed(1);

    final cardSurface = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final trackBg = isMidnight
        ? Colors.black
        : (isDark ? AppColors.slate900 : AppColors.slate100);
    final emeraldInk = isDark
        ? AppColors.emerald400
        : const Color(0xFF047857);

    final card = Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(7.r),
                decoration: BoxDecoration(
                  color: AppColors.emerald500.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.donut_large_rounded,
                  size: 15.r,
                  color: emeraldInk,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: AutoSizeText(
                  context.tr('report.total_mastery', fallback: 'TOTAL MASTERY'),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.5.sp,
                    fontWeight: FontWeight.w900,
                    color: tokens.textSecondary,
                    letterSpacing: 1.4,
                  ),
                  maxLines: 1,
                  minFontSize: 8,
                ),
              ),
              SizedBox(width: 8.w),
              AutoSizeText(
                '$overallPercent%',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w900,
                  color: emeraldInk,
                ),
                maxLines: 1,
                minFontSize: 12,
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            context.tr(
              'report.mastery_description',
              fallback: '$totalCleared levels cleared across all categories.',
              args: [totalCleared.toString()],
            ),
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.5.sp,
              fontWeight: FontWeight.w500,
              color: tokens.textSecondary,
            ),
          ),
          SizedBox(height: 16.h),
          // Overall progress bar (zero fake fill when 0 cleared)
          ClipRRect(
            borderRadius: BorderRadius.circular(10.r),
            child: SizedBox(
              height: 10.h,
              width: double.infinity,
              child: LinearProgressIndicator(
                value: totalCleared == 0
                    ? 0.0
                    : overallProgress.clamp(0.02, 1.0),
                backgroundColor: trackBg,
                valueColor: AlwaysStoppedAnimation<Color>(emeraldInk),
              ),
            ),
          ),
          SizedBox(height: 18.h),
          // Category chips grid
          Wrap(
            spacing: 8.w,
            runSpacing: 10.h,
            children: categoryData.map((cat) {
              return _buildCategoryChip(context, cat);
            }).toList(),
          ),
        ],
      ),
    );
    if (VowlMotion.shouldReduceMotion(context)) return card;
    return card.animate().fadeIn(delay: 200.ms).slideY(begin: 0.05);
  }

  Widget _buildCategoryChip(BuildContext context, _CategoryProgress cat) {
    final tokens = context.tokens;
    final percent = (cat.progress * 100).toInt();
    final chipBg = isMidnight
        ? Colors.black
        : (isDark ? AppColors.slate900 : cat.color.withValues(alpha: 0.08));

    return ScaleButton(
      onTap: () {
        if (di.sl.isRegistered<HapticService>()) {
          di.sl<HapticService>().selection();
        }
        context.push(
          '${AppRouter.categoryGamesRoute}?category=${Uri.encodeQueryComponent(cat.type.name)}',
        );
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: chipBg,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: cat.color.withValues(alpha: isDark ? 0.35 : 0.25),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(cat.icon, color: cat.color, size: 15.r),
            SizedBox(width: 6.w),
            Text(
              _formatTitle(
                LevelThemeHelper.getCategoryTheme(cat.type.name).title,
              ),
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w800,
                color: tokens.textPrimary,
              ),
            ),
            SizedBox(width: 6.w),
            Text(
              '$percent%',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 10.5.sp,
                fontWeight: FontWeight.w900,
                color: cat.color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Converts "ELITE MASTERY" → "Elite Mastery"
  String _formatTitle(String upper) {
    return upper
        .split(' ')
        .map(
          (w) =>
              w.isEmpty ? w : w[0].toUpperCase() + w.substring(1).toLowerCase(),
        )
        .join(' ');
  }
}

class _CategoryProgress {
  final QuestType type;
  final int cleared;
  final int max;
  final double progress;
  final Color color;
  final IconData icon;
  const _CategoryProgress({
    required this.type,
    required this.cleared,
    required this.max,
    required this.progress,
    required this.color,
    required this.icon,
  });
}

// =============================================================================
// Section 3: Continue Learning Quick Actions
// =============================================================================

class _ContinueLearningSection extends StatelessWidget {
  final UserEntity user;
  final bool isDark;
  final bool isMidnight;

  const _ContinueLearningSection({
    required this.user,
    required this.isDark,
    required this.isMidnight,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final cardSurface = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);

    // Find recently played games (games with progress > 0)
    final recentGames = <_RecentGame>[];

    for (final subtype in GameSubtype.values) {
      final totalLevels = CurriculumManifest.getLevels(subtype.name);
      final completedCount = (user.completedLevels[subtype.name]?.length ?? 0)
          .clamp(0, totalLevels);
      if (completedCount > 0) {
        final isMastered = totalLevels > 0 && completedCount >= totalLevels;
        final currentLevel = isMastered ? totalLevels : completedCount + 1;
        final baseColor = LevelThemeHelper.getCategoryBaseColor(
          subtype.category.name,
        );
        final accent = CategoryColors.accessibleAccent(
          baseColor,
          isDark: isDark,
        );
        final theme = LevelThemeHelper.getTheme(subtype.name, isDark: isDark);
        recentGames.add(
          _RecentGame(
            subtype: subtype,
            currentLevel: currentLevel,
            completedCount: completedCount,
            totalLevels: totalLevels,
            isMastered: isMastered,
            color: accent,
            icon: theme.icon,
            title: theme.title,
            categoryName: subtype.category.name,
          ),
        );
      }
    }

    // Find chronological order of games from recent activities
    final recentGameTypes = <String>[];
    for (final activity in user.recentActivities) {
      if (activity['type'] == 'quest') {
        final gameType = activity['gameType'] as String?;
        if (gameType != null && !recentGameTypes.contains(gameType)) {
          recentGameTypes.add(gameType);
        }
      }
    }

    // Sort by recency first, then fallback to most progress
    recentGames.sort((a, b) {
      final aIndex = recentGameTypes.indexOf(a.subtype.name);
      final bIndex = recentGameTypes.indexOf(b.subtype.name);

      if (aIndex != -1 && bIndex != -1) {
        return aIndex.compareTo(bIndex);
      } else if (aIndex != -1) {
        return -1;
      } else if (bIndex != -1) {
        return 1;
      } else {
        return b.completedCount.compareTo(a.completedCount);
      }
    });

    final topGames = recentGames.take(4).toList();

    if (topGames.isEmpty) {
      return Container(
        padding: EdgeInsets.all(24.r),
        decoration: BoxDecoration(
          color: cardSurface,
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(color: tokens.borderSubtle),
        ),
        child: Column(
          children: [
            Icon(
              Icons.play_circle_outline_rounded,
              size: 46.r,
              color: tokens.textSecondary,
            ),
            SizedBox(height: 12.h),
            Text(
              context.tr(
                'report.no_games_yet',
                fallback: 'Start playing to see your progress here!',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 14.sp,
                color: tokens.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: EdgeInsets.all(6.r),
              decoration: BoxDecoration(
                color: AppColors.goldSolid.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.play_arrow_rounded,
                size: 14.r,
                color: isDark ? AppColors.goldLight : AppColors.goldSolid,
              ),
            ),
            SizedBox(width: 10.w),
            Flexible(
              child: AutoSizeText(
                context.tr(
                  'report.continue_learning',
                  fallback: 'CONTINUE LEARNING',
                ),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w900,
                  color: tokens.textSecondary,
                  letterSpacing: 1.4,
                ),
                maxLines: 1,
                minFontSize: 8,
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        ...topGames.asMap().entries.map((entry) {
          final index = entry.key;
          final game = entry.value;
          final card = _buildGameResumeCard(context, game);
          final animatedCard = VowlMotion.shouldReduceMotion(context)
              ? card
              : card
                    .animate()
                    .fadeIn(delay: (300 + index * 100).ms)
                    .slideX(begin: 0.05);
          return Padding(
            padding: EdgeInsets.only(bottom: 12.h),
            child: animatedCard,
          );
        }),
      ],
    );
  }

  Widget _buildGameResumeCard(BuildContext context, _RecentGame game) {
    final tokens = context.tokens;
    final denominator = game.totalLevels > 0 ? game.totalLevels : 200;
    final fraction = (game.completedCount / denominator).clamp(0.0, 1.0);
    final missionPercent = (fraction * 100).toInt();

    final cardSurface = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final trackBg = isMidnight
        ? Colors.black
        : (isDark ? AppColors.slate900 : AppColors.slate100);
    final iconTileBg = _accessibleBadgeFill(game.color);

    return ScaleButton(
      onTap: () {
        if (di.sl.isRegistered<HapticService>()) {
          di.sl<HapticService>().selection();
        }
        context.push(
          '${AppRouter.levelsRoute}?category=${Uri.encodeQueryComponent(game.categoryName)}&gameType=${Uri.encodeQueryComponent(game.subtype.name)}',
        );
      },
      child: Container(
        padding: EdgeInsets.all(16.r),
        decoration: BoxDecoration(
          color: cardSurface,
          borderRadius: BorderRadius.circular(22.r),
          border: Border.all(
            color: isMidnight
                ? Colors.white.withValues(alpha: 0.12)
                : tokens.borderSubtle,
          ),
        ),
        child: Row(
          children: [
            // Accessible Game Icon Tile (no blurry shadow or broken light flip)
            Container(
              width: 48.r,
              height: 48.r,
              decoration: BoxDecoration(
                color: iconTileBg,
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Icon(game.icon, color: Colors.white, size: 24.r),
            ),
            SizedBox(width: 14.w),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AutoSizeText(
                    game.title,
                    maxLines: 1,
                    minFontSize: 10,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w900,
                      color: tokens.textPrimary,
                      letterSpacing: 0.4,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  // Mini progress bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8.r),
                    child: SizedBox(
                      height: 6.h,
                      width: double.infinity,
                      child: LinearProgressIndicator(
                        value: game.completedCount == 0
                            ? 0.0
                            : fraction.clamp(0.02, 1.0),
                        backgroundColor: trackBg,
                        valueColor: AlwaysStoppedAnimation<Color>(game.color),
                      ),
                    ),
                  ),
                  SizedBox(height: 5.h),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      game.isMastered
                          ? '${context.tr('category_games.mastered', fallback: 'Mastered')} · 100%'
                          : context.tr(
                              'report.level_progress',
                              fallback:
                                  'Level ${game.currentLevel} · $missionPercent% complete',
                              args: [
                                game.currentLevel.toString(),
                                missionPercent.toString(),
                              ],
                            ),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 10.5.sp,
                        fontWeight: FontWeight.w700,
                        color: game.color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 10.w),
            // Play arrow
            Container(
              padding: EdgeInsets.all(8.r),
              decoration: BoxDecoration(
                color: game.color.withValues(alpha: isDark ? 0.16 : 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.play_arrow_rounded,
                color: game.color,
                size: 18.r,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentGame {
  final GameSubtype subtype;
  final int currentLevel;
  final int completedCount;
  final int totalLevels;
  final bool isMastered;
  final Color color;
  final IconData icon;
  final String title;
  final String categoryName;
  const _RecentGame({
    required this.subtype,
    required this.currentLevel,
    required this.completedCount,
    required this.totalLevels,
    this.isMastered = false,
    required this.color,
    required this.icon,
    required this.title,
    required this.categoryName,
  });
}
