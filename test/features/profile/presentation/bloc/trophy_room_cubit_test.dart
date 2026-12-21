import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/profile/domain/models/trophy_metadata.dart';
import 'package:vowl/features/profile/presentation/bloc/trophy_room_cubit.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('TrophyRoomCubit & TrophyMetadata', () {
    test('deduplicates canonical aliases, surfaces claimables first & computes unstoppable via todayExp', () {
      final now = DateTime.now();
      final todayKey = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final user = UserEntity(
        id: 't-u1',
        email: 'trophy@vowl.app',
        badges: const ['novice_speaking', 'scholar_speaking', 'master_speaking', 'speaking_master', 'novice_grammar'],
        claimedBadgeRewards: const ['scholar_speaking', 'novice_grammar'],
        unlockedLevels: const {'grammar': 20},
        dailyXpHistory: {'2020-01-01': 999, todayKey: 150},
      );

      final cubit = TrophyRoomCubit(user.badges, user: user);
      addTearDown(cubit.close);

      // Deduplicated: master_speaking + speaking_master collapse to 1 entry (total 4 unique)
      expect(cubit.state.allEarnedBadges.length, 4);
      expect(cubit.state.claimableBadgeIds, containsAll(['novice_speaking', 'master_speaking']));
      expect(cubit.state.claimableBadgeIds, isNot(contains('scholar_speaking')));

      // Unclaimed earned badge ('novice_speaking') sorted BEFORE claimed ('scholar_speaking', 'novice_grammar')
      expect(cubit.state.filteredEarnedBadges, ['novice_speaking', 'scholar_speaking', 'novice_grammar']);

      // Closest locked trophy should be 'scholar_grammar' (20/25 = 80%)
      expect(cubit.state.nextInReachBadgeId, 'scholar_grammar');
      expect(cubit.state.nextInReachProgress, closeTo(0.8, 0.01));
      expect(cubit.state.filteredLockedBadges.first, 'scholar_grammar');

      // Unstoppable reads todayExp (150/300 = 0.5), NOT unordered old map entries (999)
      final unstoppableMeta = TrophyMetadata.forId('unstoppable');
      expect(unstoppableMeta.calculateProgress(user, user.badges), closeTo(0.5, 0.01));
      expect(unstoppableMeta.getProgressLabel(user, user.badges), '150 / 300 XP');
    });

    test('filters cleanly between Standard, Legendary & Claimable categories', () {
      const user = UserEntity(
        id: 't-u2',
        email: 'trophy2@vowl.app',
        badges: ['novice_speaking', 'master_speaking', 'streak_7'],
        claimedBadgeRewards: ['streak_7'],
      );
      final cubit = TrophyRoomCubit(user.badges, user: user);
      addTearDown(cubit.close);

      cubit.updateCategory('claimable');
      expect(cubit.state.filteredEarnedBadges, ['master_speaking', 'novice_speaking']);
      expect(cubit.state.filteredLockedBadges, isEmpty);

      cubit.updateCategory('all');
      cubit.updateFilter(TrophyFilter.legendary);
      expect(cubit.state.filteredEarnedBadges, ['master_speaking']);
      expect(cubit.state.filteredLockedBadges.length, 9);
    });
  });
}
