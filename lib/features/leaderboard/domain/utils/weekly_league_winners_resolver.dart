import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_reward_helper.dart';

/// Deterministic pure resolver extracting last week's Top 10 Weekly League
/// winners from user entities and cached winner entries.
final class WeeklyLeagueWinnersResolver {
  const WeeklyLeagueWinnersResolver._();

  static List<Map<String, dynamic>> resolveTop10({
    required List<Map<String, dynamic>> cachedWinners,
    List<UserEntity>? allUsers,
    UserEntity? currentUser,
    required String resolvedWeekKey,
    required String prevWeekKey,
  }) {
    final candidateMap = <String, Map<String, dynamic>>{};

    void registerUser(UserEntity u) {
      var xp = WeeklyLeagueRewardHelper.getWeeklyExpForWeek(u, resolvedWeekKey);
      if (xp == 0 &&
          u.previousWeeklyExp > 0 &&
          (u.previousRankWeekKey == resolvedWeekKey ||
              u.previousRankWeekKey == prevWeekKey ||
              u.previousRankWeekKey == null)) {
        xp = u.previousWeeklyExp;
      }
      candidateMap[u.id] = {
        'id': u.id,
        'displayName': u.safeDisplayName,
        'photoUrl': u.photoUrl,
        'weeklyXp': xp,
        'currentStreak': u.currentStreak,
        'totalExp': u.totalExp,
        'weekKey': u.previousRankWeekKey ?? resolvedWeekKey,
      };
    }

    if (currentUser != null) registerUser(currentUser);
    if (allUsers != null) {
      for (final u in allUsers) {
        if (currentUser != null && u.id == currentUser.id) continue;
        registerUser(u);
      }
    }

    for (final w in cachedWinners) {
      final id = w['id'] as String?;
      if (id == null) continue;
      final winnerXp = (w['weeklyXp'] as num?)?.toInt() ?? 0;
      if (!candidateMap.containsKey(id)) {
        candidateMap[id] = {
          'id': id,
          'displayName': (w['displayName'] as String?) ?? 'Vowl Learner',
          'photoUrl': w['photoUrl'] as String?,
          'weeklyXp': winnerXp,
          'currentStreak': (w['currentStreak'] as num?)?.toInt() ?? 0,
          'totalExp': (w['totalExp'] as num?)?.toInt() ?? 0,
          'weekKey': (w['weekKey'] as String?) ?? resolvedWeekKey,
        };
      } else {
        final existingXp =
            (candidateMap[id]!['weeklyXp'] as num?)?.toInt() ?? 0;
        if (winnerXp > existingXp) {
          candidateMap[id]!['weeklyXp'] = winnerXp;
        }
      }
    }

    final pool = candidateMap.values
        .where((c) => ((c['weeklyXp'] as num?)?.toInt() ?? 0) > 0)
        .toList();
    if (pool.isEmpty) return const [];

    pool.sort((a, b) {
      final bXp = (b['weeklyXp'] as num?)?.toInt() ?? 0;
      final aXp = (a['weeklyXp'] as num?)?.toInt() ?? 0;
      if (bXp != aXp) return bXp.compareTo(aXp);

      final bStreak = (b['currentStreak'] as num?)?.toInt() ?? 0;
      final aStreak = (a['currentStreak'] as num?)?.toInt() ?? 0;
      if (bStreak != aStreak) return bStreak.compareTo(aStreak);

      final bTotal = (b['totalExp'] as num?)?.toInt() ?? 0;
      final aTotal = (a['totalExp'] as num?)?.toInt() ?? 0;
      if (bTotal != aTotal) return bTotal.compareTo(aTotal);

      final aName = (a['displayName'] as String?) ?? '';
      final bName = (b['displayName'] as String?) ?? '';
      return aName.compareTo(bName);
    });

    final top10 = pool.take(10).toList();
    return List.generate(
      top10.length,
      (i) => {...top10[i], 'rank': i + 1},
    );
  }
}
