import 'package:flutter/material.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Immutable streak milestone tier & bounty descriptor.
@immutable
class StreakMilestone {
  final int days;
  final int reward;

  const StreakMilestone({required this.days, required this.reward});
}

/// Pure domain telemetry calculator for `/streak` (`<= 135` lines).
class StreakDomainHelper {
  const StreakDomainHelper._();

  static List<StreakMilestone> milestones() {
    final list = UserGameConstants.kStreakMilestoneRewards.entries
        .map((e) => StreakMilestone(days: e.key, reward: e.value))
        .toList()
      ..sort((a, b) => a.days.compareTo(b.days));
    return list;
  }

  static List<StreakMilestone> claimableMilestones(UserEntity user) {
    return milestones()
        .where(
          (m) =>
              user.currentStreak >= m.days &&
              !user.claimedStreakMilestones.contains(m.days),
        )
        .toList(growable: false);
  }

  static StreakMilestone? nextUnreachedMilestone(UserEntity user) {
    for (final m in milestones()) {
      if (m.days > user.currentStreak) return m;
    }
    return null;
  }

  static bool computeIsStreakDay({
    required DateTime day,
    required DateTime now,
    required DateTime? lastLoginDate,
    required int currentStreak,
  }) {
    if (currentStreak <= 0) return false;
    final nowMid = DateTime(now.year, now.month, now.day);
    final dayMid = DateTime(day.year, day.month, day.day);
    final daysAgo = nowMid.difference(dayMid).inDays;
    if (daysAgo < 0) return false;

    final isSameLoginDay =
        lastLoginDate != null &&
        lastLoginDate.day == now.day &&
        lastLoginDate.month == now.month &&
        lastLoginDate.year == now.year;

    if (isSameLoginDay) return daysAgo < currentStreak;
    return daysAgo > 0 && daysAgo <= currentStreak;
  }

  static String dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Builds a Mon–Sun 28-day (4-week) calendar window ending on the current week's Sunday.
  static ({
    List<DateTime> days,
    Set<String> activeKeys,
    int activeDaysPast28,
    String todayKey,
  }) build28DayMatrix(UserEntity user, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final todayMid = DateTime(ref.year, ref.month, ref.day);
    final currentWeekMonday = todayMid.subtract(Duration(days: todayMid.weekday - 1));
    final windowStartMonday = currentWeekMonday.subtract(const Duration(days: 21));

    final days = List<DateTime>.generate(
      28,
      (i) => windowStartMonday.add(Duration(days: i)),
      growable: false,
    );

    final activeKeys = <String>{};
    int pastOrTodayCount = 0;

    for (final d in days) {
      if (d.isAfter(todayMid)) continue;
      final key = dateKey(d);
      final xp = user.dailyXpHistory[key] ?? 0;
      final inStreak = computeIsStreakDay(
        day: d,
        now: ref,
        lastLoginDate: user.lastLoginDate,
        currentStreak: user.currentStreak,
      );
      if (xp > 0 || inStreak) {
        activeKeys.add(key);
        pastOrTodayCount++;
      }
    }

    return (
      days: days,
      activeKeys: activeKeys,
      activeDaysPast28: pastOrTodayCount,
      todayKey: dateKey(todayMid),
    );
  }

  static String statusTitle(BuildContext context, int streak) {
    if (streak >= 30) {
      return context.tr('streak.status_legendary', fallback: 'Legendary Streak');
    }
    if (streak >= 14) {
      return context.tr('streak.status_unstoppable', fallback: 'Unstoppable Momentum');
    }
    if (streak >= 7) {
      return context.tr('streak.status_on_fire', fallback: 'Strong Habit');
    }
    if (streak > 0) {
      return context.tr('streak.status_keep_going', fallback: 'Building Momentum');
    }
    return context.tr('streak.status_start', fallback: 'Start Your Streak');
  }

  static String timeUntilMidnightLabel({DateTime? now}) {
    final ref = now ?? DateTime.now();
    final nextMidnight = DateTime(ref.year, ref.month, ref.day + 1);
    final diff = nextMidnight.difference(ref);
    final h = diff.inHours;
    final m = diff.inMinutes % 60;
    return h > 0 ? '${h}h ${m}m left' : '${m}m left';
  }
}
