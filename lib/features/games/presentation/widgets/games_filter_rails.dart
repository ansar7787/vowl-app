import 'package:flutter/material.dart';
import 'package:vowl/core/data/constants/category_journey_catalog.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/game_helper.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/games/presentation/utils/games_intent_filter.dart';

/// Compact dual-rail Clean Swiss Bento filter strip (`Category` + `Play Style`).
class GamesFilterRails extends StatelessWidget {
  final QuestType? selectedCategory;
  final GamesPlayIntent selectedIntent;
  final ValueChanged<QuestType?> onSelectCategory;
  final ValueChanged<GamesPlayIntent> onSelectIntent;

  const GamesFilterRails({
    super.key,
    required this.selectedCategory,
    required this.selectedIntent,
    required this.onSelectCategory,
    required this.onSelectIntent,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo500 : AppColors.indigo600;
    final categories = CategoryJourneyCatalog.journeySteps;

    final intents = <(GamesPlayIntent, String)>[
      (GamesPlayIntent.all, context.tr('games.intent_all', fallback: 'Featured')),
      (
        GamesPlayIntent.quietNoMic,
        context.tr('games.intent_quiet', fallback: 'Quiet · No Mic'),
      ),
      (
        GamesPlayIntent.voiceAndMic,
        context.tr('games.intent_voice', fallback: 'Voice & Mic'),
      ),
      (
        GamesPlayIntent.twoMinBlitz,
        context.tr('games.intent_drills', fallback: 'Quick Drills'),
      ),
      (
        GamesPlayIntent.starHunt,
        context.tr('games.intent_stars', fallback: 'Needs 3★'),
      ),
      (
        GamesPlayIntent.untried,
        context.tr('games.intent_new', fallback: 'Unstarted'),
      ),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: Row(
            children: [
              _SwissFilterChip(
                label: context.tr('games.filter_all', fallback: 'All'),
                selected: selectedCategory == null,
                selectedColor: indigoAccent,
                onTap: () => onSelectCategory(null),
              ),
              for (final type in categories) ...[
                const SizedBox(width: 6),
                _SwissFilterChip(
                  label: _shortCategoryName(context, type),
                  selected: selectedCategory == type,
                  selectedColor: CategoryColors.accessibleAccent(
                    CategoryColors.forCategory(type.name),
                    isDark: isDark,
                  ),
                  onTap: () => onSelectCategory(
                    selectedCategory == type ? null : type,
                  ),
                ),
              ],
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            children: [
              for (int i = 0; i < intents.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                _SwissFilterChip(
                  label: intents[i].$2,
                  selected: selectedIntent == intents[i].$1,
                  selectedColor: indigoAccent,
                  isSecondary: true,
                  onTap: () => onSelectIntent(
                    selectedIntent == intents[i].$1
                        ? GamesPlayIntent.all
                        : intents[i].$1,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  String _shortCategoryName(BuildContext context, QuestType type) {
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

class _SwissFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color selectedColor;
  final bool isSecondary;
  final VoidCallback onTap;

  const _SwissFilterChip({
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
    this.isSecondary = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final bg = selected
        ? selectedColor
        : (isSecondary ? tokens.bentoCompartment : tokens.surface);

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            constraints: BoxConstraints(minHeight: isSecondary ? 34 : 36),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected ? selectedColor : tokens.border,
                width: 1.0,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: textTheme.labelMedium?.copyWith(
                fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                color: selected ? Colors.white : tokens.textPrimary,
                height: 1.1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
