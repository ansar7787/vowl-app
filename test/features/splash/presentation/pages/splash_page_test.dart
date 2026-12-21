import 'package:bloc_test/bloc_test.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/splash/presentation/pages/splash_page.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _MockFirebaseAuth extends Mock implements firebase_auth.FirebaseAuth {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockAuthBloc mockAuthBloc;
  late _MockFirebaseAuth mockFirebaseAuth;

  setUpAll(() {
    registerFallbackValue(const AuthUserChanged(null));
    registerFallbackValue(const AuthRefreshUser());
  });

  setUp(() async {
    mockAuthBloc = _MockAuthBloc();
    mockFirebaseAuth = _MockFirebaseAuth();
    when(() => mockFirebaseAuth.currentUser).thenReturn(null);

    await di.sl.reset();
    di.sl.registerSingleton<firebase_auth.FirebaseAuth>(mockFirebaseAuth);
  });

  tearDown(() async {
    await di.sl.reset();
  });

  Widget buildApp({ThemeData? theme}) {
    final router = GoRouter(
      initialLocation: AppRouter.splashRoute,
      routes: [
        GoRoute(
          path: AppRouter.splashRoute,
          builder: (_, _) => const SplashPage(),
        ),
        GoRoute(
          path: AppRouter.homeRoute,
          builder: (_, _) => const Scaffold(body: Text('HOME_ROUTE')),
        ),
      ],
    );

    return BlocProvider<AuthBloc>.value(
      value: mockAuthBloc,
      child: MaterialApp.router(
        theme: theme ?? AppTheme.lightTheme,
        routerConfig: router,
      ),
    );
  }

  group('SplashPage', () {
    testWidgets('renders Clean-White canvas cleanly while auth state is unknown in Light/Dark/Midnight', (tester) async {
      when(() => mockAuthBloc.state).thenReturn(const AuthState.unknown());

      for (final pair in [
        (AppTheme.lightTheme, AppColors.canvasLight),
        (AppTheme.darkTheme, AppColors.canvasDark),
        (AppTheme.midnightTheme, Colors.black),
      ]) {
        await tester.pumpWidget(buildApp(theme: pair.$1));
        await tester.pump(const Duration(milliseconds: 260));

        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(scaffold.backgroundColor, equals(pair.$2));
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Drain 2500ms failsafe cleanly between pumps.
        await tester.pump(const Duration(milliseconds: 2300));
      }
    });

    testWidgets('routes immediately to /home when AuthBloc is authenticated', (tester) async {
      when(() => mockAuthBloc.state).thenReturn(const AuthState.unauthenticated());

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('HOME_ROUTE'), findsOneWidget);
    });

    testWidgets('failsafe timer falls back after 2.5s when FirebaseAuth has no user', (tester) async {
      when(() => mockAuthBloc.state).thenReturn(const AuthState.unknown());

      await tester.pumpWidget(buildApp());
      await tester.pump(const Duration(milliseconds: 2600));
      await tester.pumpAndSettle();

      verify(() => mockAuthBloc.add(const AuthUserChanged(null))).called(1);
      expect(find.text('HOME_ROUTE'), findsOneWidget);
    });
  });
}
