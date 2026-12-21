import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/home/presentation/utils/home_rank_snapshot.dart';
import 'package:vowl/features/home/presentation/utils/home_screen_services.dart';

void main() {
  test('HomeRankSnapshot value equality and copyWith handle clears safely', () {
    const loading = HomeRankSnapshot.loading();
    expect(loading.isLoading, isTrue);
    expect(loading.loadFailed, isFalse);
    expect(loading.globalRank, isNull);
    expect(loading.allTimeRank, isNull);

    const idle = HomeRankSnapshot.idle();
    expect(idle.isLoading, isFalse);
    expect(idle == loading, isFalse);

    final ranked = loading.copyWith(
      globalRank: 12,
      rankChase: (nextRank: 11, xpToNext: 35),
      allTimeRank: 5,
      allTimeChase: (nextRank: 4, xpToNext: 120),
      allTimeProgress: 0.75,
      isLoading: false,
    );
    expect(ranked.globalRank, 12);
    expect(ranked.rankChase?.nextRank, 11);
    expect(ranked.rankChase?.xpToNext, 35);
    expect(ranked.allTimeRank, 5);
    expect(ranked.allTimeChase?.nextRank, 4);
    expect(ranked.allTimeChase?.xpToNext, 120);
    expect(ranked.allTimeProgress, 0.75);
    expect(ranked.isLoading, isFalse);

    final cleared = ranked.copyWith(
      clearGlobalRank: true,
      clearRankChase: true,
      clearAllTimeRank: true,
      clearAllTimeChase: true,
      clearAllTimeProgress: true,
    );
    expect(cleared, idle);
    expect(cleared.hashCode, idle.hashCode);
  });

  test('computeRankSnapshotFromUsers separates weekly and global all-time ranks', () {
    final now = DateTime.now().toUtc();
    final todayKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final me = UserEntity(
      id: 'me',
      email: 'me@vowl.app',
      totalExp: 400,
      dailyXpHistory: {todayKey: 80},
    );
    final weeklyTop = UserEntity(
      id: 'wk_top',
      email: 'wk@vowl.app',
      totalExp: 200,
      dailyXpHistory: {todayKey: 100},
    );
    final allTimeTop = UserEntity(
      id: 'all_top',
      email: 'all@vowl.app',
      totalExp: 1000,
      dailyXpHistory: {todayKey: 10},
    );

    final snap = HomeScreenServices.computeRankSnapshotFromUsers(
      rawUsers: [me, weeklyTop, allTimeTop],
      currentUser: me,
    );

    expect(snap.globalRank, 2); // weekly: wk_top (100) > me (80) > all_top (10)
    expect(snap.rankChase?.nextRank, 1);
    expect(snap.rankChase?.xpToNext, 21); // 100 - 80 + 1

    expect(snap.allTimeRank, 2); // global: all_top (1000) > me (400) > wk_top (200)
    expect(snap.allTimeChase?.nextRank, 1);
    expect(snap.allTimeChase?.xpToNext, 601); // 1000 - 400 + 1
    expect(snap.allTimeProgress, closeTo(0.4, 0.001));
  });
}
