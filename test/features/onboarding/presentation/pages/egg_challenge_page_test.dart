import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/onboarding/data/egg_challenge_loader.dart';
import 'package:vowl/features/onboarding/domain/placement_engine.dart';
import 'package:vowl/features/onboarding/presentation/pages/egg_challenge_page.dart';
import 'package:vowl/features/onboarding/presentation/widgets/egg_challenge_progress_card.dart';
import 'package:vowl/features/onboarding/presentation/widgets/pre_home_step_header.dart';

class _MockSoundService extends Mock implements SoundService {}

class _MockTtsService extends Mock implements TtsService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockSoundService mockSound;
  late _MockTtsService mockTts;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'sound_enabled': false});
    await PreAuthOnboardingCache.clear();
    VowlMotion.lowAnimationModeOverride.value = true;
    mockSound = _MockSoundService();
    mockTts = _MockTtsService();
    when(() => mockSound.precacheEggSounds()).thenAnswer((_) async {});
    when(() => mockSound.stopAudio()).thenAnswer((_) async {});
    when(() => mockTts.stop()).thenAnswer((_) async {});

    await di.sl.reset();
    di.sl.registerSingleton<LocaleService>(LocaleService());
    di.sl.registerSingleton<SoundService>(mockSound);
    di.sl.registerSingleton<TtsService>(mockTts);
  });

  tearDown(() async {
    VowlMotion.lowAnimationModeOverride.value = false;
    await PreAuthOnboardingCache.clear();
    await di.sl.reset();
  });

  Widget buildApp({
    String userName = 'Alex',
    Size size = const Size(390, 844),
    ThemeData? theme,
    TextDirection direction = TextDirection.ltr,
    double textScale = 1.0,
  }) {
    final router = GoRouter(
      initialLocation: AppRouter.eggChallengeRoute,
      routes: [
        GoRoute(
          path: AppRouter.eggChallengeRoute,
          builder: (_, _) => EggChallengePage(
            userName: userName,
            initialBundle: EggChallengeLoader.fallbackBundle,
          ),
        ),
        GoRoute(
          path: AppRouter.hatchingRoute,
          builder: (_, state) => Scaffold(
            body: Text('HATCHING_${state.uri.queryParameters['name']}'),
          ),
        ),
      ],
    );

    return Directionality(
      textDirection: direction,
      child: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: MaterialApp.router(
          theme: theme ?? AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
  }

  group('EggChallengePage', () {
    testWidgets('completes all 3 adaptive rounds and navigates to /hatching', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.byType(PreHomeStepHeader), findsOneWidget);
      expect(find.byType(EggChallengeProgressCard), findsOneWidget);
      expect(find.text('Check 1 of 3'), findsOneWidget);
      expect(find.text('Listen & Match'), findsOneWidget);

      // Muted mode shows audio clue caption directly.
      expect(
        find.textContaining("Grab an umbrella, it's pouring outside!"),
        findsOneWidget,
      );

      // Round 1 correct choices.
      await tester.tap(find.text('Umbrella'));
      await tester.pump();
      await tester.tap(find.text('Pouring'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      // Round 2 (challenge branch because Round 1 clean & fast).
      expect(find.text('Check 2 of 3'), findsOneWidget);
      expect(find.text('Spot & Fix'), findsOneWidget);
      await tester.tap(find.text('up!'));
      await tester.pump();
      await tester.tap(find.text('off!'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      // Round 3 (advanced branch).
      expect(find.text('Check 3 of 3'), findsOneWidget);
      expect(find.text('Build Phrase'), findsOneWidget);
      for (final chunk in ["I'd love to,", "but I'm", 'totally swamped', 'today!']) {
        await tester.ensureVisible(find.text(chunk));
        await tester.tap(find.text(chunk));
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      expect(find.text('HATCHING_Alex'), findsOneWidget);
      expect(PreAuthOnboardingCache.hasCompletedEggChallengeCached, isTrue);
      expect(PreAuthOnboardingCache.wasSkippedCached, isFalse);
    });

    testWidgets('Pick level skip sheet stops audio cleanly, saves tier, and navigates to /hatching', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pick level'));
      await tester.pumpAndSettle();

      expect(find.text('Pick your comfort level'), findsOneWidget);
      await tester.tap(find.text('Intermediate'));
      await tester.pumpAndSettle();

      verify(() => mockSound.stopAudio()).called(greaterThanOrEqualTo(1));
      expect(PreAuthOnboardingCache.skillTierCached, SkillTier.intermediate);
      expect(PreAuthOnboardingCache.wasSkippedCached, isTrue);
      expect(find.text('HATCHING_Alex'), findsOneWidget);
    });

    testWidgets('survives 320x568 at 2.0x text scale, RTL, Dark and Midnight without overflow', (tester) async {
      await tester.pumpWidget(
        buildApp(
          size: const Size(320, 568),
          theme: AppTheme.darkTheme,
          direction: TextDirection.rtl,
          textScale: 2.0,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(buildApp(theme: AppTheme.midnightTheme));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
