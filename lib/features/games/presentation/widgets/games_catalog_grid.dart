import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/game_helper.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/games/presentation/utils/games_intent_filter.dart';
import 'package:vowl/features/games/presentation/widgets/games_catalog_tile.dart';
import 'package:vowl/features/games/presentation/widgets/games_category_inline_banner.dart';

/// Unified scannable Swiss Bento game catalog used for Search, All-100 Catalog,
/// Category filter, and Intent filter views (replaces legacy 1,565-line Library).
class GamesCatalogGrid extends StatelessWidget {
  final UserEntity user;
  final QuestType? selectedCategory;
  final GamesPlayIntent selectedIntent;
  final String searchQuery;
  final VoidCallback onHaptic;
  final VoidCallback onResetFilters;

  const GamesCatalogGrid({
    super.key,
    required this.user,
    required this.selectedCategory,
    required this.selectedIntent,
    required this.searchQuery,
    required this.onHaptic,
    required this.onResetFilters,
  });

  List<GameSubtype> _resolveGames(BuildContext context, bool isDark) {
    final base = GamesIntentFilter.filterGames(selectedIntent, user);
    final query = searchQuery.trim().toLowerCase();
    return base.where((s) {
      if (selectedCategory != null && s.category != selectedCategory) {
        return false;
      }
      if (query.isEmpty) return true;
      final meta = GameHelper.getGameMetadata(s, isDark: isDark);
      return meta.title.toLowerCase().contains(query) ||
          meta.categoryName.toLowerCase().contains(query) ||
          s.name.toLowerCase().contains(query);
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final games = _resolveGames(context, isDark);

    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final singleColumn =
        MediaQuery.sizeOf(context).width < 340 || scale >= 1.6;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (selectedCategory != null && searchQuery.trim().isEmpty)
            GamesCategoryInlineBanner(
              category: selectedCategory!,
              user: user,
              gamesCount: games.length,
              onHaptic: onHaptic,
              onClear: onResetFilters,
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr(
                        'games.matching_games_count',
                        args: [games.length.toString()],
                        fallback: '${games.length} Games',
                      ),
                      softWrap: true,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: tokens.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  if (selectedIntent != GamesPlayIntent.all ||
                      searchQuery.trim().isNotEmpty)
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        onHaptic();
                        onResetFilters();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Text(
                          context.tr('games.reset_filters', fallback: 'Reset'),
                          style: textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? AppColors.indigo400
                                : AppColors.indigo600,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (games.isEmpty)
            VowlBentoCard(
              borderRadius: 16,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.search_off_rounded,
                    size: 32,
                    color: tokens.textSecondary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr(
                      'quest_archive.no_results',
                      fallback: 'No matching quests found',
                    ),
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.tr(
                      'quest_archive.try_different_filter',
                      fallback: 'Try clearing your search or choosing All',
                    ),
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else if (singleColumn)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < games.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  GamesCatalogTile(
                    subtype: games[i],
                    user: user,
                    onTap: () => _openGame(context, games[i]),
                  ),
                ],
              ],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < games.length; i += 2) ...[
                  if (i > 0) const SizedBox(height: 10),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: GamesCatalogTile(
                            subtype: games[i],
                            user: user,
                            onTap: () => _openGame(context, games[i]),
                          ),
                        ),
                        const SizedBox(width: 10),
                        if (i + 1 < games.length)
                          Expanded(
                            child: GamesCatalogTile(
                              subtype: games[i + 1],
                              user: user,
                              onTap: () => _openGame(context, games[i + 1]),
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
        ],
      ),
    );
  }

  void _openGame(BuildContext context, GameSubtype subtype) {
    onHaptic();
    context.push(
      '${AppRouter.levelsRoute}?category=${Uri.encodeQueryComponent(subtype.category.serializedName)}&gameType=${Uri.encodeQueryComponent(subtype.name)}',
    );
  }
}
