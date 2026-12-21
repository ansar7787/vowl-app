import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/profile/domain/utils/profile_rank_helper.dart';

/// Live English learning telemetry card on `/profile` (`<= 195` lines).
///
/// Displays `Levels Cleared`, `Stars Earned`, and `Top Skill %` bound directly
/// to [UserEntity] data and links to the full Learning Report.
class ProfileLearningMatrix extends StatelessWidget {
  final UserEntity user;
  final VoidCallback onHaptic;

  const ProfileLearningMatrix({
    super.key,
    required this.user,
    required this.onHaptic,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;

    final stars = ProfileRankHelper.countGameplayStars(user);
    final topSkill = ProfileRankHelper.resolveTopSkill(user);
    final topColor = CategoryColors.accessibleAccent(
      CategoryColors.forCategory(topSkill.categoryId),
      isDark: isDark,
    );
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final compactStack =
        MediaQuery.sizeOf(context).width < 340 || scale >= 1.6;

    return VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(14),
      onTap: () {
        onHaptic();
        context.push(AppRouter.progressDashboardRoute);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.insights_rounded, size: 16, color: emeraldAccent),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  context.tr(
                    'profile.learning_report',
                    fallback: 'English Progress',
                  ),
                  softWrap: true,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
              Text(
                context.tr('profile.full_report_cta', fallback: 'Report ›'),
                style: textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: indigoAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: tokens.border, width: 1.0),
            ),
            child: compactStack
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _MetricBlock(
                        label: context.tr(
                          'profile.levels_cleared',
                          fallback: 'Levels Cleared',
                        ),
                        value: CategoryGamesLogic.formatNumber(
                          user.totalLevelsCompleted,
                        ),
                        color: indigoAccent,
                      ),
                      Divider(height: 14, thickness: 1, color: tokens.divider),
                      _MetricBlock(
                        label: context.tr(
                          'profile.stars_earned',
                          fallback: 'Stars Earned',
                        ),
                        value: CategoryGamesLogic.formatNumber(stars),
                        color: amberAccent,
                      ),
                      Divider(height: 14, thickness: 1, color: tokens.divider),
                      _MetricBlock(
                        label: context.tr(
                          'profile.top_skill',
                          fallback: 'Top Skill',
                        ),
                        value: topSkill.percent > 0
                            ? '${topSkill.label} ${topSkill.percent}%'
                            : topSkill.label,
                        color: topColor,
                      ),
                    ],
                  )
                : IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 2,
                          child: _MetricBlock(
                            label: context.tr(
                              'profile.levels_cleared',
                              fallback: 'Levels',
                            ),
                            value: CategoryGamesLogic.formatNumber(
                              user.totalLevelsCompleted,
                            ),
                            color: indigoAccent,
                          ),
                        ),
                        VerticalDivider(
                          width: 12,
                          thickness: 1,
                          color: tokens.divider,
                        ),
                        Expanded(
                          flex: 2,
                          child: _MetricBlock(
                            label: context.tr(
                              'profile.stars_earned',
                              fallback: 'Stars',
                            ),
                            value: '$stars ★',
                            color: amberAccent,
                          ),
                        ),
                        VerticalDivider(
                          width: 12,
                          thickness: 1,
                          color: tokens.divider,
                        ),
                        Expanded(
                          flex: 3,
                          child: _MetricBlock(
                            label: context.tr(
                              'profile.top_skill',
                              fallback: 'Top Skill',
                            ),
                            value: topSkill.percent > 0
                                ? '${topSkill.label} ${topSkill.percent}%'
                                : context.tr(
                                    'profile.starting_out',
                                    fallback: 'Start ›',
                                  ),
                            color: topColor,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _MetricBlock extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MetricBlock({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          label,
          softWrap: true,
          style: textTheme.labelSmall?.copyWith(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          softWrap: true,
          style: textTheme.labelLarge?.copyWith(
            color: color,
            fontWeight: FontWeight.w900,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
