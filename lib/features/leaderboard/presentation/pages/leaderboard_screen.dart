import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/navigation_helpers.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/home/presentation/widgets/home_load_error_view.dart';
import 'package:vowl/features/leaderboard/domain/entities/leaderboard_timeframe.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_reward_helper.dart';
import 'package:vowl/features/leaderboard/presentation/bloc/leaderboard_bloc.dart';
import 'package:vowl/features/leaderboard/presentation/bloc/leaderboard_bloc_event_state.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/last_week_winners_bottom_sheet.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/leaderboard_bento_header.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/leaderboard_bento_shimmer.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/leaderboard_content_view.dart';

export 'package:vowl/features/leaderboard/domain/entities/leaderboard_timeframe.dart';

/// Clean-Slate 2027 Swiss Bento Leaderboard / Ranks Screen (`/ranks`, `/leaderboard`).
class LeaderboardScreen extends StatefulWidget {
  final LeaderboardTimeframe initialTimeframe;
  final bool? showBackButton;

  const LeaderboardScreen({
    super.key,
    this.initialTimeframe = LeaderboardTimeframe.thisWeek,
    this.showBackButton,
  });

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  late LeaderboardTimeframe _timeframe = widget.initialTimeframe;

  @override
  void didUpdateWidget(covariant LeaderboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTimeframe != oldWidget.initialTimeframe) {
      setState(() => _timeframe = widget.initialTimeframe);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasBackButton = widget.showBackButton ?? false;

    return BlocProvider<LeaderboardBloc>(
      create: (ctx) {
        if (ctx.read<AuthBloc>().state.user == null) {
          ctx.read<AuthBloc>().add(const AuthRefreshUser());
        }
        return di.sl<LeaderboardBloc>()..add(const LoadLeaderboard());
      },
      child: PopScope(
        canPop:
            !hasBackButton || NavigationHelpers.canPopInRouterOrTest(context),
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && hasBackButton) {
            context.go(AppRouter.homeRoute);
          }
        },
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: BlocBuilder<LeaderboardBloc, LeaderboardState>(
            builder: (context, state) {
              final currentUser = context.select<AuthBloc, UserEntity?>(
                (bloc) => bloc.state.user,
              );

              return SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    LeaderboardBentoHeader(
                      timeframe: _timeframe,
                      showBackButton: hasBackButton,
                      onTimeframeChanged: (next) =>
                          setState(() => _timeframe = next),
                      onOpenPrizesSheet: () {
                        final loaded = state is LeaderboardLoaded ? state : null;
                        LastWeekWinnersBottomSheet.show(
                          context: context,
                          winners: loaded?.lastWeekWinners ?? const [],
                          allUsers: loaded?.users,
                          currentUser: currentUser,
                          onClaimReward: (rank, vipDays, coins, weekKey) async {
                            if (currentUser == null) return;
                            await WeeklyLeagueRewardHelper.claimReward(
                              context: context,
                              user: currentUser,
                              rank: rank,
                              vipDays: vipDays,
                              coins: coins,
                              weekKey: weekKey,
                            );
                          },
                        );
                      },
                    ),
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          if (state is LeaderboardLoaded) {
                            return LeaderboardContentView(
                              state: state,
                              currentUser: currentUser,
                              timeframe: _timeframe,
                            );
                          }
                          if (state is LeaderboardError) {
                            return HomeLoadErrorView(
                              message: state.message,
                              onRetry: () => context
                                  .read<LeaderboardBloc>()
                                  .add(const LoadLeaderboard()),
                            );
                          }
                          return const LeaderboardBentoShimmer();
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
