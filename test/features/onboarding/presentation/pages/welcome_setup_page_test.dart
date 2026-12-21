import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/core/utils/welcome_setup_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/onboarding/presentation/pages/welcome_setup_page.dart';
import 'package:vowl/features/onboarding/presentation/widgets/pre_home_step_header.dart';
import 'package:vowl/features/onboarding/presentation/widgets/welcome_setup_widgets.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockAuthBloc mockAuthBloc;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await WelcomeSetupService.resetSetup();
    await PreAuthOnboardingCache.clear();
    mockAuthBloc = _MockAuthBloc();
    when(() => mockAuthBloc.state).thenReturn(const AuthState.unauthenticated());

    await di.sl.reset();
    di.sl.registerSingleton<LocaleService>(LocaleService());
  });

  tearDown(() async {
    await PreAuthOnboardingCache.clear();
    await di.sl.reset();
  });

  Widget buildApp({
    bool isReturningUser = false,
    String userName = 'Traveler',
    Size size = const Size(390, 844),
    ThemeData? theme,
    TextDirection direction = TextDirection.ltr,
    double textScale = 1.0,
  }) {
    final router = GoRouter(
      initialLocation: AppRouter.welcomeSetupRoute,
      routes: [
        GoRoute(
          path: AppRouter.welcomeSetupRoute,
          builder: (_, _) => WelcomeSetupPage(
            userName: userName,
            isReturningUser: isReturningUser,
          ),
        ),
        GoRoute(
          path: AppRouter.eggChallengeRoute,
          builder: (_, state) => Scaffold(
            body: Text('EGG_${state.uri.queryParameters['name']}'),
          ),
        ),
        GoRoute(
          path: AppRouter.homeRoute,
          builder: (_, _) => const Scaffold(body: Text('HOME_ROUTE')),
        ),
        GoRoute(
          path: AppRouter.loginRoute,
          builder: (_, _) => const Scaffold(body: Text('LOGIN_ROUTE')),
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

  group('WelcomeSetupPage', () {
    testWidgets('renders 2+1 Swiss Bento preferences grid with symmetric language cells, step header, nickname, and focused Continue CTA without redundant login link', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.byType(PreHomeStepHeader), findsOneWidget);
      expect(find.byType(WelcomeGroupedPreferencesCard), findsOneWidget);
      expect(find.text('Personalize Vowl'), findsOneWidget);
      expect(find.text('App Language'), findsOneWidget);
      expect(find.text('Translation'), findsOneWidget);
      expect(find.text('Pronunciation Voice'), findsOneWidget);
      expect(find.text('Test'), findsOneWidget);
      expect(find.text('Log in'), findsNothing);
      expect(find.text('Already have an account?'), findsNothing);

      // Verify symmetric single-line labels & equal height top pair cells.
      final appLangRect = tester.getRect(find.text('App Language'));
      final transRect = tester.getRect(find.text('Translation'));
      expect((appLangRect.height - transRect.height).abs(), lessThan(0.5));
      expect((appLangRect.top - transRect.top).abs(), lessThan(0.5));

      expect(find.text('0/20'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Maya');
      await tester.pump();
      expect(find.text('4/20'), findsOneWidget);

      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('EGG_Maya'), findsOneWidget);
      expect(PreAuthOnboardingCache.userNicknameCached, equals('Maya'));
      expect(WelcomeSetupService.isCompletedCached, isTrue);
    });

    testWidgets('returning user hides nickname/step bar and routes straight to /home', (tester) async {
      await tester.pumpWidget(buildApp(isReturningUser: true));
      await tester.pumpAndSettle();

      expect(find.byType(PreHomeStepHeader), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Start Learning!'), findsOneWidget);

      await tester.ensureVisible(find.text('Start Learning!'));
      await tester.tap(find.text('Start Learning!'));
      await tester.pumpAndSettle();
      expect(find.text('HOME_ROUTE'), findsOneWidget);
    });

    testWidgets('survives 320x568 at 2.0x text scale, RTL, Dark and Midnight themes without overflow', (tester) async {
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

    testWidgets('opening keyboard for nickname causes zero layout jump', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      final headerBefore = tester.getTopLeft(find.text('Personalize Vowl')).dy;
      final fieldBefore = tester.getTopLeft(find.byType(TextField)).dy;
      final ctaBefore = tester.getTopLeft(find.text('Continue')).dy;

      await tester.tap(find.byType(TextField));
      tester.view.viewInsets = FakeViewPadding(
        bottom: 300 * tester.view.devicePixelRatio,
      );
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(tester.getTopLeft(find.text('Personalize Vowl')).dy, headerBefore);
      expect(tester.getTopLeft(find.byType(TextField)).dy, fieldBefore);
      expect(tester.getTopLeft(find.text('Continue')).dy, ctaBefore);
    });
  });
}
