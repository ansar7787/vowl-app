import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_reward_helper.dart';

/// Clean Swiss Bento 4-tier prize schedule (`#1`, `#2`, `#3`, `#4–10`).
class LeaguePrizeTiersView extends StatelessWidget {
  const LeaguePrizeTiersView({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;

    final tiers = <(String rankLabel, String title, int rank, Color color)>[
      ('#1', WeeklyLeagueRewardHelper.getRankTitle(1), 1, amberAccent),
      (
        '#2',
        WeeklyLeagueRewardHelper.getRankTitle(2),
        2,
        isDark ? AppColors.slate400 : AppColors.slate600,
      ),
      ('#3', WeeklyLeagueRewardHelper.getRankTitle(3), 3, const Color(0xFFB45309)),
      ('#4–10', WeeklyLeagueRewardHelper.getRankTitle(4), 4, indigoAccent),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.tr(
            'leaderboard.league_reset_rule',
            fallback: 'Top 10 learners each Sunday 23:59 UTC earn Coins & VIP passes.',
          ),
          softWrap: true,
          style: textTheme.bodySmall?.copyWith(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        for (int i = 0; i < tiers.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          Builder(
            builder: (context) {
              final (rankText, title, rank, color) = tiers[i];
              final vip = WeeklyLeagueRewardHelper.getVipDays(rank);
              final coins = WeeklyLeagueRewardHelper.getCoins(rank);
              return VowlBentoCard(
                borderRadius: 14,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    Container(
                      constraints: const BoxConstraints(minWidth: 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        rankText,
                        style: textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        softWrap: true,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (vip > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.bentoCompartment,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: tokens.border,
                                width: 1.0,
                              ),
                            ),
                            child: Text(
                              '${vip}d VIP',
                              style: textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: indigoAccent,
                              ),
                            ),
                          ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const VowlCoinIcon(size: 14),
                            const SizedBox(width: 3),
                            Text(
                              '$coins',
                              style: textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w900,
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
              );
            },
          ),
        ],
      ],
    );
  }
}
