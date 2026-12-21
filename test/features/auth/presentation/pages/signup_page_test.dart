import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/login_cubit.dart';
import 'package:vowl/features/auth/presentation/bloc/signup_cubit.dart';
import 'package:vowl/features/auth/presentation/pages/signup_page.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_brand_header.dart';
import 'package:vowl/features/onboarding/domain/placement_engine.dart';

class _MockSignUpCubit extends MockCubit<SignUpState> implements SignUpCubit {}

class _MockLoginCubit extends MockCubit<LoginState> implements LoginCubit {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _MockHapticService extends Mock implements HapticService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockSignUpCubit mockSignUpCubit;
  late _MockLoginCubit mockLoginCubit;
  late _MockAuthBloc mockAuthBloc;
  late _MockHapticService mockHaptic;

  setUpAll(() {
    registerFallbackValue(const AuthClearMessage());
    registerFallbackValue(const AuthReloadUser());
  });

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({});
    await PreAuthOnboardingCache.clear();

    mockSignUpCubit = _MockSignUpCubit();
    mockLoginCubit = _MockLoginCubit();
    mockAuthBloc = _MockAuthBloc();
    mockHaptic = _MockHapticService();

    when(() => mockSignUpCubit.state).thenReturn(const SignUpState());
    when(() => mockSignUpCubit.signUp()).thenAnswer((_) async {});
    when(() => mockLoginCubit.state).thenReturn(const LoginState());
    when(() => mockLoginCubit.logInWithGoogle()).thenAnswer((_) async {});
    when(() => mockAuthBloc.state).thenReturn(const AuthState.unknown());
    when(() => mockHaptic.error()).thenAnswer((_) async {});

