import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/features/onboarding/domain/placement_engine.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PreAuthOnboardingCache.clear();
  });

  group('PreAuthOnboardingCache', () {
    test('persists and restores nickname, placement result, buddy nickname, and hatching', () async {
      await PreAuthOnboardingCache.saveUserNickname('  Alex  ');
      await PreAuthOnboardingCache.savePlacementResult(
        const PlacementResult(
          tier: SkillTier.intermediate,
          score: 64,
          matchedMascotId: 'neon_parrot',
          starterCoins: 75,
        ),
      );
      await PreAuthOnboardingCache.saveBuddyNickname('Kiwi');
      await PreAuthOnboardingCache.markHatchingCompleted();

      await PreAuthOnboardingCache.loadCached();

      expect(PreAuthOnboardingCache.userNicknameCached, 'Alex');
      expect(PreAuthOnboardingCache.hasCompletedEggChallengeCached, isTrue);
      expect(PreAuthOnboardingCache.skillTierCached, SkillTier.intermediate);
      expect(PreAuthOnboardingCache.placementScoreCached, 64);
      expect(PreAuthOnboardingCache.matchedMascotIdCached, 'neon_parrot');
      expect(PreAuthOnboardingCache.buddyNicknameCached, 'Kiwi');
      expect(PreAuthOnboardingCache.starterCoinsCached, 75);
      expect(PreAuthOnboardingCache.hasCompletedHatchingCached, isTrue);
    });

    test('clear resets both disk and in-memory state', () async {
      await PreAuthOnboardingCache.savePlacementResult(
        PlacementEngine.fromManualTier(SkillTier.advanced),
      );
      await PreAuthOnboardingCache.markHatchingCompleted();

      await PreAuthOnboardingCache.clear();
      await PreAuthOnboardingCache.loadCached();

      expect(PreAuthOnboardingCache.hasCompletedEggChallengeCached, isFalse);
      expect(PreAuthOnboardingCache.hasCompletedHatchingCached, isFalse);
      expect(PreAuthOnboardingCache.hasCompletedOrSyncedHatching, isFalse);
      expect(PreAuthOnboardingCache.skillTierCached, isNull);
      expect(PreAuthOnboardingCache.matchedMascotIdCached, isNull);
      expect(PreAuthOnboardingCache.starterCoinsCached, 0);
    });

    test(
      'clear(markSyncedIfHatched: true) keeps session flag while wiping pending sync data',
      () async {
        await PreAuthOnboardingCache.savePlacementResult(
          PlacementEngine.fromManualTier(SkillTier.intermediate),
        );
        await PreAuthOnboardingCache.markHatchingCompleted();

        await PreAuthOnboardingCache.clear(markSyncedIfHatched: true);

        expect(PreAuthOnboardingCache.hasPendingSyncData, isFalse);
        expect(PreAuthOnboardingCache.hasCompletedHatchingCached, isFalse);
        expect(PreAuthOnboardingCache.hasCompletedOrSyncedHatching, isTrue);

        // Full logout clear resets the session flag as well.
        await PreAuthOnboardingCache.clear();
        expect(PreAuthOnboardingCache.hasCompletedOrSyncedHatching, isFalse);
      },
    );
  });
}
