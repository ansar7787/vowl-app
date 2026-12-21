import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/weekly_league_champion_dialog.dart';

/// Centralized ISO-8601 week calculations, prize tier resolution, and 1-tap claim.
final class WeeklyLeagueRewardHelper {
  const WeeklyLeagueRewardHelper._();

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static String getCurrentWeekKey([DateTime? date]) {
    final now = (date ?? DateTime.now()).toUtc();
    final thursday = now.add(Duration(days: 4 - now.weekday));
    final firstDayOfYear = DateTime.utc(thursday.year, 1, 1);
    final dayOfYear = thursday.difference(firstDayOfYear).inDays;
    final weekNumber = ((dayOfYear / 7).floor()) + 1;
    return '${thursday.year}-W${weekNumber.toString().padLeft(2, '0')}';
  }

  static String getPreviousWeekKey([DateTime? date]) {
    final now = (date ?? DateTime.now()).toUtc();
    return getCurrentWeekKey(now.subtract(const Duration(days: 7)));
  }

  static DateTime getMondayForWeekKey(
    String? weekKey, [
    DateTime? referenceDate,
  ]) {
    if (weekKey != null && RegExp(r'^\d{4}-W\d{2}$').hasMatch(weekKey)) {
      final parts = weekKey.split('-W');
      final year = int.parse(parts[0]);
      final week = int.parse(parts[1]);
      final jan4 = DateTime.utc(year, 1, 4);
      final week1Monday = jan4.subtract(Duration(days: jan4.weekday - 1));
      return week1Monday.add(Duration(days: (week - 1) * 7));
    }
    final now = (referenceDate ?? DateTime.now()).toUtc();
    final daysSinceMonday = (now.weekday - 1) % 7;
    return DateTime.utc(now.year, now.month, now.day)
        .subtract(Duration(days: daysSinceMonday + 7));
  }

  static int getWeeklyExpForWeek(UserEntity user, String? weekKey) {
    if (weekKey != null && user.dailyXpHistory.isNotEmpty) {
      final monday = getMondayForWeekKey(weekKey);
      var sum = 0;
      var hasDateMatch = false;
      for (int i = 0; i < 7; i++) {
        final day = monday.add(Duration(days: i));
        final dayKey =
            '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
        if (user.dailyXpHistory.containsKey(dayKey)) {
          hasDateMatch = true;
          sum += user.dailyXpHistory[dayKey] ?? 0;
        }
      }
      if (hasDateMatch || sum > 0) return sum;
    }

    final prevWeekKey = getPreviousWeekKey();
    final curWeekKey = getCurrentWeekKey();
    if (weekKey == prevWeekKey && user.previousWeeklyExp > 0) {
      return user.previousWeeklyExp;
    }
    if (weekKey == curWeekKey && user.currentWeeklyExp > 0) {
      return user.currentWeeklyExp;
    }
    return 0;
  }

  static String formatWeekDateRange(
    String? weekKey, {
    DateTime? referenceDate,
    String? locale,
  }) {
    final monday = getMondayForWeekKey(weekKey, referenceDate);
    final sunday = monday.add(const Duration(days: 6));
    if (locale != null && locale.isNotEmpty && !locale.startsWith('en')) {
      try {
        if (monday.year == sunday.year) {
          return '${DateFormat('MMM d', locale).format(monday)} – ${DateFormat('MMM d, yyyy', locale).format(sunday)}';
        }
        return '${DateFormat('MMM d, yyyy', locale).format(monday)} – ${DateFormat('MMM d, yyyy', locale).format(sunday)}';
      } catch (_) {}
    }
    final mMonth = _months[monday.month - 1];
    final sMonth = _months[sunday.month - 1];
    return monday.year == sunday.year
        ? '$mMonth ${monday.day} – $sMonth ${sunday.day}, ${sunday.year}'
        : '$mMonth ${monday.day}, ${monday.year} – $sMonth ${sunday.day}, ${sunday.year}';
  }

  static String getTargetWeekKey(UserEntity? user, [DateTime? now]) {
    final prevWeekKey = getPreviousWeekKey(now);
    final curWeekKey = getCurrentWeekKey(now);
    if (user?.previousRankWeekKey == curWeekKey ||
        user?.previousRankWeekKey == prevWeekKey) {
      return user!.previousRankWeekKey!;
    }
    return prevWeekKey;
  }

  static bool hasUnclaimedReward(UserEntity? user, [DateTime? now]) {
    if (user == null) return false;
    final rank = user.previousRank;
    if (rank == null || rank < 1 || rank > 10) return false;
    final prevWeekKey = getPreviousWeekKey(now);
    final curWeekKey = getCurrentWeekKey(now);
    final targetWeekKey = getTargetWeekKey(user, now);
    final isEligibleWeek = user.previousRankWeekKey == null ||
        user.previousRankWeekKey == prevWeekKey ||
        user.previousRankWeekKey == curWeekKey;
    return isEligibleWeek && !user.claimedWeeklyRewardWeekKeys.contains(targetWeekKey);
  }

