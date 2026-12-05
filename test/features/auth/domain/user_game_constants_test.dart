import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';

void main() {
  group('UserGameConstants.computeReminderUtcHour', () {
    test('maps standard and half-hour/quarter-hour offsets to local 20:xx', () {
      expect(UserGameConstants.computeReminderUtcHour(0), 20);
      expect(UserGameConstants.computeReminderUtcHour(330), 15); // IST +5:30
      expect(UserGameConstants.computeReminderUtcHour(345), 15); // NPT +5:45
      expect(UserGameConstants.computeReminderUtcHour(-300), 1); // EST -5:00
      expect(UserGameConstants.computeReminderUtcHour(-210), 0); // NST -3:30
      expect(UserGameConstants.computeReminderUtcHour(-600), 6); // HST -10:00
      expect(UserGameConstants.computeReminderUtcHour(840), 6); // LINT +14:00
      expect(UserGameConstants.computeReminderUtcHour(-720), 8); // AoE -12:00
    });

    test('always lands in local hour 20 when added to UTC trigger time', () {
      const offsets = <int>[
        -720,
        -600,
        -480,
        -300,
        -210,
        -180,
        0,
        60,
        120,
        330,
        345,
        540,
        630,
        840,
      ];

      for (final offset in offsets) {
        final utcHour = UserGameConstants.computeReminderUtcHour(offset);
        expect(utcHour, inInclusiveRange(0, 23));

        final utcTrigger = DateTime.utc(2026, 12, 6, utcHour, 0);
        final simulatedLocal = utcTrigger.add(Duration(minutes: offset));
        expect(
          simulatedLocal.hour,
          20,
          reason: 'offsetMinutes=$offset should trigger at local hour 20',
        );
      }
    });
  });

  group('UserGameConstants.computeCurrentWeeklyExpSnapshot', () {
    test('sums Monday..Sunday UTC keys and computes ISO week key', () {
      final snapshot = UserGameConstants.computeCurrentWeeklyExpSnapshot(
        const {
          '2026-12-06': 99, // previous Sunday (excluded)
          '2026-12-07': 20, // Monday W50
          '2026-12-09': 35, // Wednesday W50
          '2026-12-13': 15, // Sunday W50
          '2026-12-14': 88, // next Monday (excluded)
        },
        nowUtc: DateTime.utc(2026, 12, 9, 14, 30),
      );

      expect(snapshot.weekKey, '2026-W50');
      expect(snapshot.weeklyExp, 70);
    });

    test('handles Sunday 23:59 UTC within the ending week', () {
      final snapshot = UserGameConstants.computeCurrentWeeklyExpSnapshot(
        const {
          '2026-11-29': 40, // prior week Sunday (excluded)
          '2026-11-30': 10, // Monday W49
          '2026-12-06': 50, // Sunday W49
          '2026-12-07': 99, // Monday W50 (excluded)
        },
        nowUtc: DateTime.utc(2026, 12, 6, 23, 59),
      );

      expect(snapshot.weekKey, '2026-W49');
      expect(snapshot.weeklyExp, 60);
    });

    test('handles ISO year-boundary weeks accurately', () {
      final dec29 = UserGameConstants.computeCurrentWeeklyExpSnapshot(
        const {'2025-12-29': 12, '2026-01-04': 8},
        nowUtc: DateTime.utc(2025, 12, 29, 12),
      );
      expect(dec29.weekKey, '2026-W01');
      expect(dec29.weeklyExp, 20);

      final jan1_2027 = UserGameConstants.computeCurrentWeeklyExpSnapshot(
        const {'2026-12-28': 25, '2027-01-01': 15},
        nowUtc: DateTime.utc(2027, 1, 1, 10),
      );
      expect(jan1_2027.weekKey, '2026-W53');
      expect(jan1_2027.weeklyExp, 40);
    });

    test('returns 0 for empty history', () {
      final snapshot = UserGameConstants.computeCurrentWeeklyExpSnapshot(
        const {},
        nowUtc: DateTime.utc(2026, 12, 6, 12),
      );

      expect(snapshot.weekKey, '2026-W49');
      expect(snapshot.weeklyExp, 0);
    });
  });
}
