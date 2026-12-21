import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/data/constants/curriculum_manifest.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/phases/phase_navigator.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/core/utils/game_helper.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/resume_target_resolver.dart';
import 'package:vowl/core/utils/toll_gate_helper.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Compact inline category telemetry & 1-tap `Play` bar shown when a single
/// category is selected inside [GamesCatalogGrid].
class GamesCategoryInlineBanner extends StatelessWidget {
  final QuestType category;
  final UserEntity user;
  final int gamesCount;
  final VoidCallback onHaptic;
  final VoidCallback onClear;

  const GamesCategoryInlineBanner({
    super.key,
    required this.category,
    required this.user,
    required this.gamesCount,
    required this.onHaptic,
    required this.onClear,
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
    final stats = CategoryGamesLogic.getCategoryStats(user, category.name);
    final catGames = CategoryGamesLogic.getGamesForCategory(category.name);
    final nextGame = catGames.isEmpty
        ? null
        : catGames.firstWhere(
            (g) =>
                (user.completedLevels[g.name] ?? const <int>[]).length <
                CurriculumManifest.getLevels(g.name),
            orElse: () => catGames.first,
          );
    final nextLevel = nextGame == null
        ? 1
        : ResumeTargetResolver.resolveNextLevel(
            user.completedLevels[nextGame.name] ?? const <int>[],
            CurriculumManifest.getLevels(nextGame.name),
          );

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: VowlBentoCard(
        borderRadius: 16,
        padding: const EdgeInsets.all(12),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  GameHelper.toDisplayTitleCase(
                    GameHelper.getCategoryForSubtype(
                      nextGame ?? GameSubtype.flashcards,
                    ),
                  ),
                  softWrap: true,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  context.tr(
                    'games.inline_banner_stats',
                    args: [
                      '${stats.completedLevels}',
                      '${stats.totalLevels}',
                      '$gamesCount',
                    ],
                    fallback:
                        '${stats.completedLevels}/${stats.totalLevels} Lvls · $gamesCount games',
                  ),
                  softWrap: true,
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (nextGame != null) ...[
                  VowlBentoButton(
                    label: context.tr('games.start_play', fallback: 'Play'),
                    expandWidth: false,
                    minHeight: 38,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    backgroundColor: accent,
                    onTap: () {
                      onHaptic();
                      if (TollGateHelper.handleTollGateIfNeeded(
                        context: context,
                        user: user,
                        gameType: nextGame.name,
                        level: nextLevel,
                      )) {
                        return;
                      }
                      context.push(
                        PhaseNavigator.resolveEntryRoute(
                          user: user,
                          category: nextGame.category.serializedName,
                          gameType: nextGame.name,
                          level: nextLevel,
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 6),
                ],
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    onHaptic();
                    onClear();
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: tokens.bentoCompartment,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: tokens.border, width: 1.0),
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: tokens.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
