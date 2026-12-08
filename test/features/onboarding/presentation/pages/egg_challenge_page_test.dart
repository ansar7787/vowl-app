import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/features/onboarding/data/egg_challenge_loader.dart';
import 'package:vowl/features/onboarding/domain/placement_engine.dart';
import 'package:vowl/features/onboarding/presentation/pages/egg_challenge_page.dart';
import 'package:vowl/features/onboarding/presentation/widgets/pre_home_step_header.dart';
import 'package:vowl/features/onboarding/presentation/widgets/progressive_egg_widget.dart';

class MockHapticService extends Mock implements HapticService {}

class MockTtsService extends Mock implements TtsService {}

class MockSoundService extends Mock implements SoundService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockHapticService mockHaptic;
  late MockTtsService mockTts;
  late MockSoundService mockSound;

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({});
    TtsVoiceHelper.invalidatePresetCache();
    await PreAuthOnboardingCache.clear();

    mockHaptic = MockHapticService();
    mockTts = MockTtsService();
    mockSound = MockSoundService();
    when(() => mockHaptic.light()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.heavy()).thenAnswer((_) async {});
    when(() => mockHaptic.rhythmicTick()).thenAnswer((_) async {});
    when(() => mockSound.playEggTapPop()).thenAnswer((_) async {});
    when(() => mockSound.playEggGlitchZap()).thenAnswer((_) async {});
    when(() => mockSound.playEggCrack(any())).thenAnswer((_) async {});
    when(() => mockSound.playSoftWrong()).thenAnswer((_) async {});
    when(() => mockSound.precacheEggSounds()).thenAnswer((_) async {});
    when(() => mockSound.stopAudio()).thenAnswer((_) async {});
    when(
      () => mockTts.speak(
        any(),
        rate: any(named: 'rate'),
        locale: any(named: 'locale'),
        pauseMarkers: any(named: 'pauseMarkers'),
        forcedPreset: any(named: 'forcedPreset'),
      ),
    ).thenAnswer((_) async {});
    when(() => mockTts.stop()).thenAnswer((_) async {});

    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
    if (di.sl.isRegistered<TtsService>()) di.sl.unregister<TtsService>();
    if (di.sl.isRegistered<SoundService>()) di.sl.unregister<SoundService>();
    di.sl.registerSingleton<HapticService>(mockHaptic);
    di.sl.registerSingleton<TtsService>(mockTts);
    di.sl.registerSingleton<SoundService>(mockSound);
  });

  tearDown(() async {
    VowlMotion.lowAnimationModeOverride.value = false;
    TtsVoiceHelper.invalidatePresetCache();
    await PreAuthOnboardingCache.clear();
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
    if (di.sl.isRegistered<TtsService>()) di.sl.unregister<TtsService>();
    if (di.sl.isRegistered<SoundService>()) di.sl.unregister<SoundService>();
  });

  Widget buildHarness({String userName = 'Aria'}) {
    final router = GoRouter(
      initialLocation: AppRouter.eggChallengeRoute,
      routes: [
        GoRoute(
          path: AppRouter.eggChallengeRoute,
          builder: (context, state) => EggChallengePage(
            userName: userName,
            initialBundle: EggChallengeLoader.fallbackBundle,
          ),
        ),
        GoRoute(
          path: AppRouter.hatchingRoute,
          builder: (context, state) => Scaffold(
            body: Center(
              child: Text('HATCHING_${state.uri.queryParameters['name']}'),
            ),
          ),
        ),
        GoRoute(
          path: AppRouter.welcomeSetupRoute,
          builder: (context, state) =>
              const Scaffold(body: Center(child: Text('WELCOME_SETUP'))),
        ),
      ],
    );

    return ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (context, child) => MaterialApp.router(routerConfig: router),
    );
  }

  group('EggChallengePage Widget Tests', () {
    testWidgets(
      'completes all 3 adaptive arcade rounds and saves Advanced tier + Sky',
      (tester) async {
        tester.view.physicalSize = const Size(390 * 2, 844 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(buildHarness(userName: 'Aria'));
        await tester.pumpAndSettle();

        // Header remains pinned consistently at the top of the screen
        expect(
          tester.getTopLeft(find.byType(PreHomeStepHeader)).dy,
          lessThan(80.0),
        );

        // Round 1: Echo Bubbles
        expect(find.text('Pop the 2 bubbles you hear!'), findsOneWidget);
        await tester.tap(find.text('Umbrella'));
        await tester.pump();
        await tester.tap(find.text('Pouring'));
        await tester.pump(const Duration(milliseconds: 950));
        await tester.pump(const Duration(milliseconds: 400));

        // Round 2: Challenge branch of Glitch Zap hides purple pre-highlight on glitch token
        expect(
          find.text(
            'Tap the word that sounds off, then snap the natural phrase!',
          ),
          findsOneWidget,
        );
        final glitchChipContainer = tester.widget<AnimatedContainer>(
          find
              .ancestor(
                of: find.text('up!'),
                matching: find.byType(AnimatedContainer),
              )
              .first,
        );
        final glitchDeco = glitchChipContainer.decoration! as BoxDecoration;
        expect((glitchDeco.border! as Border).top.color, Colors.transparent);
        await tester.tap(find.text('up!'));
        await tester.pump();
        await tester.tap(find.text('off!'));
        await tester.pump(const Duration(milliseconds: 950));
        await tester.pump(const Duration(milliseconds: 400));

        // Round 3: Advanced Rune Lock (4 chunks)
        expect(
          find.text('Tap the stones in order to lock the shell!'),
          findsOneWidget,
        );
        await tester.tap(find.text("I'd love to,"));
        await tester.pump();
        await tester.tap(find.text("but I'm"));
        await tester.pump();
        await tester.tap(find.text('totally swamped'));
        await tester.pump();
        await tester.tap(find.text('today!'));
        await tester.pump(const Duration(milliseconds: 950));
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 60));
        }

        expect(find.text('HATCHING_Aria'), findsOneWidget);
        expect(PreAuthOnboardingCache.hasCompletedEggChallengeCached, isTrue);
        expect(PreAuthOnboardingCache.skillTierCached, SkillTier.advanced);
        expect(PreAuthOnboardingCache.matchedMascotIdCached, 'neon_parrot');
        expect(PreAuthOnboardingCache.starterCoinsCached, 100);
        verify(() => mockSound.precacheEggSounds()).called(1);
        verify(() => mockSound.playEggTapPop()).called(4);
        verify(() => mockSound.playEggGlitchZap()).called(1);
        verify(() => mockSound.playEggCrack(1)).called(1);
        verify(() => mockSound.playEggCrack(2)).called(1);
        verify(() => mockSound.playEggCrack(3)).called(1);
        verify(() => mockHaptic.rhythmicTick()).called(1);
        verify(() => mockHaptic.heavy()).called(1);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'shows caption automatically when sound is muted in SharedPreferences',
      (tester) async {
        tester.view.physicalSize = const Size(390 * 2, 844 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        SharedPreferences.setMockInitialValues({'sound_enabled': false});
        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();

        expect(
          find.text('"Grab an umbrella, it\'s pouring outside!"'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'subtle Skip sheet lets user pick level manually and routes to hatching',
      (tester) async {
        tester.view.physicalSize = const Size(390 * 2, 844 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(buildHarness(userName: 'Aria'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Skip'));
        await tester.pumpAndSettle();

        expect(find.text('Pick your comfort level'), findsOneWidget);
        await tester.tap(find.text('Intermediate'));
        await tester.pumpAndSettle();

        expect(find.text('HATCHING_Aria'), findsOneWidget);
        expect(PreAuthOnboardingCache.skillTierCached, SkillTier.intermediate);
        expect(PreAuthOnboardingCache.matchedMascotIdCached, 'crystal_swan');
        expect(PreAuthOnboardingCache.starterCoinsCached, 50);
        expect(PreAuthOnboardingCache.wasSkippedCached, isTrue);
      },
    );

    testWidgets(
      'skips post-answer Round 3 TTS to avoid audio cutoff and navigates cleanly to HatchingPage',
      (tester) async {
        tester.view.physicalSize = const Size(390 * 2, 844 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(buildHarness(userName: 'Aria'));
        await tester.pumpAndSettle();

        // Warm-up challenge egg keeps standard lighter crack visuals
        final eggWidget = tester.widget<ProgressiveEggWidget>(
          find.byType(ProgressiveEggWidget),
        );
        expect(eggWidget.dramaticHatch, isFalse);

        // Round 1
        await tester.tap(find.text('Umbrella'));
        await tester.pump();
        await tester.tap(find.text('Pouring'));
        await tester.pump(const Duration(milliseconds: 950));
        await tester.pump(const Duration(milliseconds: 400));

        // Round 2
        await tester.tap(find.text('up!'));
        await tester.pump();
        await tester.tap(find.text('off!'));
        await tester.pump(const Duration(milliseconds: 950));
        await tester.pump(const Duration(milliseconds: 400));

        // Round 3
        await tester.tap(find.text("I'd love to,"));
        await tester.pump();
        await tester.tap(find.text("but I'm"));
        await tester.pump();
        await tester.tap(find.text('totally swamped'));
        await tester.pump();
        await tester.tap(find.text('today!'));

        // Transitions cleanly after the 850ms reaction pause without speaking Round 3 audioAfterSnap
        await tester.pump(const Duration(milliseconds: 950));
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 60));
        }

        verifyNever(
          () => mockTts.speak(
            any(that: contains("I'd love to")),
            rate: any(named: 'rate'),
            locale: any(named: 'locale'),
            pauseMarkers: any(named: 'pauseMarkers'),
            forcedPreset: any(named: 'forcedPreset'),
          ),
        );
        expect(find.text('HATCHING_Aria'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'shuffles Round 1 bubbles, Round 2 orbs, and Round 3 runes so screen order differs from raw JSON order',
      (tester) async {
        tester.view.physicalSize = const Size(390 * 2, 844 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(buildHarness(userName: 'Aria'));
        await tester.pumpAndSettle();

        // Round 1 bubbles should not match raw fallbackBundle order
        final bubbleLabels = EggChallengeLoader.fallbackBundle.entryEcho.bubbles
            .map((b) => b.label)
            .toList();
        final renderedBubbles = bubbleLabels
            .map((label) => (label, tester.getTopLeft(find.text(label))))
            .toList()
          ..sort((a, b) {
            final dyCmp = a.$2.dy.compareTo(b.$2.dy);
            return dyCmp != 0 ? dyCmp : a.$2.dx.compareTo(b.$2.dx);
          });
        expect(
          renderedBubbles.map((e) => e.$1).toList(),
          isNot(equals(bubbleLabels)),
        );

        await tester.tap(find.text('Umbrella'));
        await tester.pump();
        await tester.tap(find.text('Pouring'));
        await tester.pump(const Duration(milliseconds: 950));
        await tester.pump(const Duration(milliseconds: 400));

        // Round 2 orbs should not match raw fallbackBundle order
        final orbWords = EggChallengeLoader
            .fallbackBundle
            .glitchBranches['challenge']!
            .replacementOrbs
            .map((o) => o.word)
            .toList();
        final renderedOrbs = orbWords
            .map((word) => (word, tester.getTopLeft(find.text(word))))
            .toList()
          ..sort((a, b) {
            final dyCmp = a.$2.dy.compareTo(b.$2.dy);
            return dyCmp != 0 ? dyCmp : a.$2.dx.compareTo(b.$2.dx);
          });
        expect(
          renderedOrbs.map((e) => e.$1).toList(),
          isNot(equals(orbWords)),
        );

        await tester.tap(find.text('up!'));
        await tester.pump();
        await tester.tap(find.text('off!'));
        await tester.pump(const Duration(milliseconds: 950));
        await tester.pump(const Duration(milliseconds: 400));

        // Round 3 rune stones should never start in solved order
        final runeChunks = EggChallengeLoader
            .fallbackBundle
            .runeBranches['advanced']!
            .orderedChunks;
        final renderedRunes = runeChunks
            .map((chunk) => (chunk, tester.getTopLeft(find.text(chunk))))
            .toList()
          ..sort((a, b) {
            final dyCmp = a.$2.dy.compareTo(b.$2.dy);
            return dyCmp != 0 ? dyCmp : a.$2.dx.compareTo(b.$2.dx);
          });
        expect(
          renderedRunes.map((e) => e.$1).toList(),
          isNot(equals(runeChunks)),
        );
      },
    );
  });
}
