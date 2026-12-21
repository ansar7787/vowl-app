import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/pages/verify_email_page.dart';
import 'package:vowl/features/auth/presentation/widgets/verify_email_widgets.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _MockNetworkInfo extends Mock implements NetworkInfo {}

class _MockHapticService extends Mock implements HapticService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockAuthBloc mockAuthBloc;
  late _MockNetworkInfo mockNetworkInfo;
  late _MockHapticService mockHaptic;

  const testUser = UserEntity(
    id: 'user123',
    email: 'verify@vowl.app',
    displayName: 'Verification Tester',
    isEmailVerified: false,
  );

  setUpAll(() {
    registerFallbackValue(const AuthReloadUser());
    registerFallbackValue(const AuthSendEmailVerificationRequested());
    registerFallbackValue(const AuthLogoutRequested());
    registerFallbackValue(const AuthClearMessage());
  });

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    mockAuthBloc = _MockAuthBloc();
    mockNetworkInfo = _MockNetworkInfo();
    mockHaptic = _MockHapticService();

    when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(testUser));
    when(() => mockNetworkInfo.hasRealConnection).thenAnswer((_) async => true);
    when(() => mockHaptic.error()).thenAnswer((_) async {});

    await di.sl.reset();
    di.sl.registerSingleton<NetworkInfo>(mockNetworkInfo);
    di.sl.registerSingleton<HapticService>(mockHaptic);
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
    return BlocProvider<AuthBloc>.value(
      value: mockAuthBloc,
      child: Directionality(
        textDirection: direction,
        child: MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
          child: MaterialApp(theme: theme ?? AppTheme.lightTheme, home: const VerifyEmailPage()),
        ),
      ),
    );
  }

  group('VerifyEmailPage', () {
    testWidgets('auto-dispatches verification on mount and renders Clean-White hierarchy cleanly', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      verify(() => mockAuthBloc.add(const AuthSendEmailVerificationRequested())).called(1);
      expect(find.byType(VerifyEmailIconHeader), findsOneWidget);
      expect(find.text('Verify your email'), findsOneWidget);
      expect(find.text('verify@vowl.app'), findsOneWidget);
      expect(find.byType(OpenEmailAppButton), findsOneWidget);
      expect(find.byType(VerifyConfirmationButton), findsOneWidget);
      expect(find.byType(VerifyEmailUtilityRow), findsOneWidget);
      expect(find.text('Sign Out'), findsOneWidget);
    });

    testWidgets('counts down cooldown, enables Resend Email, and triggers AuthReloadUser on verify check', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pump();

      await tester.ensureVisible(find.byType(VerifyConfirmationButton));
      await tester.tap(find.byType(VerifyConfirmationButton));
      await tester.pump();
      verify(() => mockAuthBloc.add(const AuthReloadUser())).called(greaterThanOrEqualTo(1));

      expect(find.text('Resend (15s)'), findsOneWidget);
      await tester.pump(const Duration(seconds: 16));
      expect(find.text('Resend Email'), findsOneWidget);

      await tester.ensureVisible(find.text('Resend Email'));
      await tester.tap(find.text('Resend Email'));
      await tester.pump();
      verify(() => mockAuthBloc.add(const AuthSendEmailVerificationRequested())).called(2);
    });

    testWidgets('Sign Out checks offline connection before dispatching AuthLogoutRequested', (tester) async {
      when(() => mockNetworkInfo.hasRealConnection).thenAnswer((_) async => false);
      await tester.pumpWidget(buildApp());
      await tester.pump();

      await tester.ensureVisible(find.text('Sign Out'));
      await tester.tap(find.text('Sign Out'));
      await tester.pump();
      verify(() => mockHaptic.error()).called(1);
      verifyNever(() => mockAuthBloc.add(const AuthLogoutRequested()));

      when(() => mockNetworkInfo.hasRealConnection).thenAnswer((_) async => true);
      await tester.tap(find.text('Sign Out'));
      await tester.pump();
      verify(() => mockAuthBloc.add(const AuthLogoutRequested())).called(1);
    });

    testWidgets('does not dispatch verification when already verified and wraps long email cleanly on 320x568 RTL Midnight', (tester) async {
      const verifiedUser = UserEntity(
        id: 'user123',
        email: 'supercalifragilisticexpialidocious.email@extraordinarylongdomainname.com',
        displayName: 'Aria',
        isEmailVerified: true,
      );
      when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(verifiedUser));

      tester.view.physicalSize = const Size(320 * 2, 568 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp(
        size: const Size(320, 568),
        theme: AppTheme.midnightTheme,
        direction: TextDirection.rtl,
        textScale: 2.0,
      ));
      await tester.pump(const Duration(milliseconds: 500));

      verifyNever(() => mockAuthBloc.add(const AuthSendEmailVerificationRequested()));
      expect(tester.takeException(), isNull);
    });
  });
}
