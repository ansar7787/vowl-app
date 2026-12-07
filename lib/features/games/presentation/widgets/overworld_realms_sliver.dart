import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Sliver rendering the 9 Curriculum Overworld Realms in a clean, responsive layout.
/// Replaces the overwhelming flat 100-card grid with high-retention RPG Realm portals.
class OverworldRealmsSliver extends StatelessWidget {
  final UserEntity user;
  final bool isDark;
  final bool isMidnight;
  final ValueChanged<QuestType> onRealmSelected;

  const OverworldRealmsSliver({
    super.key,
    required this.user,
    required this.isDark,
    required this.isMidnight,
    required this.onRealmSelected,
  });

  static const Map<QuestType, String> _categorySubtitles = {
    QuestType.speaking: 'Pronunciation, voice practice & everyday dialogue',
    QuestType.listening: 'Train your ear with real audio & dialogues',
    QuestType.reading: 'Short stories, articles & comprehension',
    QuestType.writing: 'Sentence building, corrections & essays',
    QuestType.grammar: 'Tenses, connectors & everyday grammar rules',
    QuestType.vocabulary: 'Essential words, common idioms & phrases',
    QuestType.accent: 'Clear pronunciation, sounds & speech rhythm',
    QuestType.roleplay: 'Real-world situations for travel & work',
    QuestType.eliteMastery: 'Advanced speed & fluency challenges',
  };

  @override
  Widget build(BuildContext context) {
    final categories = QuestType.values;

    return SliverPadding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        6.h,
        AppSpacing.screen,
        120.h + MediaQuery.paddingOf(context).bottom,
      ),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final category = categories[index];
            final stats = CategoryGamesLogic.getCategoryStats(
              user,
              category.name,
            );
            final theme = LevelThemeHelper.getCategoryTheme(
              category.name,
              isDark: isDark,
              isMidnight: isMidnight,
            );
            final subtitle = context.tr(
              'games.${category.serializedName}.subtitle',
              fallback: _categorySubtitles[category] ?? 'Language practice',
            );

            return Padding(
              padding: EdgeInsets.only(bottom: 12.h),
              child: OverworldRealmCard(
                category: category,
                stats: stats,
                theme: theme,
                subtitle: subtitle,
                isDark: isDark,
                isMidnight: isMidnight,
                onTap: () => onRealmSelected(category),
              ),
            );
          },
          childCount: categories.length,
        ),
      ),
    );
  }
}

/// Interactive Realm Portal Card featuring live mastery progress, star counts,
/// rank tier badges, and 1-tap deep dive into the serpentine overworld map.
class OverworldRealmCard extends StatelessWidget {
  final QuestType category;
  final CategoryProgressStats stats;
  final ThemeResult theme;
  final String subtitle;
  final bool isDark;
  final bool isMidnight;
  final VoidCallback onTap;

