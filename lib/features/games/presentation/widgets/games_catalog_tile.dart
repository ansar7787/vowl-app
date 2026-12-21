import 'package:flutter/material.dart';
import 'package:vowl/core/data/constants/curriculum_manifest.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/game_helper.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/resume_target_resolver.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Shared scannable Clean Swiss Bento game tile (`<= 195` lines) used across
/// All-100 Catalog mode, Search results, Category filtering, and `/category-games`.
class GamesCatalogTile extends StatelessWidget {
  final GameSubtype subtype;
  final UserEntity user;
  final VoidCallback onTap;

  const GamesCatalogTile({
    super.key,
    required this.subtype,
    required this.user,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final meta = GameHelper.getGameMetadata(subtype, isDark: isDark);
    final accent = CategoryColors.accessibleAccent(
      CategoryColors.forCategory(subtype.category.name),
      isDark: isDark,
    );
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;

    final totalLevels = CurriculumManifest.getLevels(subtype.name);
    final completedList = user.completedLevels[subtype.name] ?? const <int>[];
    final validCleared = ResumeTargetResolver.countValidCleared(
      completedList,
      totalLevels,
    );
    final nextLevel = ResumeTargetResolver.resolveNextLevel(
      completedList,
      totalLevels,
    );
    final progress = totalLevels > 0
        ? (validCleared / totalLevels).clamp(0.0, 1.0)
        : 0.0;
    final isMastered = totalLevels > 0 && validCleared >= totalLevels;
    final isNew = validCleared == 0;

    int earnedStars = 0;
    final starsMap = user.starRatings[subtype.name];
    if (starsMap != null) {
      starsMap.forEach((key, val) {
        if (key != 'magic_stars' && key != 'claimed_chests') {
          earnedStars += val;
        }
      });
    }

    final String statusLabel = isMastered
        ? context.tr('category_games.mastered', fallback: 'Mastered')
        : (isNew
              ? context.tr('quest_archive.new_badge', fallback: 'New')
              : context.tr(
                  'quest_archive.level',
                  args: [nextLevel.toString()],
                  fallback: 'Lv.$nextLevel',
                ));
    final Color statusColor = isMastered
        ? emeraldAccent
        : (isNew ? accent : tokens.textSecondary);

    return VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(2.5),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  meta.categoryName,
                  softWrap: true,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: tokens.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: tokens.bentoCompartment,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: tokens.border, width: 1.0),
                ),
                child: Text(
                  statusLabel,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: statusColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            meta.title,
            softWrap: true,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: tokens.textPrimary,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '$validCleared/$totalLevels',
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: tokens.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.star_rounded, size: 13, color: amberAccent),
                      const SizedBox(width: 2),
                      Text(
                        '$earnedStars',
                        style: textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 5),
              VowlProgressBar(
                progress: progress,
                height: 3.5,
                activeColor: accent,
                trackColor: tokens.divider,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
