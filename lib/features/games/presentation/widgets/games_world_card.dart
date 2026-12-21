import 'package:flutter/material.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/core/utils/game_helper.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Clean Swiss Bento Skill World tile (`<= 190` lines) used in [GamesWorldsGrid].
class GamesWorldCard extends StatelessWidget {
  final QuestType category;
  final CategoryProgressStats stats;
  final VoidCallback onTap;
  final bool fullWidth;

  const GamesWorldCard({
    super.key,
    required this.category,
    required this.stats,
    required this.onTap,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final accent = CategoryColors.accessibleAccent(
      CategoryColors.forCategory(category.name),
      isDark: isDark,
    );
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final pct = (stats.progress * 100).round();
    final title = _categoryTitle(context, category);
    final icon = GameHelper.getIconForCategory(category);

    return VowlBentoCard(
      borderRadius: 16,
      padding: EdgeInsets.all(fullWidth ? 14 : 12),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: tokens.bentoCompartment,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: tokens.border, width: 1.0),
                ),
                child: Icon(icon, size: 18, color: accent),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: tokens.bentoCompartment,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: tokens.border, width: 1.0),
                ),
                child: Text(
                  '$pct%',
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: pct > 0 ? accent : tokens.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            softWrap: true,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: tokens.textPrimary,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${stats.completedLevels}/${stats.totalLevels}',
                  softWrap: true,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Icon(Icons.star_rounded, size: 13, color: amberAccent),
              const SizedBox(width: 2),
              Text(
                '${stats.earnedStars}',
                style: textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: tokens.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          VowlProgressBar(
            progress: stats.progress,
            height: 4,
            activeColor: accent,
            trackColor: tokens.divider,
          ),
        ],
      ),
    );
  }

  static String _categoryTitle(BuildContext context, QuestType type) {
    switch (type) {
      case QuestType.vocabulary:
        return context.tr('games.vocabulary.title', fallback: 'Vocabulary');
      case QuestType.grammar:
        return context.tr('games.grammar.title', fallback: 'Grammar');
      case QuestType.listening:
        return context.tr('games.listening.title', fallback: 'Listening');
      case QuestType.speaking:
        return context.tr('games.speaking.title', fallback: 'Speaking');
      case QuestType.reading:
        return context.tr('games.reading.title', fallback: 'Reading');
      case QuestType.writing:
        return context.tr('games.writing.title', fallback: 'Writing');
      case QuestType.accent:
        return context.tr('games.accent.title', fallback: 'Accent');
      case QuestType.roleplay:
        return context.tr('games.roleplay.title', fallback: 'Roleplay');
      case QuestType.eliteMastery:
        return GameHelper.toDisplayTitleCase(
          context.tr('games.elite_mastery.title', fallback: 'Elite Mastery'),
        );
    }
  }
}
