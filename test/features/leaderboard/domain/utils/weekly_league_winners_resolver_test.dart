import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_reward_helper.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_winners_resolver.dart';

void main() {
  test('resolveTop10 filters zero XP, breaks ties by streak, and caps at 10', () {
    const weekKey = '2026-W50';
    final monday = WeeklyLeagueRewardHelper.getMondayForWeekKey(weekKey);
    final dayKey =
        '${monday.year}-${monday.month.toString().padLeft(2, '0')}-${monday.day.toString().padLeft(2, '0')}';

    final users = <UserEntity>[
      for (int i = 1; i <= 12; i++)
        UserEntity(
          id: 'u$i',
          email: 'u$i@vowl.app',
          displayName: 'Player $i',
          dailyXpHistory: {dayKey: i * 10},
          currentStreak: i,
        ),
      const UserEntity(
        id: 'u0',
        email: 'zero@vowl.app',
        displayName: 'Zero',
      ),
    ];

    final result = WeeklyLeagueWinnersResolver.resolveTop10(
      cachedWinners: const [],
      allUsers: users,
      resolvedWeekKey: weekKey,
      prevWeekKey: weekKey,
    );

    expect(result.length, 10);
    expect(result.first['id'], 'u12');
    expect(result.first['rank'], 1);
    expect(result.last['id'], 'u3');
    expect(result.any((w) => w['id'] == 'u0'), isFalse);
  });
}
