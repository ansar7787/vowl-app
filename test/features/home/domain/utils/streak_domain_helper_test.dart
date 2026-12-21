import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/home/domain/utils/streak_domain_helper.dart';

void main() {
  group('StreakDomainHelper', () {
    final baseNow = DateTime(2026, 6, 17, 14, 30); // Wednesday

    test('milestones returns sorted entries matching UserGameConstants', () {
      final list = StreakDomainHelper.milestones();
      expect(list.length, UserGameConstants.kStreakMilestoneRewards.length);
      for (int i = 1; i < list.length; i++) {
        expect(list[i].days, greaterThan(list[i - 1].days));
      }
      expect(list.first.days, 7);
      expect(list.first.reward, 100);
    });

    test('claimableMilestones filters reached and unclaimed milestones', () {
      const user = UserEntity(
        id: 'u1',
        email: 'a@b.com',
        currentStreak: 16,
        claimedStreakMilestones: [7],
      );
      final claimable = StreakDomainHelper.claimableMilestones(user);
      expect(claimable.map((m) => m.days).toList(), [14]);
      expect(StreakDomainHelper.nextUnreachedMilestone(user)?.days, 30);

      const maxedUser = UserEntity(
        id: 'u2',
        email: 'b@b.com',
        currentStreak: 2000,
      );
      expect(StreakDomainHelper.nextUnreachedMilestone(maxedUser), isNull);
    });

    test('computeIsStreakDay respects same-day login, yesterday login, zero & future', () {
      expect(
        StreakDomainHelper.computeIsStreakDay(
          day: DateTime(2026, 6, 17),
          now: baseNow,
          lastLoginDate: DateTime(2026, 6, 17, 9, 0),
          currentStreak: 3,
        ),
        isTrue,
      );
      expect(
        StreakDomainHelper.computeIsStreakDay(
          day: DateTime(2026, 6, 15),
          now: baseNow,
          lastLoginDate: DateTime(2026, 6, 17, 9, 0),
          currentStreak: 3,
        ),
        isTrue,
      );
      expect(
        StreakDomainHelper.computeIsStreakDay(
          day: DateTime(2026, 6, 14),
          now: baseNow,
          lastLoginDate: DateTime(2026, 6, 17, 9, 0),
          currentStreak: 3,
        ),
        isFalse,
      );

      // Logged in yesterday: today (daysAgo == 0) is not yet in streak; days 1..2 are
      expect(
        StreakDomainHelper.computeIsStreakDay(
          day: DateTime(2026, 6, 17),
          now: baseNow,
          lastLoginDate: DateTime(2026, 6, 16, 18, 0),
          currentStreak: 2,
        ),
        isFalse,
      );
      expect(
        StreakDomainHelper.computeIsStreakDay(
          day: DateTime(2026, 6, 16),
          now: baseNow,
          lastLoginDate: DateTime(2026, 6, 16, 18, 0),
          currentStreak: 2,
        ),
        isTrue,
      );

      // Zero streak or future date
      expect(
        StreakDomainHelper.computeIsStreakDay(
          day: DateTime(2026, 6, 18),
          now: baseNow,
          lastLoginDate: baseNow,
          currentStreak: 5,
        ),
        isFalse,
      );
      expect(
        StreakDomainHelper.computeIsStreakDay(
          day: DateTime(2026, 6, 17),
          now: baseNow,
          lastLoginDate: baseNow,
          currentStreak: 0,
        ),
        isFalse,
      );
    });

    test('build28DayMatrix spans 28 Mon-Sun days and merges dailyXpHistory + streak', () {
      final user = UserEntity(
        id: 'u3',
        email: 'c@b.com',
        currentStreak: 2,
        lastLoginDate: baseNow,
        dailyXpHistory: {
          '2026-06-10': 50,
          '2026-06-21': 999, // future date inside current week must be ignored
        },
      );
      final matrix = StreakDomainHelper.build28DayMatrix(user, now: baseNow);
      expect(matrix.days.length, 28);
      expect(matrix.days.first.weekday, DateTime.monday);
      expect(matrix.days.last.weekday, DateTime.sunday);
      expect(matrix.todayKey, '2026-06-17');
      expect(matrix.activeKeys, containsAll(['2026-06-17', '2026-06-16', '2026-06-10']));
      expect(matrix.activeKeys, isNot(contains('2026-06-21')));
      expect(matrix.activeDaysPast28, 3);
    });

    test('timeUntilMidnightLabel formats hours + minutes or minutes only', () {
      expect(
        StreakDomainHelper.timeUntilMidnightLabel(now: DateTime(2026, 6, 17, 14, 30)),
        '9h 30m left',
      );
      expect(
        StreakDomainHelper.timeUntilMidnightLabel(now: DateTime(2026, 6, 17, 23, 15)),
        '45m left',
      );
    });
  });
}
