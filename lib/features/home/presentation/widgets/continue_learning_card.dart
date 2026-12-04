import 'dart:math' as math;

import 'package:auto_size_text/auto_size_text.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/data/constants/curriculum_manifest.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/core/utils/game_helper.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/home/presentation/widgets/bento_arena.dart';

/// Primary action & learning momentum card on the home screen.
///
/// Resolves the learner's exact next target using a two-tier strategy:
/// 1. **True Resume**: Restores the most recent unmastered [GameSubtype] from
///    `user.recentActivities` (with direct level-map routing to `/levels`).
/// 2. **Skill Balancing**: Falls back to the lowest-progress category across
///    [BentoArena.journeySteps], picking any active in-progress subtype first
///    or routing to the category realm hub when no specific game is active.
///
/// Aligned with the Vowl design system:
/// - Consumes [AppColorTokens] (`context.tokens`) across Light, Dark, and Midnight.
/// - Derives WCAG-AA readable accent shades from [CategoryColors] in dark mode
///   and uses [CategoryColors.onColor] on filled CTA buttons (including dark
///   ink on Elite Mastery gold).
/// - Shares `22.r` geometry and [ContinueLearningCardSkeleton] 1:1 with
///   `HomeShimmerLoading`.
class ContinueLearningCard extends StatefulWidget {
  /// Current authenticated [user] entity. Null in loading or shimmer mode.
  final UserEntity? user;

  /// Whether the card is currently fetching data or resolving state.
  final bool isLoading;

  /// Creates a [ContinueLearningCard] for [user].
  const ContinueLearningCard({
    super.key,
    required UserEntity this.user,
    this.isLoading = false,
  });

  /// Shimmer placeholder constructor for pre-load and loading states.
  const ContinueLearningCard.shimmer({super.key})
    : user = null,
      isLoading = true;

  @override
  State<ContinueLearningCard> createState() => _ContinueLearningCardState();
}

@immutable
class _ResumeTarget {
  final QuestType category;
  final GameSubtype? subtype;
  final int nextLevel;
  final int progressCount;
  final int progressMax;

  const _ResumeTarget({
    required this.category,
    required this.subtype,
    required this.nextLevel,
    required this.progressCount,
    required this.progressMax,
  });
}

class _ContinueLearningCardState extends State<ContinueLearningCard> {
  late _ResumeTarget _target;
  bool _hasAnimated = false;

  @override
  void initState() {
    super.initState();
    _target = _initialTarget();
    if (widget.user != null && !widget.isLoading) {
      _computeState();
    }
  }

