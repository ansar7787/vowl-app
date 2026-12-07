import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import 'package:vowl/core/data/constants/curriculum_manifest.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

@immutable
class _MasteryCategory {
  final String id;
  final String name;
  final IconData icon;
  final int progress;
  final int levelsCompleted;
  final Color color;

  const _MasteryCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.progress,
    required this.levelsCompleted,
    required this.color,
  });
}

/// Interactive grid summarizing the user's mastery progress across learning skills.
class AdventureMasteryGrid extends StatelessWidget {
  /// Current authenticated [user] entity containing mastery levels.
  final UserEntity user;

  /// Creates an [AdventureMasteryGrid] for [user].
  const AdventureMasteryGrid({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final cardSurface = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final categories = QuestType.values.map((type) {
      final name = type.name;
      final displayTitle = name[0].toUpperCase() + name.substring(1);

      int levelsCompleted = 0;
      int maxLevels = 0;
      for (final subtype in type.subtypes) {
        final completed = user.completedLevels[subtype.name] ?? [];
        levelsCompleted += completed.length;
        maxLevels += CurriculumManifest.getLevels(subtype.name);
      }

      // Sqrt-based progress for meaningful early feedback.
      // Raw 1% (20/2000) → displayed 10%. Raw 25% → 50%.
      final rawProg = maxLevels > 0 ? (levelsCompleted / maxLevels) : 0.0;
      final actualProg = (sqrt(rawProg) * 100).toInt().clamp(0, 100);

      final IconData icon;
      switch (type) {
        case QuestType.speaking:
          icon = Icons.mic_rounded;
        case QuestType.listening:
          icon = Icons.headphones_rounded;
        case QuestType.reading:
          icon = Icons.menu_book_rounded;
        case QuestType.writing:
          icon = Icons.edit_rounded;
        case QuestType.grammar:
          icon = Icons.book_rounded;
        case QuestType.vocabulary:
          icon = Icons.psychology_rounded;
        case QuestType.accent:
          icon = Icons.graphic_eq_rounded;
        case QuestType.roleplay:
          icon = Icons.groups_rounded;
        case QuestType.eliteMastery:
          icon = Icons.workspace_premium_rounded;
      }

      final baseColor = CategoryColors.forCategory(type.serializedName);
      final color = CategoryColors.accessibleAccent(baseColor, isDark: isDark);

      return _MasteryCategory(
        id: type.serializedName,
        name: displayTitle,
        icon: icon,
        progress: actualProg,
        levelsCompleted: levelsCompleted,
        color: color,
      );
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr(
            'adventure.language_mastery',
            fallback: 'LANGUAGE MASTERY',
          ),
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 12.sp,
            fontWeight: FontWeight.w900,
            color: isDark ? AppColors.slate400 : AppColors.slate600,
            letterSpacing: 1.5,
          ),
        ),
        SizedBox(height: 16.r),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12.r,
            crossAxisSpacing: 12.r,
            childAspectRatio: 1.3,
          ),
          itemCount: categories.length,
          itemBuilder: (context, index) {
            final cat = categories[index];

            String levelLabel;
            if (cat.progress >= 80) {
              levelLabel = context.tr(
                'adventure.tier_master',
                fallback: 'Master',
              );
            } else if (cat.progress >= 60) {
              levelLabel = context.tr(
                'adventure.tier_expert',
                fallback: 'Expert',
              );
            } else if (cat.progress >= 40) {
              levelLabel = context.tr(
                'adventure.tier_adept',
                fallback: 'Adept',
              );
            } else if (cat.progress >= 20) {
              levelLabel = context.tr(
                'adventure.tier_novice',
                fallback: 'Novice',
              );
            } else {
              levelLabel = context.tr(
                'adventure.tier_beginner',
                fallback: 'Beginner',
              );
            }

            final catGraphic = cat.color;
            final catInk = cat.color;
            final catProgressBar = cat.color;

            return Semantics(
              label:
                  '${cat.name}, ${cat.progress}% ${context.tr('adventure.progress', fallback: 'progress')}, $levelLabel, ${cat.levelsCompleted} ${context.tr('adventure.levels', fallback: 'levels')}',
              child: ScaleButton(
                onTap: () {
                  context.push(
                    '${AppRouter.categoryGamesRoute}?category=${cat.id}',
                  );
                },
                child: Container(
                  padding: EdgeInsets.all(16.r),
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
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(8.r),
                            decoration: BoxDecoration(
                              color: catGraphic.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                            child: Icon(
                              cat.icon,
                              size: 18.r,
                              color: catGraphic,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${cat.progress}%',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w900,
                              color: catInk,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        cat.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : AppColors.slate800,
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Row(
                          children: [
                            Text(
                              '${cat.levelsCompleted} ${context.tr('adventure.levels_dot', fallback: 'levels ·')} ',
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 9.sp,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppColors.slate400
                                    : AppColors.slate600,
                              ),
                            ),
                            Text(
                              levelLabel,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 9.sp,
                                fontWeight: FontWeight.w800,
                                color: cat.color,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 10.r),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6.r),
                        child: LinearProgressIndicator(
                          value: cat.progress / 100,
                          backgroundColor: catProgressBar.withValues(
                            alpha: 0.12,
                          ),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            catProgressBar,
                          ),
                          minHeight: 6.r,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
