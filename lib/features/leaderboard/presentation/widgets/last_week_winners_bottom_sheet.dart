import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_reward_helper.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_winners_resolver.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/last_week_winner_row.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/last_week_winners_header.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/league_prize_tiers_view.dart';

/// Unified Clean Swiss Bento sheet housing `Last Week Winners` (ranks 1–10)
/// and `Prize Tiers` (`<= 240` lines).
class LastWeekWinnersBottomSheet extends StatefulWidget {
  final List<Map<String, dynamic>> winners;
  final List<UserEntity>? allUsers;
  final UserEntity? currentUser;
  final String? weekKey;
  final int initialTabIndex;
  final Future<void> Function(int rank, int vipDays, int coins, String weekKey)?
  onClaimReward;

  const LastWeekWinnersBottomSheet({
    super.key,
    required this.winners,
    this.allUsers,
    this.currentUser,
    this.weekKey,
    this.initialTabIndex = 0,
    this.onClaimReward,
  });

  static Future<void> show({
    required BuildContext context,
    required List<Map<String, dynamic>> winners,
    List<UserEntity>? allUsers,
    UserEntity? currentUser,
    String? weekKey,
    int initialTabIndex = 0,
    Future<void> Function(int rank, int vipDays, int coins, String weekKey)?
    onClaimReward,
  }) {
    if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().selection();
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LastWeekWinnersBottomSheet(
        winners: winners,
        allUsers: allUsers,
        currentUser: currentUser,
        weekKey: weekKey,
        initialTabIndex: initialTabIndex,
        onClaimReward: onClaimReward,
      ),
    );
  }

  @override
  State<LastWeekWinnersBottomSheet> createState() =>
      _LastWeekWinnersBottomSheetState();
}

class _LastWeekWinnersBottomSheetState
    extends State<LastWeekWinnersBottomSheet> {
  late int _tabIndex = widget.initialTabIndex.clamp(0, 1);
  bool _isClaiming = false;
  final Set<String> _locallyClaimedWeekKeys = {};

  Future<void> _handleClaim(
    BuildContext context,
    UserEntity user,
    int rank,
    int vipDays,
    int coins,
    String targetWeekKey,
  ) async {
    if (_isClaiming) return;
    setState(() => _isClaiming = true);
    if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().selection();
    try {
      bool ok = true;
      if (widget.onClaimReward != null) {
        await widget.onClaimReward!(rank, vipDays, coins, targetWeekKey);
      } else {
        ok = await WeeklyLeagueRewardHelper.claimReward(
          context: context,
          user: user,
          rank: rank,
          vipDays: vipDays,
          coins: coins,
          weekKey: targetWeekKey,
        );
      }
      if (ok && mounted) setState(() => _locallyClaimedWeekKeys.add(targetWeekKey));
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isClaiming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;

    UserEntity? effectiveUser = widget.currentUser;
    try {
      final blocUser = context.watch<AuthBloc>().state.user;
      if (blocUser != null) effectiveUser = blocUser;
    } catch (_) {}

    final now = DateTime.now();
    final prevWeekKey = WeeklyLeagueRewardHelper.getPreviousWeekKey(now);
    final resolvedWeekKey =
        widget.weekKey ?? WeeklyLeagueRewardHelper.getTargetWeekKey(effectiveUser, now);

    final top10 = WeeklyLeagueWinnersResolver.resolveTop10(
      cachedWinners: widget.winners,
      allUsers: widget.allUsers,
      currentUser: effectiveUser,
      resolvedWeekKey: resolvedWeekKey,
      prevWeekKey: prevWeekKey,
    );

    final myWinnerIdx = effectiveUser == null
        ? -1
        : top10.indexWhere((w) => w['id'] == effectiveUser!.id);
    final int? myEligibleRank = myWinnerIdx >= 0
        ? (top10[myWinnerIdx]['rank'] as num?)?.toInt()
        : (WeeklyLeagueRewardHelper.hasUnclaimedReward(effectiveUser, now)
              ? effectiveUser?.previousRank
              : null);
    final alreadyClaimed =
        effectiveUser != null &&
        (effectiveUser.claimedWeeklyRewardWeekKeys.contains(resolvedWeekKey) ||
            _locallyClaimedWeekKeys.contains(resolvedWeekKey));
    final canClaim =
        effectiveUser != null &&
        myEligibleRank != null &&
        myEligibleRank >= 1 &&
        myEligibleRank <= 10 &&
        !alreadyClaimed;

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.84),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(top: BorderSide(color: tokens.border, width: 1.0)),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.paddingOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LastWeekWinnersHeader(
            dateRange: WeeklyLeagueRewardHelper.formatWeekDateRange(resolvedWeekKey),
            tabIndex: _tabIndex,
            activeBg: indigoAccent,
            onClose: () => Navigator.pop(context),
            onTabChanged: (idx) => setState(() => _tabIndex = idx),
          ),
          if (canClaim) ...[
            const SizedBox(height: 10),
            VowlBentoButton(
              label: _isClaiming
                  ? '...'
                  : 'Claim #$myEligibleRank Prize · ${WeeklyLeagueRewardHelper.getPrizeSummary(myEligibleRank)}',
              backgroundColor: amberAccent,
              onTap: _isClaiming
                  ? null
                  : () => _handleClaim(
                      context,
                      effectiveUser!,
                      myEligibleRank,
                      WeeklyLeagueRewardHelper.getVipDays(myEligibleRank),
                      WeeklyLeagueRewardHelper.getCoins(myEligibleRank),
                      resolvedWeekKey,
                    ),
            ),
          ] else if (alreadyClaimed && myEligibleRank != null) ...[
            const SizedBox(height: 10),
            VowlBentoCard(
              borderRadius: 12,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              borderColor: emeraldAccent,
              backgroundColor: tokens.bentoCompartment,
              child: Text(
                'Claimed · ${WeeklyLeagueRewardHelper.getPrizeSummary(myEligibleRank)}',
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: emeraldAccent,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Flexible(
            child: SingleChildScrollView(
              child: _tabIndex == 1
                  ? const LeaguePrizeTiersView()
                  : (top10.isEmpty
                        ? VowlBentoCard(
                            borderRadius: 14,
                            padding: const EdgeInsets.all(20),
                            child: Text(
                              context.tr(
                                'leaderboard.no_last_week_winners',
                                fallback:
                                    'No finished weekly league winners yet. Earn XP this week!',
                              ),
                              textAlign: TextAlign.center,
                              softWrap: true,
                              style: textTheme.bodySmall?.copyWith(
                                color: tokens.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          )
                        : Column(
                            children: [
                              for (int i = 0; i < top10.length; i++) ...[
                                if (i > 0) const SizedBox(height: 8),
                                LastWeekWinnerRow(
                                  winner: top10[i],
                                  isMe:
                                      effectiveUser != null &&
                                      top10[i]['id'] == effectiveUser.id,
                                ),
                              ],
                            ],
                          )),
            ),
          ),
        ],
      ),
    );
  }
}