  const OverworldRealmCard({
    super.key,
    required this.category,
    required this.stats,
    required this.theme,
    required this.subtitle,
    required this.isDark,
    required this.isMidnight,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final baseColor = CategoryColors.forCategory(category.name);
    final accentColor = CategoryColors.accessibleAccent(
      baseColor,
      isDark: isDark,
    );
    final goldInk = isDark ? AppColors.goldLight : AppColors.goldInk;
    final goldAccent = isDark ? AppColors.goldLight : AppColors.goldSolid;
    final isMastered =
        stats.totalLevels > 0 && stats.completedLevels >= stats.totalLevels;
    final rankTitle = CategoryGamesLogic.getRank(context, stats.progress);

    final cardBg = tokens.surface;
    final borderColor = isMastered
        ? goldAccent.withValues(alpha: isDark ? 0.55 : 0.70)
        : accentColor.withValues(alpha: isDark ? 0.25 : 0.20);

    final titleText = context.tr(
      'games.${category.serializedName}.title',
      fallback: theme.title,
    );

    return Semantics(
      button: true,
      label:
          '$titleText, ${stats.completedLevels} of ${stats.totalLevels} levels completed, ${stats.earnedStars} stars',
      child: ScaleButton(
        scaleDown: 0.98,
        onTap: () {
          try {
            HapticFeedback.lightImpact();
          } catch (_) {}
          onTap();
        },
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.alphaBlend(
                  baseColor.withValues(alpha: isDark ? 0.10 : 0.04),
                  cardBg,
                ),
                cardBg,
              ],
            ),
            borderRadius: BorderRadius.circular(22.r),
            border: Border.all(
              color: borderColor,
              width: isMastered ? 1.5 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22.r),
            child: Stack(
              children: [
                // 1. Subtle Thematic Corner Radial Glow
                PositionedDirectional(
                  end: -16.w,
                  top: -16.h,
                  child: ExcludeSemantics(
                    child: Container(
                      width: 90.r,
                      height: 90.r,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: baseColor.withValues(
                          alpha: isDark ? 0.14 : 0.08,
                        ),
                      ),
                    ),
                  ),
                ),

                // 2. Main Card Content
                Padding(
                  padding: EdgeInsets.all(14.r),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Row: Emblem + Titles + Rank Badge
                      Row(
                        children: [
                          Container(
                            width: 44.r,
                            height: 44.r,
                            decoration: BoxDecoration(
                              color: baseColor.withValues(
                                alpha: isDark ? 0.20 : 0.12,
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: accentColor.withValues(alpha: 0.30),
                                width: 1.0,
                              ),
                            ),
                            child: Center(
                              child: Icon(
                                theme.icon,
                                color: accentColor,
                                size: 22.r,
                              ),
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        titleText.toUpperCase(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 13.5.sp,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0.6,
                                          color: tokens.textPrimary,
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: 6.w),
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 6.w,
                                        vertical: 2.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isMastered
                                            ? (isDark
                                                  ? goldInk.withValues(
                                                      alpha: 0.16,
                                                    )
                                                  : AppColors.amber100)
                                            : baseColor.withValues(
                                                alpha: isDark ? 0.20 : 0.12,
                                              ),
                                        border: isMastered && !isDark
                                            ? Border.all(
                                                color: AppColors.amber500,
                                                width: 0.8,
                                              )
                                            : null,
                                        borderRadius: BorderRadius.circular(
                                          6.r,
                                        ),
                                      ),
                                      child: Text(
                                        isMastered ? 'MASTERED' : rankTitle,
                                        style: TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 10.5.sp,
                                          fontWeight: FontWeight.w900,
                                          color: isMastered
                                              ? goldInk
                                              : accentColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 2.h),
                                Text(
                                  subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.w500,
                                    color: tokens.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: 12.h),

                      // Progress Bar Row
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4.r),
                        child: LinearProgressIndicator(
                          value: stats.progress <= 0
                              ? 0.0
                              : stats.progress.clamp(0.04, 1.0),
                          minHeight: 5.h,
                          backgroundColor: isDark
                              ? Colors.white.withValues(alpha: 0.12)
                              : AppColors.slate200,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            isMastered
                                ? (isDark ? goldInk : AppColors.amber500)
                                : accentColor,
                          ),
                        ),
                      ),

                      SizedBox(height: 10.h),

                      // Footer Row: Metrics + Call to Action Chip
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${stats.completedLevels}/${CategoryGamesLogic.formatNumber(stats.totalLevels)} Levels',
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 11.sp,
                                      fontWeight: FontWeight.w700,
                                      color: tokens.textSecondary,
                                    ),
                                  ),
                                  SizedBox(width: 8.w),
                                  Container(
                                    width: 3.r,
                                    height: 3.r,
                                    decoration: BoxDecoration(
                                      color: tokens.textTertiary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  SizedBox(width: 8.w),
                                  Icon(
                                    Icons.star_rounded,
                                    size: 14.r,
                                    color: goldInk,
                                  ),
                                  SizedBox(width: 2.w),
                                  Text(
                                    '${stats.earnedStars}',
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 11.sp,
                                      fontWeight: FontWeight.w800,
                                      color: goldInk,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Play',
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                  color: accentColor,
                                ),
                              ),
                              SizedBox(width: 2.w),
                              Icon(
                                isRtl
                                    ? LucideIcons.chevronLeft
                                    : LucideIcons.chevronRight,
                                size: 14.r,
                                color: accentColor,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