  static int getVipDays(int rank) =>
      rank == 1 ? 7 : (rank == 2 ? 3 : (rank == 3 ? 1 : 0));

  static int getCoins(int rank) =>
      rank == 1 ? 500 : (rank == 2 ? 300 : (rank == 3 ? 200 : (rank <= 10 ? 100 : 0)));

  static String getRankTitle(int rank) {
    if (rank == 1) return 'Weekly League Champion';
    if (rank == 2) return 'Weekly Silver Runner-Up';
    if (rank == 3) return 'Weekly Bronze Podium';
    return 'Weekly Top 10 Finisher';
  }

  static String getRankSubtitle(int rank) {
    if (rank == 1) return '1st Place Winner';
    if (rank == 2) return '2nd Place Winner';
    if (rank == 3) return '3rd Place Winner';
    return 'Rank #$rank Winner';
  }

  static String getPrizeSummary(int rank) {
    final vip = getVipDays(rank);
    final coins = getCoins(rank);
    if (vip > 0 && coins > 0) return '${vip}d VIP & $coins Coins';
    if (coins > 0) return '$coins Coins';
    if (vip > 0) return '${vip}d VIP';
    return 'League Badge';
  }

  static Future<bool> claimReward({
    required BuildContext context,
    required UserEntity user,
    required int rank,
    required int vipDays,
    required int coins,
    required String weekKey,
    bool showCelebrationDialog = true,
  }) async {
    if (user.claimedWeeklyRewardWeekKeys.contains(weekKey)) return true;

    final now = DateTime.now();
    DateTime? newExpiry;
    if (vipDays > 0) {
      newExpiry = (user.isPremium &&
              user.premiumExpiryDate != null &&
              user.premiumExpiryDate!.isAfter(now))
          ? user.premiumExpiryDate!.add(Duration(days: vipDays))
          : now.add(Duration(days: vipDays));
    }

    final coinHistoryEntry = {
      'titleKey': 'coin_history.weekly_league_reward',
      'amount': coins,
      'isEarned': true,
      'date': DateTime.now().toIso8601String(),
    };

    try {
      await FirebaseFirestore.instance.collection('users').doc(user.id).update({
        'claimedWeeklyRewardWeekKeys': FieldValue.arrayUnion([weekKey]),
        if (coins > 0) ...{
          'coins': FieldValue.increment(coins),
          'coinHistory': FieldValue.arrayUnion([coinHistoryEntry]),
        },
        if (vipDays > 0) ...{
          'isPremium': true,
          'premiumExpiryDate': Timestamp.fromDate(newExpiry!),
        },
        'lastRewardTimestamp': FieldValue.serverTimestamp(),
      });

      if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().success();
      if (di.sl.isRegistered<SoundService>()) {
        di.sl<SoundService>().playRewardClaimed(isPodium: vipDays > 0);
      }

      // Calling banner may unmount as soon as Firestore snapshots emit; fall back
      // to rootNavigatorKey so the Emerald confirmation card always appears.
      final uiContext = context.mounted ? context : AppRouter.rootNavigatorKey.currentContext;
      if (uiContext != null && uiContext.mounted) {
        try {
          uiContext.read<AuthBloc>().add(const AuthRefreshUser());
          uiContext.read<AuthBloc>().add(const AuthReloadUser());
        } catch (_) {}
        if (showCelebrationDialog) {
          WeeklyLeagueChampionDialog.show(
            context: uiContext,
            user: user,
            rank: rank,
            vipDays: vipDays,
            coins: coins,
            weekKey: weekKey,
            isAlreadyClaimed: true,
          );
        } else {
          CustomSnackBar.show(
            context: uiContext,
            message: vipDays > 0
                ? 'Reward Claimed! Enjoy your $vipDays day${vipDays > 1 ? "s" : ""} VIP & $coins coins.'
                : 'Reward Claimed! Enjoy your $coins coins.',
            type: CustomSnackBarType.success,
          );
        }
      }
      return true;
    } catch (e) {
      debugPrint('[WeeklyLeagueRewardHelper] claimReward error: $e');
      final errCtx = context.mounted ? context : AppRouter.rootNavigatorKey.currentContext;
      if (errCtx != null && errCtx.mounted) {
        CustomSnackBar.show(
          context: errCtx,
          message: 'Failed to claim reward. Please check your connection.',
          type: CustomSnackBarType.error,
        );
      }
      return false;
    }
  }
}
