import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/leaderboard/domain/entities/leaderboard_timeframe.dart';
import 'package:vowl/features/leaderboard/domain/utils/leaderboard_ranking_helper.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_reward_helper.dart';
import 'package:vowl/features/leaderboard/presentation/bloc/leaderboard_bloc.dart';
import 'package:vowl/features/leaderboard/presentation/bloc/leaderboard_bloc_event_state.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/last_week_winners_bottom_sheet.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/leaderboard_bento_podium.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/leaderboard_challengers_section.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/leaderboard_standing_hero_pair.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/leaderboard_unclaimed_banner.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/prestige_trophy_sheet.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/rival_challenge_sheet.dart';
import 'package:vowl/features/social_share/domain/entities/share_card_data.dart';
import 'package:vowl/features/social_share/presentation/widgets/share_card_preview_modal.dart';

/// Clean-Slate 2027 Swiss Bento body of [LeaderboardScreen] (`<= 270` lines).
class LeaderboardContentView extends StatefulWidget {
  final LeaderboardLoaded state;
  final UserEntity? currentUser;
  final LeaderboardTimeframe timeframe;

  const LeaderboardContentView({
    super.key,
    required this.state,
    required this.currentUser,
    required this.timeframe,
  });

  @override
  State<LeaderboardContentView> createState() => _LeaderboardContentViewState();
}

class _LeaderboardContentViewState extends State<LeaderboardContentView> {
  late final ScrollController _scrollController;
  final GlobalKey _myRankKey = GlobalKey();
  bool _ownsController = false;
  bool _isClaiming = false;

  @override
  void initState() {
    super.initState();
    if (di.sl.isRegistered<ScrollController>(instanceName: 'leaderboard')) {
      _scrollController = di.sl<ScrollController>(instanceName: 'leaderboard');
    } else {
      _scrollController = ScrollController();
      _ownsController = true;
    }
  }

  @override
  void dispose() {
    if (_ownsController) _scrollController.dispose();
    super.dispose();
  }

  List<UserEntity> get _sortedUsers =>
      widget.timeframe == LeaderboardTimeframe.thisWeek
      ? LeaderboardRankingHelper.sortWeekly(
          widget.state.users,
          currentUser: widget.currentUser,
        )
      : LeaderboardRankingHelper.sortAllTime(
          widget.state.users,
          currentUser: widget.currentUser,
        );

  void _haptic() {
    try {
      if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().light();
    } catch (_) {}
  }

