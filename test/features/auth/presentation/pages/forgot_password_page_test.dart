import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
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
import 'package:vowl/features/auth/presentation/bloc/forgot_password_cubit.dart';
import 'package:vowl/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:vowl/features/auth/presentation/widgets/forgot_password_widgets.dart';

class _MockForgotPasswordCubit extends MockCubit<ForgotPasswordState> implements ForgotPasswordCubit {}

class _MockHapticService extends Mock implements HapticService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockForgotPasswordCubit mockCubit;
  late _MockHapticService mockHaptic;

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    mockCubit = _MockForgotPasswordCubit();
    mockHaptic = _MockHapticService();

    when(() => mockCubit.state).thenReturn(const ForgotPasswordState());
    when(() => mockCubit.sendPasswordResetEmail()).thenAnswer((_) async {});
    when(() => mockHaptic.error()).thenAnswer((_) async {});

    await sl.reset();
    sl.registerFactory<ForgotPasswordCubit>(() => mockCubit);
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
      initialLocation: AppRouter.forgotPasswordRoute,
      routes: [
        GoRoute(path: AppRouter.forgotPasswordRoute, builder: (_, _) => const ForgotPasswordPage()),
        GoRoute(path: AppRouter.loginRoute, builder: (_, _) => const Scaffold(body: Text('LOGIN_PAGE'))),
      ],
    );

    return Directionality(
      textDirection: direction,
      child: MediaQuery(
        data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
        child: MaterialApp.router(theme: theme ?? AppTheme.lightTheme, routerConfig: router),
      ),
    );
  }

  group('ForgotPasswordPage', () {
    testWidgets('validates input with HapticService and calls sendPasswordResetEmail on valid submit', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.byType(AppBar), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
      expect(find.text('Reset password'), findsOneWidget);
      expect(find.byType(ForgotPasswordHeaderBadge), findsOneWidget);
      await tester.tap(find.byType(SendResetLinkButton));
      await tester.pumpAndSettle();
      verify(() => mockHaptic.error()).called(1);
      verifyNever(() => mockCubit.sendPasswordResetEmail());

      await tester.enterText(find.byType(TextFormField), 'reset@vowl.app');
      verify(() => mockCubit.emailChanged('reset@vowl.app')).called(1);

      await tester.tap(find.byType(SendResetLinkButton));
      await tester.pump();
      verify(() => mockCubit.sendPasswordResetEmail()).called(1);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.text('LOGIN_PAGE'), findsOneWidget);
    });

    testWidgets('transitions to ForgotPasswordSuccessCard displaying exact email, Open Email App, and Back to Log In', (tester) async {
      when(() => mockCubit.state).thenReturn(
        const ForgotPasswordState(email: 'maya@vowl.app', isSuccess: true),
      );

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.byType(ForgotPasswordSuccessCard), findsOneWidget);
      expect(find.text('Check your email'), findsOneWidget);
      expect(find.text('maya@vowl.app'), findsOneWidget);
      expect(find.text('Open Email App'), findsOneWidget);

      await tester.tap(find.text('Back to Log In'));
      await tester.pumpAndSettle();
      expect(find.text('LOGIN_PAGE'), findsOneWidget);
    });

    testWidgets('renders cleanly across 320x568@2.0x RTL Midnight and 800x1280 Dark tablet', (tester) async {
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
  });
}
