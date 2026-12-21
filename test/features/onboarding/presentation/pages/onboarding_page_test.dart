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
import 'package:vowl/core/utils/onboarding_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:vowl/features/onboarding/presentation/widgets/onboarding_scene_part1.dart';
import 'package:vowl/features/onboarding/presentation/widgets/onboarding_scene_part2.dart';
import 'package:vowl/features/onboarding/presentation/widgets/onboarding_slides_data.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockAuthBloc mockAuthBloc;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    OnboardingService.refreshCacheFromValue(false);
    VowlMotion.lowAnimationModeOverride.value = true;
    mockAuthBloc = _MockAuthBloc();
    when(() => mockAuthBloc.state).thenReturn(const AuthState.unauthenticated());

    await di.sl.reset();
    di.sl.registerSingleton<LocaleService>(LocaleService());
  });

  tearDown(() async {
    VowlMotion.lowAnimationModeOverride.value = false;
    await di.sl.reset();
  });

  Widget buildApp({
    Size size = const Size(390, 844),
    ThemeData? theme,
    TextDirection direction = TextDirection.ltr,
    double textScale = 1.0,
  }) {
    final router = GoRouter(
      initialLocation: AppRouter.onboardingRoute,
      routes: [
        GoRoute(
          path: AppRouter.onboardingRoute,
          builder: (_, _) => const OnboardingPage(),
        ),
        GoRoute(
          path: AppRouter.welcomeSetupRoute,
          builder: (_, _) => const Scaffold(body: Text('WELCOME_SETUP_ROUTE')),
        ),
        GoRoute(
          path: AppRouter.loginRoute,
          builder: (_, _) => const Scaffold(body: Text('LOGIN_ROUTE')),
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

  group('OnboardingPage', () {
    testWidgets(
      'renders uniform 2-line Bento cards and progresses Slides 1..4 cleanly in reduced-motion',
      (tester) async {
        for (final slide in kOnboardingSlides) {
          expect(slide.capabilities.length, 3);
          for (final cap in slide.capabilities) {
            expect(cap.label.split('\n').length, 2);
          }
        }

        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        expect(find.byType(OnboardingSpeechScene), findsOneWidget);
        expect(find.text('1 of 4'), findsOneWidget);
        expect(find.text('Speak & Play English'), findsOneWidget);
        expect(find.text('Voice\nPractice'), findsOneWidget);
        expect(find.text('Word\nPuzzles'), findsOneWidget);
        expect(find.text('US & UK\nVoices'), findsOneWidget);
        expect(find.text('Continue'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_forward_rounded), findsNothing);
        expect(find.text('Log in'), findsOneWidget);

        // Reduced motion disables auto-advance cleanly.
        await tester.pump(const Duration(seconds: 6));
        expect(find.text('Speak & Play English'), findsOneWidget);

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(find.byType(OnboardingScanScene), findsOneWidget);
        expect(find.text('2 of 4'), findsOneWidget);
        expect(find.text('Translate & Learn'), findsOneWidget);

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(find.byType(OnboardingRewardsScene), findsOneWidget);
        expect(find.text('3 of 4'), findsOneWidget);
        expect(find.text('Build a Daily Habit'), findsOneWidget);

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(find.byType(OnboardingDuelScene), findsOneWidget);
        expect(find.text('4 of 4'), findsOneWidget);
        expect(find.text('Play 1v1 Duels'), findsOneWidget);
        expect(find.text('Get Started'), findsOneWidget);

        await tester.tap(find.text('Get Started'));
        await tester.pumpAndSettle();
        expect(find.text('WELCOME_SETUP_ROUTE'), findsOneWidget);
        expect(OnboardingService.isCompletedCached, isTrue);
      },
    );

    testWidgets(
      'smart story auto-advance pauses on hold and advances Slides 1 -> 2 when idle',
      (tester) async {
        VowlMotion.lowAnimationModeOverride.value = false;
        await tester.pumpWidget(buildApp());
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('Speak & Play English'), findsOneWidget);

        // Hold finger down past 5.5s: auto-advance must stay paused on Slide 1.
        final gesture = await tester.startGesture(const Offset(200, 300));
        for (int i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        expect(find.text('Speak & Play English'), findsOneWidget);

        await gesture.up();
        for (int i = 0; i < 14; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        expect(find.text('Translate & Learn'), findsOneWidget);
      },
    );

    testWidgets(
      'Skip routes unauthenticated users to /welcome-setup and Log in routes to /login',
      (tester) async {
        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Log in'));
        await tester.pumpAndSettle();
        expect(find.text('LOGIN_ROUTE'), findsOneWidget);

        OnboardingService.refreshCacheFromValue(false);
        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Skip'));
        await tester.pumpAndSettle();
        expect(find.text('WELCOME_SETUP_ROUTE'), findsOneWidget);
      },
    );

    testWidgets(
      'survives 320x568 at 2.0x text scale and RTL/Dark/Midnight without overflows',
      (tester) async {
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
      },
    );
  });
}
