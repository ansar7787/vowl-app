import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/data/constants/curriculum_manifest.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/phases/phase_navigator.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/core/utils/game_helper.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/resume_target_resolver.dart';
import 'package:vowl/core/utils/toll_gate_helper.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/games/presentation/widgets/games_catalog_tile.dart';
import 'package:vowl/features/home/presentation/widgets/category_games_header.dart';
import 'package:vowl/features/home/presentation/widgets/category_telemetry_banner.dart';
import 'package:vowl/features/home/presentation/widgets/home_load_error_view.dart';

/// Clean-Slate 2027 Swiss Bento Category Hub (`/category-games?category=...`).
class CategoryGamesPage extends StatefulWidget {
  final String categoryId;

  const CategoryGamesPage({super.key, required this.categoryId});

  @override
  State<CategoryGamesPage> createState() => _CategoryGamesPageState();
}

class _CategoryGamesPageState extends State<CategoryGamesPage> {
  CategoryFilterMode _filter = CategoryFilterMode.all;

  void _haptic() {
    try {
      if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().light();
    } catch (_) {}
  }

  List<GameSubtype> _applyFilter(List<GameSubtype> games, UserEntity user) {
    switch (_filter) {
      case CategoryFilterMode.all:
        return games;
      case CategoryFilterMode.needsStars:
        return games.where((g) {
          final total = CurriculumManifest.getLevels(g.name);
          final ratings = user.starRatings[g.name] ?? const <String, int>{};
          for (final e in ratings.entries) {
            final lvl = int.tryParse(e.key);
            if (lvl != null && lvl >= 1 && lvl <= total && e.value < 3) {
              return true;
            }
          }
          return false;
        }).toList(growable: false);
      case CategoryFilterMode.unstarted:
        return games.where((g) {
          final cleared = user.completedLevels[g.name] ?? const <int>[];
          return cleared.isEmpty;
        }).toList(growable: false);
    }
  }

  ({GameSubtype subtype, int nextLevel})? _findNextToPlay(
    List<GameSubtype> games,
    UserEntity user,
  ) {
    for (final g in games) {
      final total = CurriculumManifest.getLevels(g.name);
      final cleared = user.completedLevels[g.name] ?? const <int>[];
      final count = ResumeTargetResolver.countValidCleared(cleared, total);
      if (total > 0 && count < total) {
        return (
          subtype: g,
          nextLevel: ResumeTargetResolver.resolveNextLevel(cleared, total),
        );
      }
    }
    if (games.isNotEmpty) return (subtype: games.first, nextLevel: 1);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final catTheme = LevelThemeHelper.getCategoryTheme(
      widget.categoryId,
      isDark: isDark,
    );
    final accent = CategoryColors.accessibleAccent(
      catTheme.primaryColor,
      isDark: isDark,
    );
    final allGames = CategoryGamesLogic.getGamesForCategory(widget.categoryId);
    final title = allGames.isNotEmpty
        ? GameHelper.toDisplayTitleCase(
            GameHelper.getCategoryForSubtype(allGames.first),
          )
        : GameHelper.toDisplayTitleCase(widget.categoryId);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          final user = state.user;
          if (user == null) return const HomeLoadErrorView();

          final stats = CategoryGamesLogic.getCategoryStats(
            user,
            widget.categoryId,
          );
          final nextTarget = _findNextToPlay(allGames, user);
          final filtered = _applyFilter(allGames, user);
          final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final singleColumn =
              MediaQuery.sizeOf(context).width < 340 || scale >= 1.6;
          final bottomClearance = MediaQuery.paddingOf(context).bottom + 24.0;

          return SafeArea(
            bottom: false,
            child: Column(
              children: [
                CategoryGamesTopBar(
                  title: title,
                  gameCount: allGames.length,
                  onBack: () {
                    _haptic();
                    final router = GoRouter.maybeOf(context);
                    if (router != null && router.canPop()) {
                      router.pop();
                    } else {
                      Navigator.of(context).maybePop();
                    }
                  },
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: EdgeInsets.fromLTRB(16, 12, 16, bottomClearance),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        CategoryTelemetryBanner(
                          title: title,
                          icon: catTheme.icon,
                          accent: accent,
                          stats: stats,
                          continueLabel: nextTarget == null
                              ? null
                              : '${GameHelper.getGameMetadata(nextTarget.subtype, isDark: isDark).title} · Lv.${nextTarget.nextLevel}',
                          onContinueTap: nextTarget == null
                              ? null
                              : () {
                                  _haptic();
                                  if (TollGateHelper.handleTollGateIfNeeded(
                                    context: context,
                                    user: user,
                                    gameType: nextTarget.subtype.name,
                                    level: nextTarget.nextLevel,
                                  )) {
                                    return;
                                  }
                                  context.push(
                                    PhaseNavigator.resolveEntryRoute(
                                      user: user,
                                      category: nextTarget
                                          .subtype
                                          .category
                                          .serializedName,
                                      gameType: nextTarget.subtype.name,
                                      level: nextTarget.nextLevel,
                                    ),
                                  );
                                },
                        ),
                        const SizedBox(height: 12),
                        CategoryGamesFilterRow(
                          selected: _filter,
                          accent: accent,
                          onSelect: (mode) {
                            _haptic();
                            setState(() => _filter = mode);
                          },
                        ),
                        const SizedBox(height: 12),
                        if (filtered.isEmpty)
                          VowlBentoCard(
                            borderRadius: 16,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 28,
                            ),
                            child: Text(
                              context.tr(
                                'quest_archive.no_results',
                                fallback: 'No matching games in this filter',
                              ),
                              textAlign: TextAlign.center,
                              softWrap: true,
                              style: textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: tokens.textSecondary,
                              ),
                            ),
                          )
                        else if (singleColumn)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (int i = 0; i < filtered.length; i++) ...[
                                if (i > 0) const SizedBox(height: 10),
                                GamesCatalogTile(
                                  subtype: filtered[i],
                                  user: user,
                                  onTap: () => _openLevels(filtered[i]),
                                ),
                              ],
                            ],
                          )
                        else
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (int i = 0; i < filtered.length; i += 2) ...[
                                if (i > 0) const SizedBox(height: 10),
                                IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(
                                        child: GamesCatalogTile(
                                          subtype: filtered[i],
                                          user: user,
                                          onTap: () =>
                                              _openLevels(filtered[i]),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      if (i + 1 < filtered.length)
                                        Expanded(
                                          child: GamesCatalogTile(
                                            subtype: filtered[i + 1],
                                            user: user,
                                            onTap: () =>
                                                _openLevels(filtered[i + 1]),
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
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openLevels(GameSubtype subtype) {
    _haptic();
    context.push(
      '${AppRouter.levelsRoute}?category=${Uri.encodeQueryComponent(subtype.category.serializedName)}&gameType=${Uri.encodeQueryComponent(subtype.name)}',
    );
  }
}
