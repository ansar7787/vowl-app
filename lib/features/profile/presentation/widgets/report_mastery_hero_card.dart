import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/home/presentation/widgets/home_skill_pulse_resolver.dart';
import 'package:vowl/features/profile/domain/utils/profile_rank_helper.dart';

/// Curriculum mastery hero with clean 2-column Strongest vs Focus Skill telemetry.
class ReportMasteryHeroCard extends StatelessWidget {
  final UserEntity user;
  const ReportMasteryHeroCard({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    int totalCleared = 0;
    int totalMax = 0;
    int totalStars = 0;
    int startedPillars = 0;

    for (final cat in QuestType.values) {
      final stats = CategoryGamesLogic.getCategoryStats(user, cat.serializedName);
      totalCleared += stats.completedLevels;
      totalMax += stats.totalLevels;
      totalStars += stats.earnedStars;
      if (stats.completedLevels > 0) startedPillars++;
    }

    final overallProgress = totalMax > 0 ? (totalCleared / totalMax).clamp(0.0, 1.0) : 0.0;
    final overallPercent = (overallProgress * 100).toStringAsFixed(1);
    final rankLabel = CategoryGamesLogic.getRank(context, overallProgress);
    final topSkill = ProfileRankHelper.resolveTopSkill(user);
    final weakest = WeakestSkillPillar.resolve(context, user);
    final nf = NumberFormat.decimalPattern();

    return VowlBentoCard(
      padding: EdgeInsets.zero,
      borderRadius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: emeraldAccent.withValues(alpha: isDark ? 0.16 : 0.10),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: emeraldAccent.withValues(alpha: 0.28)),
                      ),
                      child: Icon(LucideIcons.graduationCap, color: emeraldAccent, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                context.tr('report.total_mastery', fallback: 'CURRICULUM MASTERY'),
                                softWrap: true,
                                style: textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: tokens.textSecondary,
                                  letterSpacing: 1.1,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: emeraldAccent.withValues(alpha: isDark ? 0.18 : 0.10),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  rankLabel,
                                  style: textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: emeraldAccent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '$overallPercent%',
                            softWrap: true,
                            style: textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                              letterSpacing: -0.4,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                VowlProgressBar(
                  progress: overallProgress,
                  height: 8,
                  activeColor: emeraldAccent,
                  semanticsLabel: 'Overall curriculum mastery $overallPercent%',
                ),
                const SizedBox(height: 8),
                Text(
                  '${nf.format(totalCleared)} / ${nf.format(totalMax)} levels · ★ ${nf.format(totalStars)} · $startedPillars/9 pillars active',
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
          Divider(height: 1, thickness: 1, color: tokens.border),
          Container(
            color: tokens.bentoCompartment,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => GoRouter.maybeOf(context)?.push(
                        '${AppRouter.categoryGamesRoute}?category=${Uri.encodeQueryComponent(topSkill.categoryId)}',
                      ),
                      child: _FocusSplitCell(
                        eyebrow: context.tr('report.strongest_skill', fallback: 'STRONGEST'),
                        title: topSkill.label,
                        stat: '${topSkill.percent}% mastery',
                        accent: emeraldAccent,
                        isRtl: isRtl,
                      ),
                    ),
                  ),
                  VerticalDivider(width: 1, thickness: 1, color: tokens.border),
                  Expanded(
                    child: InkWell(
                      onTap: () => GoRouter.maybeOf(context)?.push(
                        '${AppRouter.categoryGamesRoute}?category=${Uri.encodeQueryComponent(weakest.questType.serializedName)}',
                      ),
                      child: _FocusSplitCell(
                        eyebrow: context.tr('report.focus_skill', fallback: 'FOCUS SKILL'),
                        title: weakest.label,
                        stat: '${weakest.percent}% mastery',
                        accent: weakest.percent == 0 ? amberAccent : indigoAccent,
                        isRtl: isRtl,
                      ),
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

class _FocusSplitCell extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String stat;
  final Color accent;
  final bool isRtl;

  const _FocusSplitCell({
    required this.eyebrow,
    required this.title,
    required this.stat,
    required this.accent,
    required this.isRtl,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  eyebrow,
                  softWrap: true,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: accent,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              Icon(
                isRtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                size: 15,
                color: accent,
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            title,
            softWrap: true,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
          ),
          Text(
            stat,
            softWrap: true,
            style: textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: tokens.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
