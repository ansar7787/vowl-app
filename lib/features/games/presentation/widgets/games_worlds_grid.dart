import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/data/constants/category_journey_catalog.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/games/presentation/widgets/games_world_card.dart';

/// Above-the-fold `2×4` + full-width `Elite Mastery` Skill Worlds Bento section
/// with a compact `Worlds | All 100` mode toggle.
class GamesWorldsGrid extends StatelessWidget {
  final UserEntity user;
  final VoidCallback onHaptic;
  final VoidCallback onSwitchToCatalog;

  const GamesWorldsGrid({
    super.key,
    required this.user,
    required this.onHaptic,
    required this.onSwitchToCatalog,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;

    final steps = CategoryJourneyCatalog.journeySteps;
    final coreWorlds = steps
        .where((c) => c != QuestType.eliteMastery)
        .toList(growable: false);
    final eliteWorld = steps.where((c) => c == QuestType.eliteMastery).toList();

    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final singleColumn =
        MediaQuery.sizeOf(context).width < 340 || scale >= 1.6;

    void openCategory(QuestType category) {
      onHaptic();
      context.push(
        '${AppRouter.categoryGamesRoute}?category=${Uri.encodeQueryComponent(category.name)}',
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Text(
                context.tr('games.skill_worlds_title', fallback: 'Skill Worlds'),
                softWrap: true,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: tokens.textPrimary,
                ),
              ),
              _ModeToggleChip(
                leftLabel: context.tr('games.worlds_tab', fallback: 'Worlds'),
                rightLabel: context.tr('games.all_100_tab', fallback: 'All 100'),
                indigoAccent: indigoAccent,
                onRightTap: () {
                  onHaptic();
                  onSwitchToCatalog();
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (singleColumn)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < coreWorlds.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  GamesWorldCard(
                    category: coreWorlds[i],
                    stats: CategoryGamesLogic.getCategoryStats(
                      user,
                      coreWorlds[i].name,
                    ),
                    fullWidth: true,
                    onTap: () => openCategory(coreWorlds[i]),
                  ),
                ],
              ],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < coreWorlds.length; i += 2) ...[
                  if (i > 0) const SizedBox(height: 10),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: GamesWorldCard(
                            category: coreWorlds[i],
                            stats: CategoryGamesLogic.getCategoryStats(
                              user,
                              coreWorlds[i].name,
                            ),
                            onTap: () => openCategory(coreWorlds[i]),
                          ),
                        ),
                        const SizedBox(width: 10),
                        if (i + 1 < coreWorlds.length)
                          Expanded(
                            child: GamesWorldCard(
                              category: coreWorlds[i + 1],
                              stats: CategoryGamesLogic.getCategoryStats(
                                user,
                                coreWorlds[i + 1].name,
                              ),
                              onTap: () => openCategory(coreWorlds[i + 1]),
                            ),
                          )
                        else
                          const Spacer(),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          if (eliteWorld.isNotEmpty) ...[
            const SizedBox(height: 10),
            GamesWorldCard(
              category: eliteWorld.first,
              stats: CategoryGamesLogic.getCategoryStats(
                user,
                eliteWorld.first.name,
              ),
              fullWidth: true,
              onTap: () => openCategory(eliteWorld.first),
            ),
          ],
        ],
      ),
    );
  }
}

class _ModeToggleChip extends StatelessWidget {
  final String leftLabel;
  final String rightLabel;
  final Color indigoAccent;
  final VoidCallback onRightTap;

  const _ModeToggleChip({
    required this.leftLabel,
    required this.rightLabel,
    required this.indigoAccent,
    required this.onRightTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: tokens.border, width: 1.0),
      ),
      padding: const EdgeInsets.all(2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: indigoAccent,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(
              leftLabel,
              style: textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(7),
            onTap: onRightTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(
                rightLabel,
                style: textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: tokens.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
