import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/utils/discovery_helper.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/daily_words/data/services/daily_words_service.dart';

/// Day entry for the 7-day Monday–Sunday consistency strip.
class RitualWeekDay {
  final String shortLabel;
  final int xp;
  final bool isCompleted;
  final bool isToday;
  final bool isMissed;
  final bool isRestored;

  const RitualWeekDay({
    required this.shortLabel,
    required this.xp,
    required this.isCompleted,
    required this.isToday,
    this.isMissed = false,
    this.isRestored = false,
  });
}

/// Snapshot of today's 3-step Daily Ritual, consistency dots, and streak urgency.
class HomeRitualSnapshot {
  static const int dailyXpTarget = 30;
  static const List<String> _weekdayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  final bool lessonDone;
  final bool wordsDone;
  final bool reviewOrFocusDone;
  final int todayXp;
  final int dailyWordsDoneCount;
  final int reviewDueCount;
  final bool isEveningUrgency;
  final int hoursLeftToday;
  final bool isStreakShieldVulnerable;
  final List<RitualWeekDay> weekDays;
  final int weeklyXp;

  const HomeRitualSnapshot({
    required this.lessonDone,
    required this.wordsDone,
    required this.reviewOrFocusDone,
    required this.todayXp,
    required this.dailyWordsDoneCount,
    required this.reviewDueCount,
    required this.isEveningUrgency,
    required this.hoursLeftToday,
    required this.isStreakShieldVulnerable,
    required this.weekDays,
    this.weeklyXp = 0,
  });

  int get completedCount =>
      (lessonDone ? 1 : 0) +
      (wordsDone ? 1 : 0) +
      (reviewOrFocusDone ? 1 : 0);

  int get activeWeekDays => weekDays.where((d) => d.isCompleted).length;

  bool get allCompleted => completedCount == 3;

  bool get isDailyVaultUnlocked => lessonDone || wordsDone;

  static String formatDateKey(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }

