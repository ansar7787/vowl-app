import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_compact_reward_banner.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_reward_helper.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/weekly_league_champion_dialog.dart';

/// Shared DRY 1-row Clean Swiss Bento Weekly Prize banner used across Home (`/home`),
/// Leaderboard (`/ranks`), and the Winners/Prize Tiers bottom sheet.
/// Matches heading and Claim CTA to `amberInk` (`amber600` Light / `amber400` Dark)
/// with pure white CTA text, flipping to an Emerald `Claimed` receipt on claim.
class WeeklyLeagueRewardBanner extends StatefulWidget {
  final UserEntity user;
  final EdgeInsetsGeometry padding;
  final int? rankOverride;
  final String? weekKeyOverride;
  final bool forceClaimed;
  final bool keepClaimedVisible;
  final Future<bool> Function(int rank, int vipDays, int coins, String weekKey)?
  onClaimOverride;

  const WeeklyLeagueRewardBanner({
    super.key,
    required this.user,
    this.padding = const EdgeInsets.fromLTRB(16, 10, 16, 0),
    this.rankOverride,
    this.weekKeyOverride,
    this.forceClaimed = false,
    this.keepClaimedVisible = false,
    this.onClaimOverride,
  });

  @override
  State<WeeklyLeagueRewardBanner> createState() =>
      _WeeklyLeagueRewardBannerState();
}

class _WeeklyLeagueRewardBannerState extends State<WeeklyLeagueRewardBanner> {
  bool _isClaiming = false;
  bool _justClaimed = false;
  bool _dismissedAfterClaim = false;
  Timer? _hideTimer;

  @override
  void didUpdateWidget(covariant WeeklyLeagueRewardBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.id != widget.user.id) {
      _hideTimer?.cancel();
      _isClaiming = false;
      _justClaimed = false;
      _dismissedAfterClaim = false;
    }
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  Future<void> _handleClaim(
    int rank,
    int vipDays,
    int coins,
    String weekKey,
  ) async {
    if (_isClaiming || _justClaimed || widget.forceClaimed) return;
    setState(() => _isClaiming = true);
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
    var ok = false;
    try {
      if (widget.onClaimOverride != null) {
        ok = await widget.onClaimOverride!(rank, vipDays, coins, weekKey);
      } else {
        ok = await WeeklyLeagueRewardHelper.claimReward(
          context: context,
          user: widget.user,
          rank: rank,
          vipDays: vipDays,
          coins: coins,
          weekKey: weekKey,
          showCelebrationDialog: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isClaiming = false;
          if (ok) _justClaimed = true;
        });
        if (ok &&
            !widget.keepClaimedVisible &&
            !VowlMotion.lowAnimationModeOverride.value) {
          _hideTimer?.cancel();
          _hideTimer = Timer(const Duration(seconds: 8), () {
            if (mounted) setState(() => _dismissedAfterClaim = true);
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isClaimedState = widget.forceClaimed || _justClaimed;
    final hasUnclaimed =
        widget.rankOverride != null ||
        WeeklyLeagueRewardHelper.hasUnclaimedReward(widget.user);
    if ((!hasUnclaimed && !isClaimedState) || _dismissedAfterClaim) {
      return const SizedBox.shrink();
    }

    final tokens = context.tokens;
    final isDark = context.isDark;
    final indigoInk = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberInk = isDark ? AppColors.amber400 : AppColors.amber600;
    final goldTintBg = Color.alphaBlend(
      amberInk.withValues(alpha: isDark ? 0.09 : 0.06),
      tokens.surface,
    );
    final goldBorder = amberInk.withValues(alpha: isDark ? 0.42 : 0.38);
    final goldBadgeBg = amberInk.withValues(alpha: isDark ? 0.16 : 0.12);
    final ctaBg = amberInk;

    final rank = widget.rankOverride ?? widget.user.previousRank ?? 10;
    final vipDays = WeeklyLeagueRewardHelper.getVipDays(rank);
    final coins = WeeklyLeagueRewardHelper.getCoins(rank);
    final weekKey =
        widget.weekKeyOverride ?? WeeklyLeagueRewardHelper.getTargetWeekKey(widget.user);
    final prizeHeading = isClaimedState
        ? context.tr(
            'home.league_prize_claimed_heading',
            args: [rank.toString()],
            fallback: '#$rank PRIZE CLAIMED',
          )
        : (rank <= 3
              ? context.tr(
                  'home.league_prize_rank_short',
                  args: [rank.toString()],
                  fallback: '#$rank WEEKLY PRIZE',
                )
              : context.tr(
                  'home.league_prize_top10_short',
                  args: [rank.toString()],
                  fallback: '#$rank TOP 10 PRIZE',
                ));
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
      _ => amberInk,
    };
    final IconData icon = switch (rank) {
      1 => LucideIcons.trophy,
      2 => LucideIcons.medal,
      3 => LucideIcons.award,
      _ => LucideIcons.zap,
    };

    return VowlCompactRewardBanner(
      padding: widget.padding,
      badgeIcon: icon,
      badgeColor: iconColor,
      badgeBackgroundColor: goldBadgeBg,
      badgeBorderColor: goldBorder,
      cardBackgroundColor: goldTintBg,
      cardBorderColor: goldBorder,
      ctaBackgroundColor: ctaBg,
      ctaForegroundColor: Colors.white,
      heading: prizeHeading,
      headingColor: amberInk,
      coins: coins,
      secondaryIcon: Icons.workspace_premium_rounded,
      secondaryLabel: vipLabel,
      secondaryColor: indigoInk,
      ctaLabel: context.tr('home.claim_btn', fallback: 'Claim'),
      claimedLabel: context.tr('home.claimed_badge', fallback: 'Claimed'),
      isClaiming: _isClaiming,
      isClaimed: isClaimedState,
      onClaim: () => _handleClaim(rank, vipDays, coins, weekKey),
      onClaimedTap: () {
        if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().selection();
        WeeklyLeagueChampionDialog.show(
          context: context,
          user: widget.user,
          rank: rank,
          vipDays: vipDays,
          coins: coins,
          weekKey: weekKey,
          isAlreadyClaimed: true,
        );
      },
    );
  }
}
