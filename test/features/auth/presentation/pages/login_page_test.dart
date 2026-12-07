import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/theme_cubit.dart';
import 'package:vowl/core/utils/injection_container.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/login_cubit.dart';
import 'package:vowl/features/auth/presentation/pages/login_page.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_brand_header.dart';

class MockLoginCubit extends MockCubit<LoginState> implements LoginCubit {}

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockThemeCubit extends MockCubit<ThemeState> implements ThemeCubit {}

void main() {
  late MockLoginCubit mockLoginCubit;
  late MockAuthBloc mockAuthBloc;
  late MockThemeCubit mockThemeCubit;

  setUp(() {
    mockLoginCubit = MockLoginCubit();
    mockAuthBloc = MockAuthBloc();
    mockThemeCubit = MockThemeCubit();

    // Register in sl for LoginPage
    sl.allowReassignment = true;
    sl.registerFactory<LoginCubit>(() => mockLoginCubit);

    when(() => mockLoginCubit.state).thenReturn(const LoginState());
    when(() => mockLoginCubit.logInWithGoogle()).thenAnswer((_) async {});
    when(() => mockAuthBloc.state).thenReturn(const AuthState.unknown());
    when(
      () => mockThemeCubit.state,
    ).thenReturn(ThemeState(themeMode: ThemeMode.system, isMidnight: false));
  });

  Widget createWidgetUnderTest({
    ThemeMode themeMode = ThemeMode.light,
    ThemeData? darkTheme,
  }) {
    // Force designSize to match physical size to prevent scaling artifacts in tests
    return ScreenUtilInit(
      designSize: const Size(800, 600),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) => MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: mockAuthBloc),
          BlocProvider<ThemeCubit>.value(value: mockThemeCubit),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: darkTheme ?? AppTheme.darkTheme,
          themeMode: themeMode,
          home: const LoginPage(),
        ),
      ),
    );
  }

  testWidgets('should render login page components', (tester) async {
    // Standard test size
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Vowl'), findsOneWidget);
    expect(find.text('Sign in to continue learning'), findsOneWidget);
    expect(find.bySemanticsLabel('Vowl logo'), findsOneWidget);
    expect(find.text('Enter your email address'), findsOneWidget);
    expect(find.text('Enter your password'), findsWidgets);
    expect(find.text('Log In'), findsWidgets);
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets('should keep header static and dismiss keyboard on button tap', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pump();

    expect(find.text('Sign in to continue learning'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.tap(fields.at(1));
    await tester.pump();

    expect(find.text('Sign in to continue learning'), findsOneWidget);
    expect(FocusManager.instance.primaryFocus is FocusScopeNode, isFalse);

    await tester.tap(find.text('Log In').last);
    await tester.pump();

    expect(FocusManager.instance.primaryFocus is FocusScopeNode, isTrue);

    await tester.tap(fields.at(0));
    await tester.pump();
    expect(FocusManager.instance.primaryFocus is FocusScopeNode, isFalse);

    await tester.tap(find.text('Continue with Google'));
    await tester.pump();

    expect(FocusManager.instance.primaryFocus is FocusScopeNode, isTrue);
  });

  testWidgets('should show error message when LoginState has error', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    whenListen(
      mockLoginCubit,
      Stream.fromIterable([
        const LoginState(errorMessage: 'Invalid credentials'),
      ]),
      initialState: const LoginState(),
    );

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Invalid credentials'), findsOneWidget);
  });

  testWidgets(
    'renders Light, Dark, and Midnight themes cleanly with proper colors',
    (tester) async {
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Light Mode
      await tester.pumpWidget(
        createWidgetUnderTest(themeMode: ThemeMode.light),
      );
      await tester.pumpAndSettle();
      var brandText = tester.widget<Text>(find.text('Vowl'));
      var subtitleText = tester.widget<Text>(
        find.text('Sign in to continue learning'),
      );
      expect(subtitleText.style?.color, equals(AppColors.slate600));
      expect(brandText.style?.color, equals(AppColors.indigo500));

      // Dark Mode
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        createWidgetUnderTest(
          themeMode: ThemeMode.dark,
          darkTheme: AppTheme.darkTheme,
        ),
      );
      await tester.pumpAndSettle();
      brandText = tester.widget<Text>(find.text('Vowl'));
      subtitleText = tester.widget<Text>(
        find.text('Sign in to continue learning'),
      );
      expect(
        subtitleText.style?.color,
        equals(Colors.white.withValues(alpha: 0.72)),
      );
      expect(brandText.style?.color, equals(AppColors.indigo400));

      // Midnight Mode (#000000 canvas)
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        createWidgetUnderTest(
          themeMode: ThemeMode.dark,
          darkTheme: AppTheme.midnightTheme,
        ),
      );
      await tester.pumpAndSettle();
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, equals(Colors.black));
      brandText = tester.widget<Text>(find.text('Vowl'));
      subtitleText = tester.widget<Text>(
        find.text('Sign in to continue learning'),
      );
      expect(
        subtitleText.style?.color,
        equals(Colors.white.withValues(alpha: 0.72)),
      );
      expect(brandText.style?.color, equals(AppColors.indigo400));
    },
  );

  testWidgets(
    'AuthBrandHeader Hero transition between Login and SignUp never overflows on compact screens',
    (tester) async {
      tester.view.physicalSize = const Size(320 * 2, 568 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          minTextAdapt: true,
          splitScreenMode: true,
          builder: (_, _) => MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const AuthBrandHeader(
                        title: 'Sign in to continue learning',
                      ),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const Scaffold(
                                body: Center(
                                  child: AuthBrandHeader(
                                    title: 'Create your free Vowl account',
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                        child: const Text('Go SignUp'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Go SignUp'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();

      expect(find.text('Create your free Vowl account'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
