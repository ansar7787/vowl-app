import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

void main() {
  group('UserEntity', () {
    const tUser = UserEntity(
      id: '1',
      email: 'test@vowl.com',
      totalExp: 500, // Should be Level 3 ((500/250).floor() + 1 = 2+1 = 3)
      categoryStats: {'sentenceCorrection': 50, 'wordReorder': 30},
    );

    test('should calculate level correctly from totalExp', () {
      expect(tUser.level, 3);

      final level10User = tUser.copyWith(totalExp: 2250);
      expect(level10User.level, 10);
    });

    test('should calculate category progress as the max of its subtypes', () {
      // sentenceCorrection and wordReorder are subtypes of Grammar
      expect(tUser.grammarMastery, 50);

      final updatedUser = tUser.copyWith(
        categoryStats: {'sentenceCorrection': 50, 'wordReorder': 80},
      );
      expect(updatedUser.grammarMastery, 80);
    });

    test('should identify if double XP is active', () {
      final inactiveUser = tUser.copyWith(doubleXPExpiry: null);
      expect(inactiveUser.isDoubleXPActive, false);

      final activeUser = tUser.copyWith(
        doubleXPExpiry: DateTime.now().add(const Duration(hours: 1)),
      );
      expect(activeUser.isDoubleXPActive, true);

      final expiredUser = tUser.copyWith(
        doubleXPExpiry: DateTime.now().subtract(const Duration(hours: 1)),
      );
      expect(expiredUser.isDoubleXPActive, false);
    });

    test('should identify if VIP gift is available', () {
      final nonPremiumUser = tUser.copyWith(isPremium: false);
      expect(nonPremiumUser.isVipGiftAvailable, false);

      final premiumUser = tUser.copyWith(
        isPremium: true,
        lastVipGiftDate: DateTime.now().subtract(const Duration(days: 1)),
      );
      expect(premiumUser.isVipGiftAvailable, true);

      final premiumUserAlreadyClaimed = tUser.copyWith(
        isPremium: true,
        lastVipGiftDate: DateTime.now(),
      );
      expect(premiumUserAlreadyClaimed.isVipGiftAvailable, false);
    });

    test('getSafeDisplayName returns valid displayName when present', () {
      final user = tUser.copyWith(displayName: 'Alice Johnson');
      expect(user.getSafeDisplayName(), 'Alice Johnson');
      expect(user.safeDisplayName, 'Alice Johnson');
    });

    test(
      'getSafeDisplayName sanitizes "Unknown User" and formats from email',
      () {
        const user = UserEntity(
          id: '2',
          email: 'alex.smith@example.com',
          displayName: 'Unknown User',
          dailyXpHistory: {},
        );
        expect(user.getSafeDisplayName(), 'Alex Smith');
        expect(user.safeDisplayName, 'Alex Smith');
      },
    );

    test(
      'getSafeDisplayName sanitizes "unknown" and formats dotted/dashed email prefix',
      () {
        const user = UserEntity(
          id: '3',
          email: 'john_doe-42@example.com',
          displayName: 'Unknown',
          dailyXpHistory: {},
        );
        expect(user.getSafeDisplayName(), 'John Doe');
      },
    );

    test(
      'getSafeDisplayName sanitizes "Vowl Learner" and formats from email',
      () {
        const user = UserEntity(
          id: '4',
          email: 'ayesha.friend@example.com',
          displayName: 'Vowl Learner',
          dailyXpHistory: {},
        );
        expect(user.getSafeDisplayName(), 'Ayesha Friend');
        expect(user.safeDisplayName, 'Ayesha Friend');
      },
    );

    test(
      'getSafeDisplayName uses custom fallback when name is invalid and email is empty',
      () {
        const user = UserEntity(
          id: '99',
          email: '',
          displayName: 'Unknown User',
          dailyXpHistory: {},
        );
        expect(user.getSafeDisplayName(fallback: 'Champion'), 'Champion');
        expect(user.safeDisplayName, 'Vowl Learner');
      },
    );

    test(
      'isTodayActive correctly evaluates activity from dailyXpHistory and login streak',
      () {
        final now = DateTime.now();
        final todayKey =
            '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
        final yesterdayKey =
            '${now.year}-${now.month.toString().padLeft(2, '0')}-${(now.day - 1).toString().padLeft(2, '0')}';

        // 1. Inactive user with empty history
        const inactiveUser = UserEntity(id: 'inact', email: 'inact@vowl.app');
        expect(inactiveUser.isTodayActive, false);

        // 2. Active user with XP logged today
        final activeXpUser = UserEntity(
          id: 'act_xp',
          email: 'act@vowl.app',
          dailyXpHistory: {todayKey: 50},
        );
        expect(activeXpUser.isTodayActive, true);

        // 3. Inactive user with only yesterday XP
        final yesterdayXpUser = UserEntity(
          id: 'yest_xp',
          email: 'yest@vowl.app',
          dailyXpHistory: {yesterdayKey: 50},
        );
        expect(yesterdayXpUser.isTodayActive, false);

        // 4. Active user logged in today with active streak
        final loggedInStreakUser = UserEntity(
          id: 'login_streak',
          email: 'login@vowl.app',
          lastLoginDate: now,
          currentStreak: 4,
        );
        expect(loggedInStreakUser.isTodayActive, true);
      },
    );

    test('hasCompletedDailyGoal evaluates todayExp and lastStreakDate', () {
      final now = DateTime.now();
      final todayKey =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      // 1. Inactive user has not completed daily goal
      const inactiveUser = UserEntity(id: 'inact', email: 'inact@vowl.app');
      expect(inactiveUser.hasCompletedDailyGoal, false);

      // 2. User with todayExp > 0 has completed daily goal
      final xpUser = UserEntity(
        id: 'xp',
        email: 'xp@vowl.app',
        dailyXpHistory: {todayKey: 25},
      );
      expect(xpUser.hasCompletedDailyGoal, true);

      // 3. User with lastStreakDate == todayKey has completed daily goal (even if replay 0 XP)
      const streakUser = UserEntity(
        id: 'streak',
        email: 'streak@vowl.app',
        lastStreakDate: '9999-12-31',
      );
      expect(streakUser.hasCompletedDailyGoal, false);

      final streakTodayUser = UserEntity(
        id: 'streak_today',
        email: 'streak@vowl.app',
        lastStreakDate: todayKey,
      );
      expect(streakTodayUser.hasCompletedDailyGoal, true);
    });

    test('supports phaseProgress tracking and phase query helpers', () {
      const user = UserEntity(
        id: 'phase_user',
        email: 'phase@vowl.app',
        phaseProgress: {
          'flashcards': {
            '1': {'learn', 'practice'},
          },
        },
      );

      expect(user.getCompletedPhases('flashcards', 1), equals({'learn', 'practice'}));
      expect(user.isPhaseCompleted('flashcards', 1, 'learn'), isTrue);
      expect(user.isPhaseCompleted('flashcards', 1, 'practice'), isTrue);
      expect(user.isPhaseCompleted('flashcards', 1, 'test'), isFalse);
      expect(user.getCompletedPhases('flashcards', 2), isEmpty);

      final updated = user.copyWith(
        phaseProgress: {
          'flashcards': {
            '1': {'learn', 'practice', 'test'},
          },
        },
      );
      expect(updated.isPhaseCompleted('flashcards', 1, 'test'), isTrue);
    });

    test('resolves and updates per-buddy nicknames without bleeding across buddies', () {
      const legacyUser = UserEntity(
        id: 'legacy',
        email: 'legacy@vowl.app',
        vowlMascot: 'vowl_prime',
        buddyNickname: 'Bro',
      );
      expect(legacyUser.getBuddyNickname('vowl_prime'), 'Bro');
      expect(legacyUser.getBuddyNickname('crystal_swan'), isNull);

      final renamedSwan = legacyUser.updatedBuddyNicknames(
        mascotId: 'crystal_swan',
        nickname: 'Nila',
      );
      expect(renamedSwan, equals({'vowl_prime': 'Bro', 'crystal_swan': 'Nila'}));

      final multiUser = legacyUser.copyWith(
        vowlMascot: 'crystal_swan',
        buddyNickname: null,
        buddyNicknames: renamedSwan,
      );
      expect(multiUser.getBuddyNickname('vowl_prime'), 'Bro');
      expect(multiUser.getBuddyNickname('crystal_swan'), 'Nila');
      expect(multiUser.getBuddyNickname('neon_parrot'), isNull);

      final resetOllie = multiUser.updatedBuddyNicknames(
        mascotId: 'vowl_prime',
        nickname: null,
      );
      expect(resetOllie, equals({'crystal_swan': 'Nila'}));
    });
  });
}
