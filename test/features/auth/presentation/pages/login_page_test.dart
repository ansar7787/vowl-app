import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/theme/theme_cubit.dart';
import 'package:vowl/core/utils/injection_container.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/login_cubit.dart';
import 'package:vowl/features/auth/presentation/pages/login_page.dart';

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

  Widget createWidgetUnderTest() {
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
        child: const MaterialApp(home: LoginPage()),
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
    expect(find.text('Welcome back'), findsOneWidget);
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

    expect(find.text('Sign in to continue your progress'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.tap(fields.at(1));
    await tester.pump();

    expect(find.text('Sign in to continue your progress'), findsOneWidget);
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
}