  @override
  void didUpdateWidget(covariant ContinueLearningCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.user != null && !widget.isLoading) {
      if (oldWidget.user != widget.user ||
          oldWidget.isLoading != widget.isLoading) {
        _computeState();
      }
    }
  }

  _ResumeTarget _initialTarget() {
    return const _ResumeTarget(
      category: QuestType.vocabulary,
      subtype: null,
      nextLevel: 1,
      progressCount: 0,
      progressMax: 0,
    );
  }

  void _computeState() {
    final user = widget.user;
    if (user == null) return;
    _target = _resolveResumeTarget(user);
  }

  int _resolveNextLevel(List<int> completed, int total) {
    if (total <= 0 || completed.isEmpty) return 1;
    final valid = completed.where((l) => l >= 1 && l <= total).toSet();
    if (valid.isEmpty) return 1;
    final highest = valid.reduce(math.max);
    if (highest < total) return highest + 1;
    for (int level = 1; level <= total; level++) {
      if (!valid.contains(level)) return level;
    }
    return total;
  }

  _ResumeTarget _resolveResumeTarget(UserEntity user) {
    if (user.totalLevelsCompleted == 0 && user.recentActivities.isEmpty) {
      return _ResumeTarget(
        category: QuestType.vocabulary,
        subtype: null,
        nextLevel: 1,
        progressCount: 0,
        progressMax: user.getMaxCategoryLevels(QuestType.vocabulary),
      );
    }

    // 1. "True Resume": Most recent unmastered quest subtype from activity log.
    for (final activity in user.recentActivities) {
      if (activity['type'] != 'quest') continue;
      final gameTypeStr = (activity['gameType'] as String?)?.trim();
      if (gameTypeStr == null || gameTypeStr.isEmpty) continue;

      final normalizedGameType = gameTypeStr.toLowerCase();
      final subtype = GameSubtype.values.firstWhereOrNull(
        (s) => s.name.toLowerCase() == normalizedGameType,
      );
      if (subtype == null) continue;

      final total = CurriculumManifest.getLevels(subtype.name);
      final completed = user.completedLevels[subtype.name] ?? const <int>[];
      final validCount = completed
          .where((l) => l >= 1 && l <= total)
          .toSet()
          .length
          .clamp(0, total);
      if (total > 0 && validCount < total) {
        return _ResumeTarget(
          category: subtype.category,
          subtype: subtype,
          nextLevel: _resolveNextLevel(completed, total),
          progressCount: validCount,
          progressMax: total,
        );
      }
    }

    // 2. Active in-progress subtype across completedLevels (when recentActivities
    // is empty or only points to already-mastered games).
    GameSubtype? activeSubtype;
    int activeCompletedCount = 0;
    int activeTotal = 0;
    List<int> activeCompletedList = const <int>[];

    for (final category in BentoArena.journeySteps) {
      for (final candidate in CategoryGamesLogic.getGamesForCategory(
        category.name,
      )) {
        final total = CurriculumManifest.getLevels(candidate.name);
        final completed =
            user.completedLevels[candidate.name] ?? const <int>[];
        final count = completed
            .where((l) => l >= 1 && l <= total)
            .toSet()
            .length
            .clamp(0, total);
        if (total > 0 &&
            count > 0 &&
            count < total &&
            count > activeCompletedCount) {
          activeSubtype = candidate;
          activeCompletedCount = count;
          activeTotal = total;
          activeCompletedList = completed;
        }
      }
    }

    if (activeSubtype != null) {
      return _ResumeTarget(
        category: activeSubtype.category,
        subtype: activeSubtype,
        nextLevel: _resolveNextLevel(activeCompletedList, activeTotal),
        progressCount: activeCompletedCount,
        progressMax: activeTotal,
      );
    }

    // 3. "Skill Balancing": Lowest-progress uncompleted category fallback.
    QuestType recommendedType = BentoArena.journeySteps.first;
    int lowestCleared = 1 << 30;
    bool foundUncompletedCategory = false;

    for (final type in BentoArena.journeySteps) {
      final cleared = user.getTotalCategoryLevelsCleared(type);
      final max = user.getMaxCategoryLevels(type);
      if (max > 0 && cleared < max && cleared < lowestCleared) {
        lowestCleared = cleared;
        recommendedType = type;
        foundUncompletedCategory = true;
      }
    }

    if (!foundUncompletedCategory) {
      // Every category is mastered; surface the foundational realm.
      recommendedType = BentoArena.journeySteps.first;
    }

    return _ResumeTarget(
      category: recommendedType,
      subtype: null,
      nextLevel: 1,
      progressCount: user.getTotalCategoryLevelsCleared(recommendedType),
      progressMax: user.getMaxCategoryLevels(recommendedType),
    );
  }

  /// Derives a WCAG-AA readable accent shade from [base] for card-surface
  /// text, icons, and thin progress bars in Light, Dark, and Midnight modes.
  Color _accessibleAccent(Color base, bool isDark) {
    final hsl = HSLColor.fromColor(base);
    if (isDark) {
      return hsl
          .withLightness(math.max(hsl.lightness, 0.72))
          .withSaturation(math.min(hsl.saturation, 0.85))
          .toColor();
    }
    return hsl.withLightness(math.min(hsl.lightness, 0.36)).toColor();
  }

  /// Returns achievable milestone chunk targets (10, 25, 50, 100) for [cleared].
  ({int baseTarget, int target}) _getNextMilestone(int cleared, int max) {
    final int baseTarget;
    int target;

    if (cleared < 50) {
      baseTarget = (cleared ~/ 10) * 10;
      target = baseTarget + 10;
    } else if (cleared < 200) {
      baseTarget = (cleared ~/ 25) * 25;
      target = baseTarget + 25;
    } else if (cleared < 1000) {
      baseTarget = (cleared ~/ 50) * 50;
      target = baseTarget + 50;
    } else {
      baseTarget = (cleared ~/ 100) * 100;
      target = baseTarget + 100;
    }

    if (max > 0 && target > max) target = max;

    return (baseTarget: baseTarget, target: target);
  }

  String _formatGameTitle(GameSubtype subtype, bool isDark) {
    final raw = LevelThemeHelper.getTheme(subtype.name, isDark: isDark).title;
    // `LevelThemeHelper.getTheme` returns all-caps titles; convert to Title Case
    // while keeping delimiters like '/', '-', and '&' intact.
    final tokens = raw.split(RegExp(r'(?<=[\s/\-&])|(?=[\s/\-&])'));
    return tokens
        .map((token) {
          if (token.isEmpty || RegExp(r'^[\s/\-&]+$').hasMatch(token)) {
            return token;
          }
          return token[0].toUpperCase() + token.substring(1).toLowerCase();
        })
        .join();
  }

  String _localizedCategoryUppercase(BuildContext context, QuestType type) {
    final key = type == QuestType.eliteMastery ? 'elite' : type.name;
    final fallback = BentoArena.formatCategoryTitle(type).toUpperCase();
    return context.tr('categories.$key', fallback: fallback).toUpperCase();
  }

  String _localizedCategoryDisplay(BuildContext context, QuestType type) {
    final key = type == QuestType.eliteMastery ? 'elite' : type.name;
    final fallback = BentoArena.formatCategoryTitle(type);
    final raw = context.tr('categories.$key', fallback: fallback).trim();
    if (raw.isEmpty) return fallback;
    return raw
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
        .join(' ');
  }

  void _handleTap({
    required bool shouldPlayStreakFlame,
  }) {
    try {
      di.sl<HapticService>().selection();
      if (shouldPlayStreakFlame && di.sl.isRegistered<SoundService>()) {
        di.sl<SoundService>().playStreakFlameIgnite();
      }
    } catch (_) {}

    final subtype = _target.subtype;
    if (subtype != null) {
      context.push(
        '${AppRouter.levelsRoute}?category=${Uri.encodeQueryComponent(_target.category.name)}&gameType=${Uri.encodeQueryComponent(subtype.name)}',
      );
      return;
    }

    context.push(
      '${AppRouter.categoryGamesRoute}?category=${Uri.encodeQueryComponent(_target.category.name)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading || widget.user == null) {
      return const ContinueLearningCardSkeleton();
    }

    final tokens = context.tokens;
    final isDark = context.isDark;
    final isMidnight = context.isMidnight;
    final user = widget.user!;

    final baseColor = CategoryColors.forCategory(_target.category.name);
    final accentColor = _accessibleAccent(baseColor, isDark);
    final ctaOnColor = CategoryColors.onColor(_target.category.name);
    final icon = GameHelper.getIconForCategory(_target.category);

    final isNewUser = user.totalLevelsCompleted == 0 && _target.subtype == null;
    final isTodayActive = user.hasCompletedDailyGoal;
    final currentStreak = user.currentStreak;
    final isStreakUrgent = !isTodayActive && currentStreak > 0;

    final categoryLabel = _localizedCategoryUppercase(
      context,
      _target.category,
    );
    final categoryDisplayName = _localizedCategoryDisplay(
      context,
      _target.category,
    );

    final String title = isNewUser
        ? context.tr('home.start_your_journey', fallback: 'Start Your Journey')
        : (_target.subtype != null
              ? _formatGameTitle(_target.subtype!, isDark)
              : context.tr(
                  'home.continue_learning',
                  fallback: 'Continue Learning',
                ));

    final String? levelChipLabel = (!isNewUser && _target.subtype != null)
        ? context.tr(
            'quest_archive.level',
            fallback: 'Lv.{}',
            args: [_target.nextLevel.toString()],
          )
        : null;

    final cleared = _target.progressCount;
    final max = _target.progressMax;
    final milestone = _getNextMilestone(cleared, max);
    // Keep visual bar proportional to the displayed "$cleared / ${milestone.target}"
    // ratio so crossing a milestone boundary (e.g. 10/20, 50/75) never resets the
    // bar to 0% right next to a 50%-67% text fraction.
    final milestoneProgress = milestone.target > 0
        ? (cleared / milestone.target).clamp(0.0, 1.0)
        : (cleared >= max && max > 0 ? 1.0 : 0.0);

    final remaining = milestone.target - cleared;

    // ── Concise Mission Status Badge (All keys translated across 18 locales) ──
    final String missionBadgeText;
    final Color missionBadgeColor;
    final IconData missionBadgeIcon;

    if (isNewUser) {
      missionBadgeColor = isDark ? AppColors.indigo400 : AppColors.indigo600;
      missionBadgeIcon = Icons.explore_rounded;
      missionBadgeText = context
          .tr('home.new_journey', fallback: 'New Journey')
          .toUpperCase();
    } else if (isStreakUrgent) {
      missionBadgeColor = isDark
          ? const Color(0xFFFB923C)
          : const Color(0xFFEA580C);
      missionBadgeIcon = Icons.local_fire_department_rounded;
      missionBadgeText = context.tr(
        'home.mission_daily_goal',
        fallback: 'DAILY GOAL',
      );
    } else if (!isTodayActive) {
      missionBadgeColor = isDark ? AppColors.indigo400 : AppColors.indigo600;
      missionBadgeIcon = Icons.bolt_rounded;
      missionBadgeText = context.tr(
        'home.daily_challenge',
        fallback: 'DAILY CHALLENGE',
      );
    } else {
      missionBadgeColor = isDark ? AppColors.emerald400 : AppColors.emerald600;
      missionBadgeIcon = Icons.check_circle_rounded;
      missionBadgeText = context.tr(
        'home.mission_streak_secured',
        fallback: 'STREAK SECURED',
      );
    }

    // ── Contextual 1-line Subtitle ──
    final String subtitle;
    if (isStreakUrgent) {
      subtitle = context.tr(
        'home.protect_streak_subtitle_short',
        fallback: '1 level to protect your {}d streak',
        args: [currentStreak.toString()],
      );
    } else if (isNewUser) {
      subtitle = context.tr(
        'home.first_step_in_category_short',
        fallback: 'First step in {}',
        args: [categoryDisplayName],
      );
    } else if (remaining > 1) {
      subtitle = context.tr(
        'home.levels_to_reach_milestone_short',
        fallback: '{} levels to reach next goal',
        args: [remaining.toString()],
      );
    } else if (remaining == 1) {
      subtitle = context.tr(
        'home.level_to_reach_milestone_short',
        fallback: '1 level to reach next goal',
      );
    } else {
      subtitle = context.tr(
        'home.milestone_completed_short',
        fallback: 'Goal completed • Keep mastering',
      );
    }

    final String ctaLabel;
    if (isStreakUrgent) {
      ctaLabel = context.tr('home.habit_protect_action', fallback: 'Secure');
    } else if (isNewUser || cleared == 0) {
      ctaLabel = context.tr('home.start', fallback: 'Start');
    } else {
      ctaLabel = context.tr('home.resume', fallback: 'Resume');
    }

    final textDirection = Directionality.of(context);
    final isRtl = textDirection == TextDirection.rtl;

    final semanticLabel = isNewUser
        ? '$missionBadgeText. $title. $categoryDisplayName.'
        : '$missionBadgeText. $title${levelChipLabel != null ? ' $levelChipLabel' : ''}. $categoryDisplayName. $cleared out of ${milestone.target} levels cleared.';

    final cardBorderColor = isMidnight
        ? Colors.white.withValues(alpha: 0.12)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : tokens.border);

    final trayBgColor = isDark
        ? Colors.white.withValues(alpha: 0.04)
        : tokens.surfaceVariant;
    final trayBorderColor = isDark
        ? Colors.white.withValues(alpha: 0.07)
        : tokens.borderSubtle;

    final card = Semantics(
      button: true,
      label: semanticLabel,
      child: ScaleButton(
        onTap: () => _handleTap(shouldPlayStreakFlame: isStreakUrgent),
        child: ExcludeSemantics(
          child: RepaintBoundary(
            child: Container(
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: tokens.surface,
                gradient: isDark
                    ? LinearGradient(
                        colors: isMidnight
                            ? const [Color(0xFF0B0F19), Color(0xFF060910)]
                            : const [Color(0xFF131A29), Color(0xFF0D1320)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                borderRadius: BorderRadius.circular(22.r),
                border: Border.all(color: cardBorderColor, width: 1.0),
                boxShadow: [
                  if (!isDark)
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                ],
              ),
              child: Stack(
                children: [
                  // Subtle Watermark Glyph in trailing negative space (RTL-safe)
                  Positioned.directional(
                    textDirection: textDirection,
                    end: -10.r,
                    top: 0,
                    bottom: 0,
                    child: Align(
                      alignment: isRtl
                          ? const Alignment(-1.0, -0.12)
                          : const Alignment(1.0, -0.12),
                      child: IgnorePointer(
                        child: Icon(
                          icon,
                          size: 92.r,
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.05)
                              : baseColor.withValues(alpha: 0.065),
                        ),
                      ),
                    ),
                  ),

                  // Main Content
                  Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      16.w,
                      14.h,
                      14.w,
                      14.h,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // ── Top Header Row: Category Pill + Mission Status ──
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10.w,
                                  vertical: 4.5.h,
                                ),
                                decoration: BoxDecoration(
                                  color: accentColor.withValues(
                                    alpha: isDark ? 0.14 : 0.08,
                                  ),
                                  borderRadius: BorderRadius.circular(100.r),
                                  border: Border.all(
                                    color: accentColor.withValues(
                                      alpha: isDark ? 0.30 : 0.22,
                                    ),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      icon,
                                      color: accentColor,
                                      size: 13.5.r,
                                    ),
                                    SizedBox(width: 5.w),
                                    Flexible(
                                      child: AutoSizeText(
                                        categoryLabel,
                                        style: TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 11.sp,
                                          fontWeight: FontWeight.w800,
                                          color: accentColor,
                                          letterSpacing: 0.5,
                                        ),
                                        maxLines: 1,
                                        minFontSize: 9,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Flexible(
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10.w,
                                  vertical: 4.5.h,
                                ),
                                decoration: BoxDecoration(
                                  color: missionBadgeColor.withValues(
                                    alpha: isDark ? 0.16 : 0.09,
                                  ),
                                  borderRadius: BorderRadius.circular(100.r),
                                  border: Border.all(
                                    color: missionBadgeColor.withValues(
                                      alpha: isDark ? 0.32 : 0.22,
                                    ),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      missionBadgeIcon,
                                      color: missionBadgeColor,
                                      size: 13.r,
                                    ),
                                    SizedBox(width: 4.5.w),
                                    Flexible(
                                      child: AutoSizeText(
                                        missionBadgeText,
                                        style: TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 10.5.sp,
                                          fontWeight: FontWeight.w800,
                                          color: missionBadgeColor,
                                          letterSpacing: 0.4,
                                        ),
                                        maxLines: 1,
                                        minFontSize: 9,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 10.h),

                        // ── Title + Level Chip ──
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                title,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 19.sp,
                                  fontWeight: FontWeight.w800,
                                  color: tokens.textPrimary,
                                  letterSpacing: -0.3,
                                  height: 1.2,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (levelChipLabel != null) ...[
                              SizedBox(width: 8.w),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 7.5.w,
                                  vertical: 2.5.h,
                                ),
                                decoration: BoxDecoration(
                                  color: accentColor.withValues(
                                    alpha: isDark ? 0.16 : 0.10,
                                  ),
                                  borderRadius: BorderRadius.circular(8.r),
                                  border: Border.all(
                                    color: accentColor.withValues(
                                      alpha: isDark ? 0.32 : 0.22,
                                    ),
                                    width: 1,
                                  ),
                                ),
                                child: Text(
                                  levelChipLabel,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.w800,
                                    color: accentColor,
                                    height: 1.1,
                                  ),
                                  maxLines: 1,
                                ),
                              ),
                            ],
                          ],
                        ),
                        SizedBox(height: 3.h),

                        // ── Contextual Subtitle ──
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.5.sp,
                            fontWeight: FontWeight.w500,
                            color: tokens.textSecondary,
                            height: 1.3,
                          ),
                          maxLines: 2,
                          softWrap: true,
                        ),
                        SizedBox(height: 12.h),

                        // ── Inset Cockpit Bottom Tray ──
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12.w,
                            vertical: 9.h,
                          ),
                          decoration: BoxDecoration(
                            color: trayBgColor,
                            borderRadius: BorderRadius.circular(16.r),
                            border: Border.all(
                              color: trayBorderColor,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.baseline,
                                      textBaseline: TextBaseline.alphabetic,
                                      children: [
                                        Flexible(
                                          child: AutoSizeText(
                                            context.tr(
                                              'home.milestone_progress',
                                              fallback: 'Milestone Progress',
                                            ),
                                            style: TextStyle(
                                              fontFamily: 'Outfit',
                                              fontSize: 11.5.sp,
                                              fontWeight: FontWeight.w600,
                                              color: isDark
                                                  ? AppColors.slate300
                                                  : tokens.textSecondary,
                                            ),
                                            maxLines: 1,
                                            minFontSize: 9,
                                          ),
                                        ),
                                        SizedBox(width: 6.w),
                                        Text(
                                          '$cleared / ${milestone.target}',
                                          style: TextStyle(
                                            fontFamily: 'Outfit',
                                            fontSize: 11.5.sp,
                                            fontWeight: FontWeight.w800,
                                            color: accentColor,
                                          ),
                                          maxLines: 1,
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 6.h),

                                    // Authentic milestone progress bar (0% renders empty track)
                                    RepaintBoundary(
                                      child: Stack(
                                        children: [
                                          Container(
                                            height: 6.h,
                                            width: double.infinity,
                                            decoration: BoxDecoration(
                                              color: isDark
                                                  ? Colors.white.withValues(
                                                      alpha: 0.09,
                                                    )
                                                  : AppColors.slate200,
                                              borderRadius:
                                                  BorderRadius.circular(100.r),
                                            ),
                                          ),
                                          if (milestoneProgress > 0)
                                            FractionallySizedBox(
                                              alignment: AlignmentDirectional
                                                  .centerStart,
                                              widthFactor: milestoneProgress
                                                  .clamp(0.04, 1.0),
                                              child:
                                                  Container(
                                                    height: 6.h,
                                                    decoration: BoxDecoration(
                                                      color: accentColor,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            100.r,
                                                          ),
                                                    ),
                                                  ).animateIf(
                                                    context,
                                                    (w) => w.animate().scaleX(
                                                      begin: 0,
                                                      end: 1,
                                                      duration: 800.ms,
                                                      curve:
                                                          Curves.easeOutQuart,
                                                      alignment: isRtl
                                                          ? Alignment
                                                                .centerRight
                                                          : Alignment
                                                                .centerLeft,
                                                    ),
                                                  ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 12.w),

                              // Primary Tactile CTA Button
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 14.w,
                                  vertical: 8.h,
                                ),
                                decoration: BoxDecoration(
                                  color: baseColor,
                                  borderRadius: BorderRadius.circular(12.r),
                                  border: isDark
                                      ? Border.all(
                                          color: accentColor.withValues(
                                            alpha: 0.35,
                                          ),
                                          width: 1,
                                        )
                                      : null,
                                  boxShadow: [
                                    BoxShadow(
                                      color: baseColor.withValues(
                                        alpha: !isTodayActive ? 0.42 : 0.28,
                                      ),
                                      blurRadius: !isTodayActive ? 10 : 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      ctaLabel,
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 12.5.sp,
                                        fontWeight: FontWeight.w800,
                                        color: ctaOnColor,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                    SizedBox(width: 4.w),
                                    Transform.flip(
                                      flipX: isRtl,
                                      child: Icon(
                                        Icons.play_arrow_rounded,
                                        color: ctaOnColor,
                                        size: 16.r,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (!_hasAnimated) {
      _hasAnimated = true;
      if (VowlMotion.shouldReduceMotion(context)) return card;
      return card
          .animate()
          .fadeIn(duration: 500.ms)
          .slideY(begin: 0.06, end: 0, curve: Curves.easeOutCubic);
    }
    return card;
  }
}
