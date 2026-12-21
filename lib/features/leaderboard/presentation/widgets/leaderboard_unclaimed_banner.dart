import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_reward_helper.dart';

/// Compact conditional 1-row banner rendered ONLY when the user has an unclaimed
/// weekly Top-10 prize waiting.
class LeaderboardUnclaimedBanner extends StatelessWidget {
  final UserEntity user;
  final bool isClaiming;
  final Future<void> Function(int rank, int vipDays, int coins, String weekKey)
  onClaim;

  const LeaderboardUnclaimedBanner({
    super.key,
    required this.user,
    required this.isClaiming,
    required this.onClaim,
  });

  @override
  Widget build(BuildContext context) {
    if (!WeeklyLeagueRewardHelper.hasUnclaimedReward(user)) {
      return const SizedBox.shrink();
    }

    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final rank = user.previousRank ?? 10;
    final vipDays = WeeklyLeagueRewardHelper.getVipDays(rank);
    final coins = WeeklyLeagueRewardHelper.getCoins(rank);
    final weekKey = WeeklyLeagueRewardHelper.getTargetWeekKey(user);
    final summary = WeeklyLeagueRewardHelper.getPrizeSummary(rank);

    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackAction = MediaQuery.sizeOf(context).width < 360 || scale >= 1.5;

    final infoRow = Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: amberAccent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: const Icon(
            Icons.emoji_events_rounded,
            size: 18,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.tr(
                  'leaderboard.unclaimed_rank_title',
                  args: ['$rank'],
                  fallback: 'Last Week · Rank #$rank',
                ),
                softWrap: true,
                style: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: tokens.textPrimary,
                ),
              ),
              Text(
                summary,
                softWrap: true,
                style: textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: amberAccent,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final claimBtn = VowlBentoButton(
      label: isClaiming ? '...' : context.tr('store.claim', fallback: 'Claim'),
      expandWidth: stackAction,
      minHeight: 36,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      backgroundColor: amberAccent,
      onTap: isClaiming ? null : () => onClaim(rank, vipDays, coins, weekKey),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: VowlBentoCard(
        borderRadius: 16,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        borderColor: amberAccent,
        child: stackAction
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [infoRow, const SizedBox(height: 10), claimBtn],
              )
            : Row(
                children: [
                  Expanded(child: infoRow),
                  const SizedBox(width: 10),
                  claimBtn,
                ],
              ),
      ),
    );
  }
}
