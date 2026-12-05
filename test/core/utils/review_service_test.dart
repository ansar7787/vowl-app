import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/utils/review_service.dart';

class MockInAppReview extends Mock implements InAppReview {}

class MockNetworkInfo extends Mock implements NetworkInfo {}

void main() {
  late MockInAppReview mockInAppReview;
  late MockNetworkInfo mockNetworkInfo;
  late DateTime fakeNow;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    mockInAppReview = MockInAppReview();
    mockNetworkInfo = MockNetworkInfo();
    fakeNow = DateTime(2026, 12, 1, 12, 0);

    when(() => mockInAppReview.isAvailable()).thenAnswer((_) async => true);
    when(() => mockInAppReview.requestReview()).thenAnswer((_) async {});
    when(() => mockInAppReview.openStoreListing()).thenAnswer((_) async {});
    when(() => mockNetworkInfo.hasRealConnection).thenAnswer((_) async => true);
  });

  InAppReviewService createService({
    Future<bool> Function(Uri uri)? storeUrlLauncher,
  }) {
    return InAppReviewService(
      inAppReview: mockInAppReview,
      networkInfo: mockNetworkInfo,
      nowProvider: () => fakeNow,
      storeUrlLauncher: storeUrlLauncher,
    );
  }

  group('InAppReviewService', () {
    test(
      'triggers native review only on 3rd completed quest with >= 2 stars',
      () async {
        final service = createService();

        await service.notifyQuestCompleted(stars: 3);
        await service.notifyQuestCompleted(stars: 2);
        verifyNever(() => mockInAppReview.requestReview());

        // 3rd quest with only 1 star should NOT trigger yet
        await service.notifyQuestCompleted(stars: 1);
        verifyNever(() => mockInAppReview.requestReview());

        // 4th quest with 3 stars triggers native review
        await service.notifyQuestCompleted(stars: 3);
        verify(() => mockInAppReview.requestReview()).called(1);
      },
    );

    test('defers review when device is offline without burning cooldown', () async {
      when(() => mockNetworkInfo.hasRealConnection).thenAnswer((_) async => false);
      final service = createService();

      await service.notifyQuestCompleted(stars: 3);
      await service.notifyQuestCompleted(stars: 3);
      await service.notifyQuestCompleted(stars: 3);
      verifyNever(() => mockInAppReview.requestReview());

      // Come back online and complete one more quest -> triggers immediately
      when(() => mockNetworkInfo.hasRealConnection).thenAnswer((_) async => true);
      await service.notifyQuestCompleted(stars: 3);
      verify(() => mockInAppReview.requestReview()).called(1);
    });

    test('enforces 30-day cooldown after successful review request', () async {
      final service = createService();

      // First trigger at day 0
      for (int i = 0; i < 3; i++) {
        await service.notifyQuestCompleted(stars: 3);
      }
      verify(() => mockInAppReview.requestReview()).called(1);

      // Day 15: 3 more quests should NOT trigger
      fakeNow = fakeNow.add(const Duration(days: 15));
      for (int i = 0; i < 3; i++) {
        await service.notifyQuestCompleted(stars: 3);
      }
      verifyNever(() => mockInAppReview.requestReview());

      // Day 31: next quest triggers again
      fakeNow = fakeNow.add(const Duration(days: 16));
      await service.notifyQuestCompleted(stars: 3);
      verify(() => mockInAppReview.requestReview()).called(1);
    });

    test('does not burn cooldown when isAvailable() returns false', () async {
      when(() => mockInAppReview.isAvailable()).thenAnswer((_) async => false);
      final service = createService();

      for (int i = 0; i < 3; i++) {
        await service.notifyQuestCompleted(stars: 3);
      }
      verifyNever(() => mockInAppReview.requestReview());

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(InAppReviewService.keyLastPromptTime), isNull);
    });

    test('triggerReviewPrompt(force: true) bypasses cooldown gate', () async {
      final service = createService();

      await service.triggerReviewPrompt();
      verify(() => mockInAppReview.requestReview()).called(1);

      // Within cooldown, non-forced is skipped
      await service.triggerReviewPrompt(force: false);
      verifyNever(() => mockInAppReview.requestReview());

      // Forced bypasses cooldown
      await service.triggerReviewPrompt(force: true);
      verify(() => mockInAppReview.requestReview()).called(1);
    });

    test('openStoreListing falls back to Play Store URL when SDK throws', () async {
      when(() => mockInAppReview.openStoreListing()).thenThrow(Exception('fail'));
      final launched = <Uri>[];
      final service = createService(
        storeUrlLauncher: (uri) async {
          launched.add(uri);
          return uri.scheme == 'https';
        },
      );

      final result = await service.openStoreListing();
      expect(result, isTrue);
      expect(launched.length, 2);
      expect(launched.first.scheme, 'market');
      expect(launched.last.toString(), contains('com.vowl.app'));
    });
  });
}