  /// Computes a deterministic [HomeRitualSnapshot] from [user], optional
  /// [dailyWordsService], and locally completed sequence/review flags.
  factory HomeRitualSnapshot.compute({
    required UserEntity user,
    DailyWordsService? dailyWordsService,
    bool smartFocusDoneToday = false,
    bool rapidRecallDoneToday = false,
    bool wordReviewDoneToday = false,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final todayDate = DateTime(current.year, current.month, current.day);
    final todayKey = formatDateKey(todayDate);
    final todayXp = (user.dailyXpHistory[todayKey] ?? 0).clamp(0, 100000);

    bool isDailyWordsDone = false;
    int wordsDoneCount = 0;
    int reviewDueCount = 0;

    final sameUserWords = dailyWordsService != null &&
        (dailyWordsService.activeUserId == null ||
            dailyWordsService.activeUserId == user.id);
    if (sameUserWords) {
      try {
        isDailyWordsDone = dailyWordsService.isTodayCompleted;
        wordsDoneCount = dailyWordsService.todayWords.length.clamp(
          0,
          DailyWordsService.premiumWordLimit,
        );
        if (isDailyWordsDone &&
            wordsDoneCount < DailyWordsService.premiumWordLimit) {
          wordsDoneCount = DailyWordsService.premiumWordLimit;
        }
        reviewDueCount = dailyWordsService.wordsForReview.length;
      } catch (_) {}
    }

    final lessonDone = user.hasCompletedDailyGoal || todayXp >= 10;
    final wordsDone =
        isDailyWordsDone || wordsDoneCount >= DailyWordsService.premiumWordLimit;
    final reviewOrFocusDone =
        smartFocusDoneToday || rapidRecallDoneToday || wordReviewDoneToday;

    final isGoalMetForDay =
        user.hasCompletedDailyGoal ||
        user.lastStreakDate == todayKey ||
        todayXp >= 10;

    final DateTime? streakAnchor = _resolveStreakAnchor(
      user: user,
      todayDate: todayDate,
      isGoalMetForDay: isGoalMetForDay,
    );
    final DateTime? earliestKnownDate = _resolveEarliestActivityDate(
      user: user,
      todayDate: todayDate,
    );

    final monday = todayDate.subtract(Duration(days: todayDate.weekday - 1));
    final weekDays = List<RitualWeekDay>.generate(7, (i) {
      final day = monday.add(Duration(days: i));
      final xp = (user.dailyXpHistory[formatDateKey(day)] ?? 0).clamp(0, 100000);
      final isToday = day == todayDate;
      final isPast = day.isBefore(todayDate);
      final hasActivity = isToday
          ? (lessonDone || wordsDone || xp >= 10)
          : xp > 0;
      final isRestored =
          isPast &&
          !hasActivity &&
          streakAnchor != null &&
          user.currentStreak > 0 &&
          !day.isAfter(streakAnchor) &&
          streakAnchor.difference(day).inDays < user.currentStreak;
      final isMissed =
          isPast &&
          !hasActivity &&
          !isRestored &&
          earliestKnownDate != null &&
          !day.isBefore(earliestKnownDate);
      return RitualWeekDay(
        shortLabel: _weekdayLabels[i],
        xp: xp,
        isCompleted: hasActivity,
        isToday: isToday,
        isMissed: isMissed,
        isRestored: isRestored,
      );
    });
    final isEveningUrgency =
        current.hour >= 19 && !isGoalMetForDay && user.currentStreak > 0;
    final hoursLeftToday = (24 - current.hour).clamp(1, 5);
    final isStreakShieldVulnerable =
        user.currentStreak >= 3 &&
        user.streakFreezes == 0 &&
        user.coins >= UserGameConstants.kStreakShieldCost;

    final weekSum = weekDays.fold<int>(0, (sum, day) => sum + day.xp);
    final resolvedWeeklyXp = now != null
        ? (weekSum > 0 ? weekSum : user.currentWeeklyExp)
        : user.currentWeeklyExp;

    return HomeRitualSnapshot(
      lessonDone: lessonDone,
      wordsDone: wordsDone,
      reviewOrFocusDone: reviewOrFocusDone,
      todayXp: todayXp,
      dailyWordsDoneCount: wordsDoneCount,
      reviewDueCount: reviewDueCount,
      isEveningUrgency: isEveningUrgency,
      hoursLeftToday: hoursLeftToday,
      isStreakShieldVulnerable: isStreakShieldVulnerable,
      weekDays: weekDays,
      weeklyXp: resolvedWeeklyXp,
    );
  }

  static DateTime? _parseDateKey(String? raw) {
    if (raw == null || raw.length < 10) return null;
    final parsed = DateTime.tryParse(raw.substring(0, 10));
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  static DateTime? _resolveStreakAnchor({
    required UserEntity user,
    required DateTime todayDate,
    required bool isGoalMetForDay,
  }) {
    if (user.currentStreak <= 0) return null;
    final parsedLast = _parseDateKey(user.lastStreakDate);
    if (parsedLast != null) return parsedLast;
    if (user.lastLoginDate != null) {
      final local = user.lastLoginDate!.toLocal();
      return DateTime(local.year, local.month, local.day);
    }
    return isGoalMetForDay
        ? todayDate
        : todayDate.subtract(const Duration(days: 1));
  }

  static DateTime? _resolveEarliestActivityDate({
    required UserEntity user,
    required DateTime todayDate,
  }) {
    DateTime? earliest;
    for (final entry in user.dailyXpHistory.entries) {
      if (entry.value <= 0) continue;
      final d = _parseDateKey(entry.key);
      if (d != null && (earliest == null || d.isBefore(earliest))) {
        earliest = d;
      }
    }
    if (earliest == null && user.totalLevelsCompleted > 0) {
      final streakDate = _parseDateKey(user.lastStreakDate);
      if (streakDate != null && streakDate.isBefore(todayDate)) {
        return streakDate;
      }
      if (user.previousStreak > 0) {
        return todayDate.subtract(const Duration(days: 1));
      }
    }
    if (earliest == null && user.previousStreak > 0) {
      return todayDate.subtract(const Duration(days: 1));
    }
    return earliest;
  }
}

/// Reads local daily drill completion flags without extra Firestore traffic.
class HomeRitualService {
  HomeRitualService._();

  static const String _wordReviewCompletedPrefix =
      'vowl_word_review_completed_';

  /// Marks today's Word Bank review as completed locally so Step 3 updates.
  static Future<void> markWordReviewCompletedToday(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final todayKey = HomeRitualSnapshot.formatDateKey(DateTime.now());
      await prefs.setString('$_wordReviewCompletedPrefix$userId', todayKey);
    } catch (_) {}
  }

  /// Loads today's local drill completion flags for [userId].
  static Future<({
    bool smartFocusDone,
    bool rapidRecallDone,
    bool wordReviewDone,
  })> loadTodayDrillFlags(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final todayKey = HomeRitualSnapshot.formatDateKey(DateTime.now());

      bool isSequenceDone(String seqId) {
        final legacyId = DiscoveryHelper.legacySequenceId(seqId);
        final val =
            prefs.getString('vowl_sequence_completed_${seqId}_$userId') ??
            (legacyId != seqId
                ? prefs.getString(
                    'vowl_sequence_completed_${legacyId}_$userId',
                  )
                : null);
        return val == todayKey;
      }

      final wordReviewVal = prefs.getString(
        '$_wordReviewCompletedPrefix$userId',
      );

      return (
        smartFocusDone: isSequenceDone('smart_focus'),
        rapidRecallDone: isSequenceDone('rapid_recall'),
        wordReviewDone: wordReviewVal == todayKey,
      );
    } catch (_) {
      return (
        smartFocusDone: false,
        rapidRecallDone: false,
        wordReviewDone: false,
      );
    }
  }
}
