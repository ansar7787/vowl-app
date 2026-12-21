import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/home/presentation/widgets/home_compact_reward_banner.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_reward_helper.dart';

/// Compact 1-row Clean Swiss Bento prize banner displayed at the top of Home
/// when the signed-in user genuinely placed Top 10 last week and has not yet
/// claimed their prize (`WeeklyLeagueRewardHelper.hasUnclaimedReward`).
class WeeklyLeagueRewardHomeCard extends StatefulWidget {
  final UserEntity user;

  const WeeklyLeagueRewardHomeCard({super.key, required this.user});

  @override
  State<WeeklyLeagueRewardHomeCard> createState() =>
      _WeeklyLeagueRewardHomeCardState();
}

class _WeeklyLeagueRewardHomeCardState
    extends State<WeeklyLeagueRewardHomeCard> {
  bool _isClaiming = false;

  Future<void> _handleClaim(
    int rank,
    int vipDays,
    int coins,
    String weekKey,
  ) async {
    if (_isClaiming) return;
    setState(() => _isClaiming = true);
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
    try {
      await WeeklyLeagueRewardHelper.claimReward(
        context: context,
        user: widget.user,
        rank: rank,
        vipDays: vipDays,
        coins: coins,
        weekKey: weekKey,
        showCelebrationDialog: true,
      );
    } finally {
      if (mounted) setState(() => _isClaiming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!WeeklyLeagueRewardHelper.hasUnclaimedReward(widget.user)) {
      return const SizedBox.shrink();
    }

    final isDark = context.isDark;
    final indigoInk = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberInk = isDark ? AppColors.amber400 : AppColors.amber600;

    final rank = widget.user.previousRank ?? 10;
    final vipDays = WeeklyLeagueRewardHelper.getVipDays(rank);
    final coins = WeeklyLeagueRewardHelper.getCoins(rank);
    final weekKey = WeeklyLeagueRewardHelper.getTargetWeekKey(widget.user);
    final prizeHeading = rank <= 3
        ? context.tr(
            'home.league_prize_rank_short',
            args: [rank.toString()],
            fallback: '#$rank WEEKLY PRIZE',
          )
        : context.tr(
            'home.league_prize_top10_short',
            args: [rank.toString()],
            fallback: '#$rank TOP 10 PRIZE',
          );
    final vipLabel = vipDays > 0
        ? context.tr(
            'home.league_vip_days',
            args: [vipDays.toString()],
            fallback: '${vipDays}d VIP',
          )
        : null;

    final Color iconColor = switch (rank) {
      1 => amberInk,
      2 => isDark ? AppColors.slate300 : AppColors.slate600,
      3 => amberInk,
      _ => indigoInk,
    };
    final IconData icon = switch (rank) {
      1 => LucideIcons.trophy,
      2 => LucideIcons.medal,
      3 => LucideIcons.award,
      _ => LucideIcons.zap,
    };

    return HomeCompactRewardBanner(
      badgeIcon: icon,
      badgeColor: iconColor,
      heading: prizeHeading,
      headingColor: rank <= 3 ? amberInk : indigoInk,
      coins: coins,
      secondaryIcon: Icons.workspace_premium_rounded,
      secondaryLabel: vipLabel,
      secondaryColor: indigoInk,
      ctaLabel: context.tr('home.claim_btn', fallback: 'Claim'),
      isClaiming: _isClaiming,
      onClaim: () => _handleClaim(rank, vipDays, coins, weekKey),
    );
  }
}
