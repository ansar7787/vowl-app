import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/daily_words/data/services/daily_words_service.dart';
import 'package:vowl/features/daily_words/domain/entities/word_progress.dart';
import 'package:vowl/features/home/presentation/utils/home_ritual_service.dart';
import 'package:vowl/features/home/presentation/widgets/home_coin_fly_overlay.dart';

class _MockDailyWordsService extends Mock implements DailyWordsService {}

class _MockHapticService extends Mock implements HapticService {}

class _MockSoundService extends Mock implements SoundService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockDailyWordsService mockDailyWords;
  late _MockHapticService mockHaptic;
  late _MockSoundService mockSound;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    VowlMotion.lowAnimationModeOverride.value = false;
    mockDailyWords = _MockDailyWordsService();
    mockHaptic = _MockHapticService();
    mockSound = _MockSoundService();

    when(() => mockDailyWords.isTodayCompleted).thenReturn(false);
    when(() => mockDailyWords.todayWords).thenReturn(const []);
    when(() => mockDailyWords.wordsForReview).thenReturn(const []);
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockSound.playCoinTally(count: any(named: 'count')))
        .thenAnswer((_) async {});

    if (di.sl.isRegistered<HapticService>()) {
      di.sl.unregister<HapticService>();
    }
    if (di.sl.isRegistered<SoundService>()) {
      di.sl.unregister<SoundService>();
    }
    di.sl.registerSingleton<HapticService>(mockHaptic);
    di.sl.registerSingleton<SoundService>(mockSound);
  });

  tearDown(() {
    VowlMotion.lowAnimationModeOverride.value = false;
    if (di.sl.isRegistered<HapticService>()) {
      di.sl.unregister<HapticService>();
    }
    if (di.sl.isRegistered<SoundService>()) {
      di.sl.unregister<SoundService>();
    }
  });

  group('HomeRitualSnapshot', () {
    test('computes checkpoints, 7-day consistency, and evening urgency', () {
      final now = DateTime(2026, 12, 16, 20, 15); // Wednesday 20:15
      final user = UserEntity(
        id: 'u1',
        email: 'u1@vowl.app',
        currentStreak: 4,
        streakFreezes: 0,
        coins: 600,
        dailyXpHistory: {
          '2026-12-14': 20, // Mon
          '2026-12-15': 15, // Tue
        },
      );

      when(() => mockDailyWords.wordsForReview).thenReturn([
        const WordProgress(
          wordId: 'w1',
          word: 'resilient',
          box: 1,
          nextReviewDate: '2026-12-16',
          learnedDate: '2026-12-14',
        ),
      ]);

      final snap = HomeRitualSnapshot.compute(
        user: user,
        dailyWordsService: mockDailyWords,
        smartFocusDoneToday: true,
        now: now,
      );

      expect(snap.lessonDone, isFalse);
      expect(snap.wordsDone, isFalse);
      expect(snap.reviewOrFocusDone, isTrue);
      expect(snap.completedCount, 1);
      expect(snap.isDailyVaultUnlocked, isFalse);
      expect(snap.reviewDueCount, 1);
      expect(snap.isEveningUrgency, isTrue);
      expect(snap.hoursLeftToday, 4);
      expect(snap.isStreakShieldVulnerable, isTrue);
      expect(snap.weeklyXp, 35);
      expect(snap.activeWeekDays, 2);
      expect(snap.weekDays.length, 7);
      expect(snap.weekDays[0].isCompleted, isTrue); // Mon
      expect(snap.weekDays[1].isCompleted, isTrue); // Tue
      expect(snap.weekDays[2].isToday, isTrue); // Wed
      expect(snap.weekDays[2].isCompleted, isFalse);
      expect(snap.weekDays[0].isMissed, isFalse);
      expect(snap.weekDays[3].isMissed, isFalse); // future Thu
    });

    test('marks past missed days red and restored streak days green', () {
      final now = DateTime(2026, 12, 17, 14, 0); // Thursday
      final broken = UserEntity(
        id: 'u_broken',
        email: 'u@vowl.app',
        currentStreak: 0,
        previousStreak: 3,
        dailyXpHistory: const {'2026-12-14': 25}, // Mon done, Tue & Wed missed
      );
      final brokenSnap = HomeRitualSnapshot.compute(user: broken, now: now);
      expect(brokenSnap.weekDays[0].isCompleted, isTrue);
      expect(brokenSnap.weekDays[1].isMissed, isTrue);
      expect(brokenSnap.weekDays[2].isMissed, isTrue);
      expect(brokenSnap.weekDays[4].isMissed, isFalse); // future Fri

      final restored = broken.copyWith(
        currentStreak: 4,
        previousStreak: 0,
        lastStreakDate: '2026-12-17',
      );
      final restoredSnap = HomeRitualSnapshot.compute(user: restored, now: now);
      expect(restoredSnap.weekDays[1].isRestored, isTrue);
      expect(restoredSnap.weekDays[1].isMissed, isFalse);
      expect(restoredSnap.weekDays[2].isRestored, isTrue);
      expect(restoredSnap.weekDays[2].isMissed, isFalse);

      // Day-1 user who finishes Level 1 today with empty history must NEVER get false missed days.
      const newDay1 = UserEntity(
        id: 'u_day1',
        email: 'd1@vowl.app',
        currentStreak: 1,
        previousStreak: 0,
        completedLevels: {'vocabulary': [1]},
        dailyXpHistory: {},
      );
      final day1Snap = HomeRitualSnapshot.compute(user: newDay1, now: now);
      expect(day1Snap.weekDays.where((d) => d.isMissed), isEmpty);
    });

    test('unlocks vault and clears urgency when daily XP >= 10', () {
      final now = DateTime(2026, 12, 16, 21, 0);
      final user = UserEntity(
        id: 'u1',
        email: 'u1@vowl.app',
        currentStreak: 5,
        streakFreezes: 1,
        coins: 600,
        lastStreakDate: '2026-12-16',
        dailyXpHistory: const {'2026-12-16': 25},
      );

      when(() => mockDailyWords.isTodayCompleted).thenReturn(true);

      final snap = HomeRitualSnapshot.compute(
        user: user,
        dailyWordsService: mockDailyWords,
        wordReviewDoneToday: true,
        now: now,
      );

      expect(snap.lessonDone, isTrue);
      expect(snap.wordsDone, isTrue);
      expect(snap.reviewOrFocusDone, isTrue);
      expect(snap.allCompleted, isTrue);
      expect(snap.isDailyVaultUnlocked, isTrue);
      expect(snap.isEveningUrgency, isFalse);
      expect(snap.isStreakShieldVulnerable, isFalse);
    });
  });

  group('HomeRitualService', () {
    test('persists and loads daily drill flags cleanly', () async {
      final todayKey = HomeRitualSnapshot.formatDateKey(DateTime.now());
      SharedPreferences.setMockInitialValues({
        'vowl_sequence_completed_smart_focus_u1': todayKey,
      });

      await HomeRitualService.markWordReviewCompletedToday('u1');
      final flags = await HomeRitualService.loadTodayDrillFlags('u1');

      expect(flags.smartFocusDone, isTrue);
      expect(flags.rapidRecallDone, isFalse);
      expect(flags.wordReviewDone, isTrue);
    });
  });

  group('HomeCoinFlyOverlay', () {
    testWidgets('animates coin particles cleanly and removes overlay', (
      tester,
    ) async {
      final targetKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  SizedBox(key: targetKey, width: 40, height: 40),
                  ElevatedButton(
                    onPressed: () {
                      HomeCoinFlyOverlay.launch(
                        context,
                        originOffset: const Offset(100, 300),
                        targetKey: targetKey,
                        coins: 50,
                      );
                    },
                    child: const Text('Fly'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Fly'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));
      expect(find.text('+50'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('+50'), findsNothing);

      verify(() => mockHaptic.success()).called(1);
      verify(() => mockSound.playCoinTally(count: 12)).called(1);
    });

    testWidgets('honors reduced motion without inserting overlay animation', (
      tester,
    ) async {
      VowlMotion.lowAnimationModeOverride.value = true;
      final targetKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  HomeCoinFlyOverlay.launch(
                    context,
                    originOffset: const Offset(100, 300),
                    targetKey: targetKey,
                    coins: 100,
                  );
                },
                child: const Text('Fly'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Fly'));
      await tester.pump();
      verify(() => mockHaptic.success()).called(1);
      verify(() => mockSound.playCoinTally(count: 12)).called(1);
    });

    test('clamps off-screen scrolled target offset into visible top-right HUD bounds', () {
      const overlaySize = Size(375, 812);
      const safeTop = 44.0;

      // When target header has scrolled above viewport top (unpinned header),
      // target should smoothly clamp to top-right HUD slot instead of negative dy.
      final scrolledOffTop = HomeCoinFlyOverlay.resolveTargetOffset(
        overlaySize: overlaySize,
        safeTop: safeTop,
        targetLocal: const Offset(305, -140),
      );
      expect(scrolledOffTop.dx, 305.0);
      expect(scrolledOffTop.dy, safeTop + 26.0);

      // When pinned/visible inside viewport, preserves exact target coordinates.
      final visibleTarget = HomeCoinFlyOverlay.resolveTargetOffset(
        overlaySize: overlaySize,
        safeTop: safeTop,
        targetLocal: const Offset(312, 74),
      );
      expect(visibleTarget, const Offset(312, 74));

      // Clamps off-bottom origin safely inside visible viewport.
      final clampedOrigin = HomeCoinFlyOverlay.resolveOriginOffset(
        overlaySize: overlaySize,
        safeTop: safeTop,
        originLocal: const Offset(190, 920),
      );
      expect(clampedOrigin.dy, overlaySize.height - 28.0);
    });
  });
}
