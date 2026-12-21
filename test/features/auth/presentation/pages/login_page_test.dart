import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/login_cubit.dart';
import 'package:vowl/features/auth/presentation/pages/login_page.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_bento_primitives.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_brand_header.dart';

class _MockLoginCubit extends MockCubit<LoginState> implements LoginCubit {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _MockHapticService extends Mock implements HapticService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockLoginCubit mockLoginCubit;
  late _MockAuthBloc mockAuthBloc;
  late _MockHapticService mockHaptic;

  setUpAll(() {
    registerFallbackValue(const AuthClearMessage());
    registerFallbackValue(const AuthReloadUser());
  });

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    mockLoginCubit = _MockLoginCubit();
    mockAuthBloc = _MockAuthBloc();
    mockHaptic = _MockHapticService();

    when(() => mockLoginCubit.state).thenReturn(const LoginState());
    when(() => mockLoginCubit.logInWithGoogle()).thenAnswer((_) async {});
    when(() => mockLoginCubit.logInWithCredentials()).thenAnswer((_) async {});
    when(() => mockAuthBloc.state).thenReturn(const AuthState.unknown());
    when(() => mockHaptic.error()).thenAnswer((_) async {});

    await sl.reset();
    sl.registerFactory<LoginCubit>(() => mockLoginCubit);
    sl.registerSingleton<HapticService>(mockHaptic);
    sl.registerSingleton<LocaleService>(LocaleService());
  });

  tearDown(() async {
    VowlMotion.lowAnimationModeOverride.value = false;
    await sl.reset();
  });

  Widget buildApp({
    Size size = const Size(390, 844),
    ThemeData? theme,
    TextDirection direction = TextDirection.ltr,
    double textScale = 1.0,
  }) {
    final router = GoRouter(
      initialLocation: AppRouter.loginRoute,
      routes: [
        GoRoute(path: AppRouter.loginRoute, builder: (_, _) => const LoginPage()),
        GoRoute(path: AppRouter.signupRoute, builder: (_, _) => const Scaffold(body: Text('SIGNUP_PAGE'))),
        GoRoute(path: AppRouter.forgotPasswordRoute, builder: (_, _) => const Scaffold(body: Text('FORGOT_PAGE'))),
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

  group('LoginPage', () {
    testWidgets('renders Clean-White Swiss Bento hierarchy, Google-first button, and zero ellipsis', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.byType(AuthBrandCardHeader), findsOneWidget);
      expect(find.byType(AuthModeSegmentSwitcher), findsOneWidget);
      expect(find.text('Vowl'), findsOneWidget);
      expect(find.text('Sync streaks and lessons'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('OR'), findsOneWidget);
      expect(find.text('Forgot password?'), findsOneWidget);
      expect(find.bySemanticsLabel('Vowl logo'), findsOneWidget);

      final googleTop = tester.getTopLeft(find.text('Continue with Google')).dy;
      final emailFieldTop = tester.getTopLeft(find.byType(TextFormField).first).dy;
      expect(googleTop, lessThan(emailFieldTop));

      for (final el in find.byType(Text).evaluate()) {
        final hasInputDecorator = find
            .ancestor(of: find.byWidget(el.widget), matching: find.byType(InputDecorator))
            .evaluate()
            .isNotEmpty;
        if (hasInputDecorator) continue;
        expect((el.widget as Text).overflow, isNot(TextOverflow.ellipsis));
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('invalid submit uses HapticService, valid submit invokes logInWithCredentials', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Log In').last);
      await tester.tap(find.text('Log In').last);
      await tester.pumpAndSettle();

      verify(() => mockHaptic.error()).called(1);
      verifyNever(() => mockLoginCubit.logInWithCredentials());
      expect(find.text('Email is required'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).at(0), 'maya@vowl.app');
      await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
      await tester.tap(find.text('Log In').last);
      await tester.pump();
      verify(() => mockLoginCubit.logInWithCredentials()).called(1);
    });

    testWidgets('mode switcher pushes /signup, Forgot? pushes /forgot-password, and Google dismisses focus', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byType(TextFormField).first);
      await tester.pump();
      expect(FocusManager.instance.primaryFocus is FocusScopeNode, isFalse);

      await tester.tap(find.text('Continue with Google'));
      await tester.pump();
      expect(FocusManager.instance.primaryFocus is FocusScopeNode, isTrue);
      verify(() => mockLoginCubit.logInWithGoogle()).called(1);

      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      expect(find.text('FORGOT_PAGE'), findsOneWidget);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign Up'));
      await tester.pumpAndSettle();
      expect(find.text('SIGNUP_PAGE'), findsOneWidget);
    });

    testWidgets('surfaces LoginCubit errors while muting cancel flows', (tester) async {
      whenListen(
        mockLoginCubit,
        Stream.fromIterable([
          const LoginState(errorMessage: 'google_sign_in_cancelled'),
          const LoginState(errorMessage: 'Invalid credentials'),
        ]),
        initialState: const LoginState(),
      );

      await tester.pumpWidget(buildApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Invalid credentials'), findsOneWidget);
      expect(find.text('google_sign_in_cancelled'), findsNothing);
    });

    testWidgets('Hero transition, 320x568@2.0x RTL Midnight OLED, and 800x1280 tablet constraint hold', (tester) async {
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
        expect(find.byType(AuthBrandCardHeader), findsOneWidget);
        expect(tester.getSize(find.byType(VowlBentoCard).first).width, lessThanOrEqualTo(460.5));
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('AuthBrandCardHeader Hero transition with switcher never overflows mid-flight', (tester) async {
      tester.view.physicalSize = const Size(320 * 2, 568 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: Column(
                children: [
                  AuthBrandCardHeader(
                    title: 'Vowl',
                    subtitle: 'Sync streaks and lessons',
                    trailing: AuthModeSegmentSwitcher(
                      isLoginActive: true,
                      onSelectLogin: () {},
                      onSelectSignUp: () {},
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => Scaffold(
                          body: AuthBrandCardHeader(
                            title: 'Vowl',
                            subtitle: 'Save streaks and progress',
                            trailing: AuthModeSegmentSwitcher(
                              isLoginActive: false,
                              onSelectLogin: () {},
                              onSelectSignUp: () {},
                            ),
                          ),
                        ),
                      ),
                    ),
                    child: const Text('Next'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Next'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();

      expect(find.text('Save streaks and progress'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('scrolling keeps text field focus active for keyboard stability', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      final scrollView = tester.widget<SingleChildScrollView>(find.byType(SingleChildScrollView));
      expect(scrollView.keyboardDismissBehavior, ScrollViewKeyboardDismissBehavior.manual);

      await tester.tap(find.byType(TextFormField).first);
      await tester.pump();
      expect(FocusManager.instance.primaryFocus?.hasPrimaryFocus, isTrue);

      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -140));
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus?.hasPrimaryFocus, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('isSubmitting & isSuccess show full Swiss AuthLoadingCoverCard; buttons support inline round spinner', (tester) async {
      when(() => mockLoginCubit.state).thenReturn(const LoginState(isSubmitting: true));

      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp());
      await tester.pump();

      expect(find.byType(AuthLoadingCoverCard), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text('Signing you in...'), findsOneWidget);
      expect(find.text('Connecting your account'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);

      // Verify AuthLoadingCoverCard dynamically cycles status steps over time when motion is enabled.
      VowlMotion.lowAnimationModeOverride.value = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: AuthLoadingCoverCard(
              title: 'Signing you in...',
              statusSteps: ['Connecting your account', 'Syncing your Vowl progress'],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Connecting your account'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1400));
      expect(find.text('Syncing your Vowl progress'), findsOneWidget);
      VowlMotion.lowAnimationModeOverride.value = true;

      // Verify reusable AuthPrimaryButton & AuthHairlineActionButton inline spinner layout cleanly.
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Column(
              children: const [
                AuthPrimaryButton(label: 'Log In', isLoading: true, onPressed: null),
                AuthHairlineActionButton(label: 'Continue with Google', isLoading: true, isGoogle: true, onPressed: null),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNWidgets(2));
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Log In'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