    await sl.reset();
    sl.registerFactory<SignUpCubit>(() => mockSignUpCubit);
    sl.registerFactory<LoginCubit>(() => mockLoginCubit);
    sl.registerSingleton<HapticService>(mockHaptic);
    sl.registerSingleton<LocaleService>(LocaleService());
  });

  tearDown(() async {
    VowlMotion.lowAnimationModeOverride.value = false;
    await PreAuthOnboardingCache.clear();
    await sl.reset();
  });

  Widget buildApp({
    Size size = const Size(390, 844),
    ThemeData? theme,
    TextDirection direction = TextDirection.ltr,
    double textScale = 1.0,
  }) {
    final router = GoRouter(
      initialLocation: AppRouter.signupRoute,
      routes: [
        GoRoute(path: AppRouter.signupRoute, builder: (_, _) => const SignUpPage()),
        GoRoute(path: AppRouter.loginRoute, builder: (_, _) => const Scaffold(body: Text('LOGIN_PAGE'))),
        GoRoute(path: AppRouter.saveProgressRoute, builder: (_, _) => const Scaffold(body: Text('SAVE_PROGRESS_PAGE'))),
      ],
    );

    return BlocProvider<AuthBloc>.value(
      value: mockAuthBloc,
      child: Directionality(
        textDirection: direction,
        child: MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
          child: MaterialApp.router(theme: theme ?? AppTheme.lightTheme, routerConfig: router),
        ),
      ),
    );
  }

  group('SignUpPage', () {
    testWidgets('prefills nickname cleanly without cluttered buddy banner and validates legal consent', (tester) async {
      await PreAuthOnboardingCache.saveUserNickname('Alex');
      await PreAuthOnboardingCache.savePlacementResult(
        const PlacementResult(
          tier: SkillTier.advanced,
          score: 95,
          matchedMascotId: 'silver_wing',
          starterCoins: 100,
          wasSkipped: false,
        ),
      );
      await PreAuthOnboardingCache.saveBuddyNickname('Pip');
      await PreAuthOnboardingCache.markHatchingCompleted();

      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      verify(() => mockSignUpCubit.nameChanged('Alex')).called(1);
      expect(find.text('Vowl'), findsOneWidget);
      expect(find.text('Save streaks and progress'), findsOneWidget);
      expect(find.text('OR'), findsOneWidget);
      expect(find.text('Save Pip & your progress!'), findsNothing);
      expect(find.text('Starter 100'), findsNothing);
      expect(find.text('Back'), findsNothing);
      expect(find.text('0/20'), findsOneWidget);

      final fields = tester.widgetList<TextFormField>(find.byType(TextFormField)).toList();
      expect(fields[0].initialValue, 'Alex');
      expect(fields[1].initialValue, isEmpty);

      await tester.enterText(find.byType(TextFormField).at(1), 'alex@vowl.app');
      await tester.enterText(find.byType(TextFormField).at(2), 'StrongPass9');
      await tester.ensureVisible(find.text('Create Account'));
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();

      verify(() => mockHaptic.error()).called(1);
      expect(find.text('You must agree to the Terms & Privacy Policy'), findsOneWidget);
      verifyNever(() => mockSignUpCubit.signUp());

      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Create Account'));
      await tester.tap(find.text('Create Account'));
      await tester.pump();
      verify(() => mockSignUpCubit.signUp()).called(1);
    });

    testWidgets('renders 3-segment Swiss password strength indicator Weak -> Fair -> Strong', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      whenListen(
        mockSignUpCubit,
        Stream.fromIterable([
          const SignUpState(password: 'abc'),
          const SignUpState(password: 'abcdefgh'),
          const SignUpState(password: 'abcdefgh99'),
        ]),
        initialState: const SignUpState(),
      );

      await tester.pumpWidget(buildApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Strong'), findsOneWidget);
    });

    testWidgets('surfaces AuthBloc stream_error and clears message cleanly', (tester) async {
      whenListen(
        mockAuthBloc,
        Stream.fromIterable([const AuthState.unknown().copyWith(message: () => 'auth.stream_error')]),
        initialState: const AuthState.unknown(),
      );

      await tester.pumpWidget(buildApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      verify(() => mockAuthBloc.add(const AuthClearMessage())).called(1);
    });

    testWidgets('renders cleanly across 320x568@2.0x RTL Midnight OLED and 800x1280 Dark tablet', (tester) async {
      for (final spec in [
        (size: const Size(320, 568), theme: AppTheme.midnightTheme, dir: TextDirection.rtl, scale: 2.0),
        (size: const Size(800, 1280), theme: AppTheme.darkTheme, dir: TextDirection.ltr, scale: 1.0),
      ]) {
        tester.view.physicalSize = Size(spec.size.width * 2, spec.size.height * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(buildApp(size: spec.size, theme: spec.theme, direction: spec.dir, textScale: spec.scale));
        await tester.pumpAndSettle();
        expect(tester.getSize(find.byType(VowlBentoCard).first).width, lessThanOrEqualTo(460.5));
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('system back returns to /save-progress when pending onboarding cache exists', (tester) async {
      await PreAuthOnboardingCache.saveBuddyNickname('Pip');
      await PreAuthOnboardingCache.markHatchingCompleted();

      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('SAVE_PROGRESS_PAGE'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows AuthLoadingCoverCard during email signup and Google OAuth sync', (tester) async {
      when(() => mockSignUpCubit.state).thenReturn(const SignUpState(isSubmitting: true));
      await tester.pumpWidget(buildApp());
      await tester.pump();

      expect(find.byType(AuthLoadingCoverCard), findsOneWidget);
      expect(find.text('Creating your account...'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);

      when(() => mockSignUpCubit.state).thenReturn(const SignUpState());
      when(() => mockLoginCubit.state).thenReturn(const LoginState(isSuccess: true, isNewUser: false));
      await tester.pumpWidget(buildApp());
      await tester.pump();

      expect(find.byType(AuthLoadingCoverCard), findsOneWidget);
      expect(find.text('Signing you in...'), findsOneWidget);
    });
  });
}
