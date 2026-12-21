import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Compact Clean Swiss Bento telemetry + 1-tap `Continue` card for
/// [CategoryGamesPage].
class CategoryTelemetryBanner extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accent;
  final CategoryProgressStats stats;
  final String? continueLabel;
  final VoidCallback? onContinueTap;

  const CategoryTelemetryBanner({
    super.key,
    required this.title,
    required this.icon,
    required this.accent,
    required this.stats,
    this.continueLabel,
    this.onContinueTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final pct = (stats.progress * 100).round();
    final rank = CategoryGamesLogic.getRank(context, stats.progress);

    return VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tokens.bentoCompartment,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: tokens.border, width: 1.0),
                ),
                child: Icon(icon, size: 20, color: accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          title,
                          softWrap: true,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: tokens.textPrimary,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.bentoCompartment,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: tokens.border, width: 1.0),
                          ),
                          child: Text(
                            rank,
                            style: textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w900,
                              color: accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 10,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '${stats.completedLevels}/${stats.totalLevels} Lvls',
                          style: textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: tokens.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.star_rounded,
                              size: 14,
                              color: amberAccent,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${stats.earnedStars}/${stats.maxPossibleStars}',
                              style: textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: tokens.textPrimary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: VowlProgressBar(
                  progress: stats.progress,
                  height: 5,
                  activeColor: accent,
                  trackColor: tokens.divider,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '$pct%',
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: accent,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          if (continueLabel != null && onContinueTap != null) ...[
            const SizedBox(height: 12),
            VowlBentoButton(
              label: continueLabel!,
              backgroundColor: accent,
              trailingIcon: Icons.play_arrow_rounded,
              minHeight: 44,
              onTap: onContinueTap,
            ),
          ] else if (stats.progress >= 1.0) ...[
            const SizedBox(height: 8),
            Text(
              context.tr(
                'category_games.perfect',
                fallback: 'All levels mastered',
              ),
              style: textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: isDark ? AppColors.emerald400 : AppColors.emerald600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
