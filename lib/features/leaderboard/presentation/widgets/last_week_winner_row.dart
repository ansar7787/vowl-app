import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_reward_helper.dart';

/// Compact Top-10 winner row inside [LastWeekWinnersBottomSheet].
class LastWeekWinnerRow extends StatelessWidget {
  final Map<String, dynamic> winner;
  final bool isMe;

  const LastWeekWinnerRow({
    super.key,
    required this.winner,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    final rank = (winner['rank'] as num?)?.toInt() ?? 10;
    final name = (winner['displayName'] as String?) ?? 'Learner';
    final photoUrl = winner['photoUrl'] as String?;
    final weeklyXp = (winner['weeklyXp'] as num?)?.toInt() ?? 0;
    final vip = WeeklyLeagueRewardHelper.getVipDays(rank);
    final coins = WeeklyLeagueRewardHelper.getCoins(rank);

    final Color rankColor = rank == 1
        ? amberAccent
        : (rank == 2
              ? (isDark ? AppColors.slate400 : AppColors.slate600)
              : (rank == 3 ? const Color(0xFFB45309) : indigoAccent));

    return VowlBentoCard(
      borderRadius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      backgroundColor: isMe ? tokens.brandTint : tokens.surface,
      borderColor: isMe ? indigoAccent : tokens.border,
      borderWidth: isMe ? 1.5 : 1.0,
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: rank <= 3 ? rankColor : tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(8),
              border: rank <= 3
                  ? null
                  : Border.all(color: tokens.border, width: 1.0),
            ),
            alignment: Alignment.center,
            child: Text(
              '#$rank',
              style: textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w900,
                color: rank <= 3 ? Colors.white : tokens.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 10),
          UserAvatar(photoUrl: photoUrl, size: 34),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name,
                  softWrap: true,
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: tokens.textPrimary,
                    height: 1.15,
                  ),
                ),
                Text(
                  '$weeklyXp XP',
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (vip > 0)
                Text(
                  '${vip}d VIP',
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: indigoAccent,
                  ),
                ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const VowlCoinIcon(size: 13),
                  const SizedBox(width: 3),
                  Text(
                    '$coins',
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: tokens.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
