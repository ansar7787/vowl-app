import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
import 'package:vowl/core/utils/welcome_setup_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/onboarding/domain/placement_engine.dart';
import 'package:vowl/features/onboarding/presentation/pages/hatching_page.dart';
import 'package:vowl/features/onboarding/presentation/widgets/hatching_reveal_card.dart';
import 'package:vowl/features/onboarding/presentation/widgets/pre_home_step_header.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _MockSoundService extends Mock implements SoundService {}

class _MockTtsService extends Mock implements TtsService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockAuthBloc mockAuthBloc;
  late _MockSoundService mockSound;
  late _MockTtsService mockTts;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'sound_enabled': false});
    await PreAuthOnboardingCache.clear();
    await WelcomeSetupService.resetSetup();
    VowlMotion.lowAnimationModeOverride.value = true;

    mockAuthBloc = _MockAuthBloc();
    mockSound = _MockSoundService();
    mockTts = _MockTtsService();
    when(() => mockAuthBloc.state).thenReturn(const AuthState.unauthenticated());
    when(() => mockSound.precacheEggSounds()).thenAnswer((_) async {});
    when(() => mockSound.playEggHatchBuildup()).thenAnswer((_) async {});
    when(() => mockSound.playEggHatchBurst()).thenAnswer((_) async {});
    when(() => mockTts.stop()).thenAnswer((_) async {});
    when(
      () => mockTts.preWarm(
        locale: any(named: 'locale'),
        preset: any(named: 'preset'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => mockTts.speak(
        any(),
        locale: any(named: 'locale'),
        rate: any(named: 'rate'),
      ),
    ).thenAnswer((_) async {});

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
    String userName = 'Maya',
    Size size = const Size(390, 844),
    ThemeData? theme,
    TextDirection direction = TextDirection.ltr,
    double textScale = 1.0,
  }) {
    final router = GoRouter(
      initialLocation: AppRouter.hatchingRoute,
      routes: [
        GoRoute(
          path: AppRouter.hatchingRoute,
          builder: (_, _) => HatchingPage(userName: userName),
        ),
        GoRoute(
          path: AppRouter.saveProgressRoute,
          builder: (_, _) => const Scaffold(body: Text('SAVE_PROGRESS_ROUTE')),
        ),
        GoRoute(
          path: AppRouter.signupRoute,
          builder: (_, _) => const Scaffold(body: Text('SIGNUP_ROUTE')),
        ),
        GoRoute(
          path: AppRouter.homeRoute,
          builder: (_, _) => const Scaffold(body: Text('HOME_ROUTE')),
        ),
      ],
    );

    return BlocProvider<AuthBloc>.value(
      value: mockAuthBloc,
      child: Directionality(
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
      ),
    );
  }

  group('HatchingPage', () {
    testWidgets('hatches on tap, displays placement strip & full greeting immediately, supports level adjust & /signup route', (tester) async {
      await PreAuthOnboardingCache.savePlacementResult(
        const PlacementResult(
          tier: SkillTier.advanced,
          score: 92,
          matchedMascotId: 'neon_parrot',
          starterCoins: 100,
        ),
      );

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.byType(PreHomeStepHeader), findsOneWidget);
      expect(find.text('Ready to hatch!'), findsOneWidget);
      expect(find.text('Hatch Buddy'), findsOneWidget);

      // Single-line title parity with zero ellipses/truncation.
      final titleRect = tester.getRect(find.text('Ready to hatch!'));
      expect(titleRect.height, lessThan(34));

      await tester.ensureVisible(find.text('Hatch Buddy'));
      await tester.tap(find.text('Hatch Buddy'));
      await tester.pumpAndSettle();

      expect(find.byType(HatchingRevealCard), findsOneWidget);
      expect(find.text('Unlocked for You'), findsOneWidget);
      expect(find.text('Your Vowl learning partner'), findsOneWidget);
      expect(find.text('Day-1 Focus'), findsOneWidget);
      expect(find.text('Advanced'), findsOneWidget);
      expect(find.text('+100'), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Listen'), findsOneWidget);
      expect(find.text('Switch starter buddies anytime'), findsOneWidget);
      final noteRect = tester.getRect(find.text('Switch starter buddies anytime'));
      expect(noteRect.height, lessThan(24));

      final greetingBeforeAdjust =
          tester.widget<Text>(find.textContaining('your Vowl companion')).data;

      // Adjust Day-1 Focus live from HatchingPage without resetting buddy, greeting, or earned coins.
      await tester.tap(find.text('Adjust'));
      await tester.pumpAndSettle();
      expect(find.text('Choose Day-1 Focus'), findsOneWidget);
      expect(find.text('Starts Day-1 on Flashcards • builds core vocab'), findsOneWidget);

      await tester.tap(find.text('Beginner'));
      await tester.pumpAndSettle();
      expect(find.text('Beginner'), findsOneWidget);
      expect(find.text('+100'), findsOneWidget);
      expect(
        tester.widget<Text>(find.textContaining('your Vowl companion')).data,
        equals(greetingBeforeAdjust),
      );

      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('SAVE_PROGRESS_ROUTE'), findsOneWidget);
      expect(PreAuthOnboardingCache.hasCompletedHatchingCached, isTrue);
      expect(WelcomeSetupService.isCompletedCached, isTrue);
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

      await tester.ensureVisible(find.text('Hatch Buddy'));
      await tester.tap(find.text('Hatch Buddy'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(buildApp(theme: AppTheme.midnightTheme));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('plays buildup swell then burst chime across 1.4s hatch sequence', (tester) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('sound_enabled', true);
      di.sl.registerSingleton<SharedPreferences>(prefs);
      VowlMotion.lowAnimationModeOverride.value = false;

      await tester.pumpWidget(buildApp());
      await tester.pump();
      await tester.ensureVisible(find.text('Hatch Buddy'));
      await tester.tap(find.text('Hatch Buddy'));
      await tester.pump();

      verify(() => mockSound.playEggHatchBuildup()).called(1);
      verifyNever(() => mockSound.playEggHatchBurst());

      await tester.pump(const Duration(milliseconds: 1450));
      verify(() => mockSound.playEggHatchBurst()).called(1);
      expect(find.byType(HatchingRevealCard), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
    });
  });
}
