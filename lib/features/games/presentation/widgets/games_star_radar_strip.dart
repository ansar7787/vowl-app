import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/phases/phase_navigator.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/game_helper.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/toll_gate_helper.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/games/presentation/utils/games_intent_filter.dart';

/// Compact horizontal `3★ Radar` strip rendered only when the user has
/// cleared levels rated `1★` or `2★` ready for 3-star perfection.
class GamesStarRadarStrip extends StatelessWidget {
  final UserEntity user;
  final VoidCallback onHaptic;

  const GamesStarRadarStrip({
    super.key,
    required this.user,
    required this.onHaptic,
  });

  @override
  Widget build(BuildContext context) {
    final targets = GamesIntentFilter.findStarHuntTargets(user, limit: 8);
    if (targets.isEmpty) return const SizedBox.shrink();

    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final cardHeight = (76 * scale.clamp(1.0, 1.65)).roundToDouble();
    final cardWidth = (174 * scale.clamp(1.0, 1.35)).roundToDouble();

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(Icons.star_rounded, size: 16, color: amberAccent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    context.tr('games.star_radar_title', fallback: '3★ Radar'),
                    softWrap: true,
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.bentoCompartment,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: tokens.border, width: 1.0),
                  ),
                  child: Text(
                    '${targets.length}',
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: amberAccent,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: cardHeight,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: targets.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final target = targets[index];
                final meta = GameHelper.getGameMetadata(
                  target.subtype,
                  isDark: isDark,
                );
                final catAccent = CategoryColors.accessibleAccent(
                  CategoryColors.forCategory(target.subtype.category.name),
                  isDark: isDark,
                );
                return SizedBox(
                  width: cardWidth,
                  child: VowlBentoCard(
                    borderRadius: 14,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 9,
                    ),
                    onTap: () {
                      onHaptic();
                      if (TollGateHelper.handleTollGateIfNeeded(
                        context: context,
                        user: user,
                        gameType: target.subtype.name,
                        level: target.level,
                      )) {
                        return;
                      }
                      context.push(
                        PhaseNavigator.resolveEntryRoute(
                          user: user,
                          category: target.subtype.category.serializedName,
                          gameType: target.subtype.name,
                          level: target.level,
                        ),
                      );
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: catAccent,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                meta.title,
                                softWrap: true,
                                style: textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: tokens.textPrimary,
                                  height: 1.15,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              context.tr(
                                'quest_archive.level',
                                args: [target.level.toString()],
                                fallback: 'Lv.${target.level}',
                              ),
                              style: textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: tokens.textSecondary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (int s = 1; s <= 3; s++)
                                  Icon(
                                    Icons.star_rounded,
                                    size: 14,
                                    color: s <= target.currentStars
                                        ? amberAccent
                                        : tokens.divider,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
