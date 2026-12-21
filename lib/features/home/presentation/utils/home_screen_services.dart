import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/home/presentation/utils/home_rank_snapshot.dart';
import 'package:vowl/features/leaderboard/domain/repositories/leaderboard_repository.dart';
import 'package:vowl/features/leaderboard/domain/utils/leaderboard_ranking_helper.dart';

/// Rank telemetry fetch and buddy prewarm helpers extracted from `HomeScreen`.
class HomeScreenServices {
  const HomeScreenServices._();

  static String prewarmBuddyEmotions(UserEntity user, String? lastSignature) {
    final mascotKey = VowlAssets.resolveMascotKey(user.vowlMascot);
    final equipped = user.effectiveEquippedAccessories;
    final sig = '$mascotKey|${equipped.values.join(",")}';
    if (sig == lastSignature) return sig;
    for (final emotion in const ['happy', 'thinking', 'worried']) {
      BuddyAvatar.precache(
        mascotKey,
        emotion: emotion,
        equipped: equipped,
      ).catchError((_) {});
    }
    return sig;
  }

  /// Computes a real-time [HomeRankSnapshot] by ranking [currentUser] against
  /// [rawUsers] with exact weekly and all-time global sorting shared with `/leaderboard`.
  static HomeRankSnapshot computeRankSnapshotFromUsers({
    required List<UserEntity> rawUsers,
    required UserEntity currentUser,
  }) {
    final sortedWeekly = LeaderboardRankingHelper.sortWeekly(
      rawUsers,
      currentUser: currentUser,
    );
    final weeklyRank = LeaderboardRankingHelper.getRankPosition(
      sortedWeekly,
      currentUser.id,
    );
    ({int? nextRank, int? xpToNext})? weeklyChase;
    if (weeklyRank != null && weeklyRank > 1) {
      final targetAbove = sortedWeekly[weeklyRank - 2];
      final diff = LeaderboardRankingHelper.computeXpToPass(
        rivalScore: targetAbove.currentWeeklyExp,
        myScore: currentUser.currentWeeklyExp,
      ).clamp(1, 999999);
      weeklyChase = (nextRank: weeklyRank - 1, xpToNext: diff);
    } else if (weeklyRank == 1) {
      weeklyChase = (nextRank: 1, xpToNext: 0);
    }

    final sortedGlobal = LeaderboardRankingHelper.sortAllTime(
      rawUsers,
      currentUser: currentUser,
    );
    final allTimeRank = LeaderboardRankingHelper.getRankPosition(
      sortedGlobal,
      currentUser.id,
    );
    ({int? nextRank, int? xpToNext})? allTimeChase;
    double? allTimeProgress;
    if (allTimeRank != null && allTimeRank > 1) {
      final rival = sortedGlobal[allTimeRank - 2];
      final diff = LeaderboardRankingHelper.computeXpToPass(
        rivalScore: rival.totalExp,
        myScore: currentUser.totalExp,
      ).clamp(1, 999999);
      allTimeChase = (nextRank: allTimeRank - 1, xpToNext: diff);
      allTimeProgress = rival.totalExp > 0
          ? (currentUser.totalExp / rival.totalExp).clamp(0.0, 1.0)
          : 0.0;
    } else if (allTimeRank == 1) {
      allTimeChase = (nextRank: 1, xpToNext: 0);
      allTimeProgress = 1.0;
    }

    return HomeRankSnapshot(
      globalRank: weeklyRank,
      rankChase: weeklyChase,
      allTimeRank: allTimeRank,
      allTimeChase: allTimeChase,
      allTimeProgress: allTimeProgress,
      isLoading: false,
      loadFailed: false,
    );
  }

  static Future<void> fetchGlobalRank({
    required BuildContext context,
    required bool Function() isMounted,
    required ValueNotifier<HomeRankSnapshot> rankSnapshot,
    void Function(List<UserEntity> users)? onUsersCached,
  }) async {
    if (di.sl.isRegistered<NetworkInfo>() &&
        di.sl<NetworkInfo>().isCurrentlyOffline) {
      rankSnapshot.value = rankSnapshot.value.copyWith(
        isLoading: false,
        loadFailed: rankSnapshot.value.globalRank == null,
      );
      return;
    }
    rankSnapshot.value = rankSnapshot.value.copyWith(
      isLoading: rankSnapshot.value.globalRank == null,
      loadFailed: false,
    );
    try {
      final repo = di.sl<LeaderboardRepository>();
      final result = await repo.getTopUsers(limit: 100);
      if (!isMounted()) return;
      result.fold(
        (_) {
          rankSnapshot.value = rankSnapshot.value.copyWith(
            isLoading: false,
            loadFailed: true,
          );
        },
        (data) {
          onUsersCached?.call(data.users);
          final currentUser = context.read<AuthBloc>().state.user;
          if (currentUser != null && isMounted()) {
            rankSnapshot.value = computeRankSnapshotFromUsers(
              rawUsers: data.users,
              currentUser: currentUser,
            );
          }
        },
      );
    } catch (e) {
      if (isMounted()) {
        rankSnapshot.value = rankSnapshot.value.copyWith(
          isLoading: false,
          loadFailed: true,
        );
      }
      if (kDebugMode) {
        debugPrint('HomeScreen: failed to fetch global rank: $e');
      }
    } finally {
      if (isMounted() && rankSnapshot.value.isLoading) {
        rankSnapshot.value = rankSnapshot.value.copyWith(isLoading: false);
      }
    }
  }

  static Future<void> awaitNextStreamEvent<T>(
    Stream<T> stream, {
    Duration timeout = const Duration(seconds: 2),
  }) async {
    final completer = Completer<void>();
    late final StreamSubscription<T> sub;
    sub = stream.listen(
      (_) {
        if (!completer.isCompleted) completer.complete();
      },
      onError: (_) {
        if (!completer.isCompleted) completer.complete();
      },
      onDone: () {
        if (!completer.isCompleted) completer.complete();
      },
    );
    try {
      await completer.future.timeout(timeout, onTimeout: () {});
    } finally {
      await sub.cancel();
    }
  }

  static Future<void> refreshDashboard({
    required BuildContext context,
    required Future<void> Function() fetchGlobalRank,
  }) async {
    if (di.sl.isRegistered<NetworkInfo>() &&
        di.sl<NetworkInfo>().isCurrentlyOffline) {
      return;
    }
    final authBloc = context.read<AuthBloc>();
    final economyBloc = context.read<EconomyBloc>();
    final authWait = awaitNextStreamEvent(authBloc.stream);
    final economyWait = awaitNextStreamEvent(economyBloc.stream);
    authBloc.add(const AuthReloadUser());
    economyBloc.add(const EconomyCheckDailyRewardRequested());
    await Future.wait([fetchGlobalRank(), authWait, economyWait]);
  }
}
