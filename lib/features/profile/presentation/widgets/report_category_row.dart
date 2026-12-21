import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;

/// Clean hairline-divided pillar row inside [ReportCategoryMasteryCard].
class ReportCategoryRow extends StatelessWidget {
  final QuestType category;
  final CategoryProgressStats stats;

  const ReportCategoryRow({
    super.key,
    required this.category,
    required this.stats,
  });

  String _titleCase(String raw) {
    return raw
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final catTheme = LevelThemeHelper.getCategoryTheme(category.name);
    final accent = CategoryColors.accessibleAccent(
      LevelThemeHelper.getCategoryBaseColor(category.name),
      isDark: isDark,
    );
    final title = _titleCase(catTheme.title);
    final pct = (stats.progress * 100).round();
    final nf = NumberFormat.decimalPattern();

    return Semantics(
      button: true,
      label: '$title, $pct%, ${stats.completedLevels} of ${stats.totalLevels} levels, ${stats.earnedStars} stars',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().selection();
            GoRouter.maybeOf(context)?.push(
              '${AppRouter.categoryGamesRoute}?category=${Uri.encodeQueryComponent(category.serializedName)}',
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: isDark ? 0.16 : 0.10),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: accent.withValues(alpha: 0.25)),
                  ),
                  child: Icon(catTheme.icon, size: 18, color: accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              softWrap: true,
                              style: textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            '$pct%',
                            style: textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: accent,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      VowlProgressBar(
                        progress: stats.progress,
                        height: 5,
                        activeColor: accent,
                        semanticsLabel: '$title progress',
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${nf.format(stats.completedLevels)}/${nf.format(stats.totalLevels)} levels · ★ ${nf.format(stats.earnedStars)}',
                        softWrap: true,
                        style: textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: tokens.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  isRtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                  size: 18,
                  color: tokens.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