  void _scrollToRank(int index) {
    if (index < 0 || !_scrollController.hasClients) return;
    _haptic();
    if (index < 3) {
      _scrollController.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
      return;
    }
    final builtCtx = _myRankKey.currentContext;
    if (builtCtx != null) {
      Scrollable.ensureVisible(builtCtx, alignment: 0.25, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
      return;
    }
    final estimate = (260.0 + ((index - 3) * 76.0)).clamp(0.0, _scrollController.position.maxScrollExtent);
    unawaited(_scrollAndEnsureMyRank(estimate));
  }

  Future<void> _scrollAndEnsureMyRank(double estimate) async {
    await _scrollController.animateTo(estimate, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
    if (!mounted) return;
    final ctx = _myRankKey.currentContext;
    if (ctx != null && ctx.mounted) {
      await Scrollable.ensureVisible(ctx, alignment: 0.25, duration: const Duration(milliseconds: 180), curve: Curves.easeOut);
    }
  }

  Future<void> _refresh() async {
    final completer = Completer<void>();
    context.read<LeaderboardBloc>().add(LoadLeaderboard(completer: completer));
    context.read<AuthBloc>().add(const AuthRefreshUser());
    await completer.future;
  }

  Future<void> _handleClaim(int rank, int vipDays, int coins, String weekKey) async {
    final user = widget.currentUser;
    if (_isClaiming || user == null) return;
    setState(() => _isClaiming = true);
    try {
      await WeeklyLeagueRewardHelper.claimReward(context: context, user: user, rank: rank, vipDays: vipDays, coins: coins, weekKey: weekKey);
    } finally {
      if (mounted) setState(() => _isClaiming = false);
    }
  }

  void _handleUserTap(UserEntity tappedUser, int rank, bool isMe) {
    final isWeekly = widget.timeframe == LeaderboardTimeframe.thisWeek;
    if (isMe) {
      PrestigeTrophySheet.show(
        context: context,
        user: tappedUser,
        rank: rank,
        isWeekly: isWeekly,
        onShareRank: () => _showShareCard(tappedUser, rank),
      );
      return;
    }
    final me = widget.currentUser;
    if (me == null) return;
    final myIdx = _sortedUsers.indexWhere((u) => u.id == me.id);
    final myRank = myIdx >= 0 ? myIdx + 1 : null;
    RivalChallengeSheet.show(
      context: context,
      rival: tappedUser,
      rivalRank: rank,
      currentUser: me,
      currentUserRank: myRank,
      isWeekly: isWeekly,
      onStartDuel: () {
        _haptic();
        context.push(AppRouter.arenaRoute);
      },
      onShareChallenge: () => _showShareCard(me, myRank ?? 1),
    );
  }

  void _showShareCard(UserEntity user, int rank) {
    final isWeekly = widget.timeframe == LeaderboardTimeframe.thisWeek;
    ShareCardPreviewModal.show(
      context: context,
      data: ShareCardData.fromRank(
        userName: user.safeDisplayName,
        userPhotoUrl: user.photoUrl,
        rank: rank,
        totalXp: isWeekly ? user.currentWeeklyExp : user.totalExp,
        streak: user.currentStreak,
        referralCode: user.referralCode,
        isWeekly: isWeekly,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final users = _sortedUsers;
    final isWeekly = widget.timeframe == LeaderboardTimeframe.thisWeek;
    final myIndex = widget.currentUser == null
        ? -1
        : users.indexWhere((u) => u.id == widget.currentUser!.id);
    final bottomClearance = MediaQuery.paddingOf(context).bottom + 24.0;

    if (users.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refresh,
        color: indigoAccent,
        backgroundColor: tokens.surface,
        child: ListView(
          controller: _scrollController,
          padding: EdgeInsets.fromLTRB(16, 24, 16, bottomClearance),
          children: [
            VowlBentoCard(
              borderRadius: 16,
              padding: const EdgeInsets.all(24),
              child: Text(
                context.tr(
                  'leaderboard.empty_state',
                  fallback: 'No leaderboard players yet. Complete a quest to join!',
                ),
                textAlign: TextAlign.center,
                softWrap: true,
                style: textTheme.bodyMedium?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: _refresh,
          color: indigoAccent,
          backgroundColor: tokens.surface,
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              if (isWeekly && widget.currentUser != null)
                SliverToBoxAdapter(
                  child: LeaderboardUnclaimedBanner(
                    user: widget.currentUser!,
                    isClaiming: _isClaiming,
                    onClaim: _handleClaim,
                  ),
                ),
              SliverToBoxAdapter(
                child: LeaderboardStandingHeroPair(
                  users: users,
                  currentUser: widget.currentUser,
                  isWeekly: isWeekly,
                  onScrollToMe: () => _scrollToRank(myIndex),
                  onEarnXp: () {
                    _haptic();
                    context.go(AppRouter.gamesRoute);
                  },
                ),
              ),
              SliverToBoxAdapter(
                child: LeaderboardBentoPodium(
                  top3: users.take(3).toList(growable: false),
                  isWeekly: isWeekly,
                  currentUserId: widget.currentUser?.id,
                  onUserTap: _handleUserTap,
                ),
              ),
              LeaderboardChallengersHeaderSliver(
                isWeekly: isWeekly,
                onOpenPrizes: () => LastWeekWinnersBottomSheet.show(
                  context: context,
                  winners: widget.state.lastWeekWinners,
                  allUsers: users,
                  currentUser: widget.currentUser,
                  initialTabIndex: 1,
                  onClaimReward: _handleClaim,
                ),
              ),
              LeaderboardChallengersListSliver(
                users: users,
                currentUserId: widget.currentUser?.id,
                isWeekly: isWeekly,
                myRankKey: _myRankKey,
                onUserTap: _handleUserTap,
              ),
              SliverToBoxAdapter(child: SizedBox(height: bottomClearance)),
            ],
          ),
        ),
        if (myIndex >= 5)
          LeaderboardFindMePill(
            rank: myIndex + 1,
            onTap: () => _scrollToRank(myIndex),
          ),
      ],
    );
  }
}
