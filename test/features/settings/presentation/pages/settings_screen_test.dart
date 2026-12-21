import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/theme_cubit.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/feature_badge_service.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/notification_permission_helper.dart';
import 'package:vowl/core/utils/notification_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/profile_bloc.dart';
import 'package:vowl/features/settings/presentation/pages/settings_screen.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_dialogs.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _MockProfileBloc extends MockBloc<ProfileEvent, ProfileState> implements ProfileBloc {}

class _MockThemeCubit extends MockCubit<ThemeState> implements ThemeCubit {}

class _MockHapticService extends Mock implements HapticService {}

class _MockSoundService extends Mock implements SoundService {}

class _MockTtsService extends Mock implements TtsService {}

class _MockNotificationService extends Mock implements NotificationService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockAuthBloc authBloc;
  late _MockProfileBloc profileBloc;
  late _MockThemeCubit themeCubit;
  late _MockHapticService hapticService;
  late _MockSoundService soundService;
  late _MockTtsService ttsService;
  late _MockNotificationService notificationService;

  const sampleUser = UserEntity(
    id: 'u1',
    email: 'learner@vowl.app',
    displayName: 'Maya',
    isPremium: true,
  );

  setUpAll(() {
    registerFallbackValue(TtsVoicePreset.clearGuide);
    registerFallbackValue(const AuthLogoutRequested());
    registerFallbackValue(const AuthClearMessage());
    registerFallbackValue(const AuthPasswordResetRequested(''));
    registerFallbackValue(const AuthDeleteAccountRequested());
    registerFallbackValue(const ProfileUpdateDisplayNameRequested(''));
  });

  setUp(() async {
    NotificationPermissionHelper.testStatusOverride = null;
    NotificationPermissionHelper.testRequestOverride = null;
    NotificationPermissionHelper.testOpenSettingsOverride = null;
    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({});
    TtsVoiceHelper.invalidatePresetCache();
    TtsVoiceHelper.invalidateVoiceStudioCache();
    await FeatureBadgeService.resetAll();

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('dev.fluttercommunity.plus/package_info'), (call) async {
      return {'appName': 'Vowl', 'packageName': 'com.vowl.app', 'version': '2.4.0', 'buildNumber': '24'};
    });

    authBloc = _MockAuthBloc();
    profileBloc = _MockProfileBloc();
    themeCubit = _MockThemeCubit();
    hapticService = _MockHapticService();
    soundService = _MockSoundService();
    ttsService = _MockTtsService();
    notificationService = _MockNotificationService();

    when(() => authBloc.state).thenReturn(AuthState.authenticated(sampleUser));
    when(() => profileBloc.state).thenReturn(const ProfileState());
    when(() => themeCubit.state).thenReturn(const ThemeState(themeMode: ThemeMode.light, isMidnight: false));
    when(() => themeCubit.toggleTheme(any())).thenAnswer((_) async {});
    when(() => themeCubit.toggleMidnight(any())).thenAnswer((_) async {});
    when(() => themeCubit.toggleSystemTheme(any())).thenAnswer((_) async {});

    when(() => hapticService.light()).thenAnswer((_) async {});
    when(() => hapticService.selection()).thenAnswer((_) async {});
    when(() => hapticService.isHapticsEnabled = any()).thenReturn(true);

    when(() => soundService.setMuted(any())).thenReturn(null);
    when(() => soundService.setGameSoundsEnabled(any())).thenReturn(null);

    when(() => ttsService.engineStatus).thenReturn(TtsEngineStatus.ready);
    when(() => ttsService.stop()).thenAnswer((_) async {});
    when(
      () => ttsService.previewPreset(
        any(),
        onStart: any(named: 'onStart'),
        onDone: any(named: 'onDone'),
        onError: any(named: 'onError'),
      ),
    ).thenAnswer((_) async {});

    when(() => notificationService.requestPermissions()).thenAnswer((_) async => true);
    when(() => notificationService.onNotificationPreferenceChanged(any())).thenAnswer((_) async {});

    await di.sl.reset();
    di.sl.registerLazySingleton<AppLogger>(() => const DebugAppLogger());
    di.sl.registerSingleton<AuthBloc>(authBloc);
    di.sl.registerSingleton<HapticService>(hapticService);
    di.sl.registerSingleton<SoundService>(soundService);
    di.sl.registerSingleton<TtsService>(ttsService);
    di.sl.registerSingleton<NotificationService>(notificationService);
    di.sl.registerSingleton<LocaleService>(LocaleService());
  });

  tearDown(() async {
    NotificationPermissionHelper.testStatusOverride = null;
    NotificationPermissionHelper.testRequestOverride = null;
    NotificationPermissionHelper.testOpenSettingsOverride = null;
    VowlMotion.lowAnimationModeOverride.value = false;
    await di.sl.reset();
  });

  Widget buildApp({Size size = const Size(390, 844), ThemeData? theme, double textScale = 1.0}) {
    final router = GoRouter(
      initialLocation: AppRouter.settingsRoute,
      routes: [
        GoRoute(path: AppRouter.settingsRoute, builder: (_, _) => const SettingsScreen()),
        GoRoute(path: '/about', builder: (_, _) => const Scaffold(body: Text('ABOUT_PAGE'))),
        GoRoute(path: AppRouter.profileRoute, builder: (_, _) => const Scaffold(body: Text('PROFILE_PAGE'))),
      ],
    );

    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: authBloc),
        BlocProvider<ProfileBloc>.value(value: profileBloc),
        BlocProvider<ThemeCubit>.value(value: themeCubit),
      ],
      child: MediaQuery(
        data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
        child: MaterialApp.router(theme: theme ?? AppTheme.lightTheme, routerConfig: router),
      ),
    );
  }

  group('SettingsScreen', () {
    testWidgets('renders Clean-White Swiss Bento sections, account card, and zero ellipsis', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Maya'), findsOneWidget);
      expect(find.text('PRO'), findsOneWidget);
      expect(find.text('APPEARANCE'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);
      expect(find.text('Midnight'), findsOneWidget);
      expect(find.text('System'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Sign Out'), 250);
      await tester.ensureVisible(find.text('Sign Out'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Account'), findsOneWidget);
      expect(find.text('Sign Out'), findsOneWidget);

      for (final el in find.byType(Text).evaluate()) {
        final t = el.widget as Text;
        expect(t.overflow, isNot(TextOverflow.ellipsis));
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('hides account security, delete account, and sign out when signed out', (tester) async {
      when(() => authBloc.state).thenReturn(const AuthState.unauthenticated());
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Maya'), findsNothing);
      expect(find.text('Security & Password'), findsNothing);

      await tester.scrollUntilVisible(find.text('About'), 250);
      await tester.ensureVisible(find.text('About'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Account'), findsNothing);
      expect(find.text('Sign Out'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Theme matrix calls ThemeCubit cleanly and inline Test pill previews voice', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      verify(() => themeCubit.toggleSystemTheme(false)).called(1);
      verify(() => themeCubit.toggleMidnight(false)).called(1);
      verify(() => themeCubit.toggleTheme(true)).called(1);

      await tester.ensureVisible(find.text('Test'));
      await tester.tap(find.text('Test'));
      await tester.pumpAndSettle();
      verify(
        () => ttsService.previewPreset(
          TtsVoicePreset.clearGuide,
          onDone: any(named: 'onDone'),
          onError: any(named: 'onError'),
        ),
      ).called(1);
      expect(find.text('Playing'), findsOneWidget);

      await tester.tap(find.text('Playing'));
      await tester.pumpAndSettle();
      verify(() => ttsService.stop()).called(greaterThanOrEqualTo(1));
      expect(find.text('Test'), findsOneWidget);
    });

    testWidgets('toggling Audio & Motion switches persists SharedPreferences and updates services', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Sound Effects'));
      await tester.tap(find.text('Sound Effects'));
      await tester.pumpAndSettle();
      verify(() => soundService.setMuted(true)).called(1);

      await tester.ensureVisible(find.text('Game Sounds'));
      await tester.tap(find.text('Game Sounds'));
      await tester.pumpAndSettle();
      verify(() => soundService.setGameSoundsEnabled(false)).called(1);

      await tester.ensureVisible(find.text('Low Animation Mode'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Low Animation Mode'));
      await tester.pumpAndSettle();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('low_animation_mode'), isFalse);
      expect(VowlMotion.lowAnimationModeOverride.value, isFalse);
    });

    testWidgets('Edit profile dialog saves display name and Sign Out dialog dispatches logout', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Profile'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Aria');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      verify(() => profileBloc.add(const ProfileUpdateDisplayNameRequested('Aria'))).called(1);

      await tester.scrollUntilVisible(find.text('Sign Out'), 250);
      await tester.ensureVisible(find.text('Sign Out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign Out'));
      await tester.pumpAndSettle();
      expect(find.text('Sign Out?'), findsOneWidget);
      await tester.tap(find.text('Sign Out').last);
      await tester.pumpAndSettle();
      verify(() => authBloc.add(const AuthLogoutRequested())).called(1);
    });

    testWidgets('App Language opens searchable LanguagePickerSheet and header Info opens /about', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('App Language'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('App Language'));
      await tester.pumpAndSettle();

      expect(find.text('Search languages...'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Spanish');
      await tester.pumpAndSettle();
      expect(find.text('Español'), findsOneWidget);
      await tester.tap(find.text('Español'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pumpAndSettle();
      expect(di.sl<LocaleService>().currentLocale.languageCode, 'es');
      expect(find.text('Search languages...'), findsNothing);

      await tester.tap(find.byIcon(Icons.info_outline_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text('ABOUT_PAGE'), findsOneWidget);
    });

    testWidgets('Delete Account dialog requires DELETE keyword and dispatches AuthDeleteAccountRequested', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('Delete Account'), 250);
      await tester.ensureVisible(find.text('Delete Account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete Account'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Account Forever?'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'DELETE');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete Account').last);
      await tester.pump();
      verify(() => authBloc.add(const AuthDeleteAccountRequested())).called(1);
    });

    testWidgets('SettingsDialogs.showDeleteConfirmation returns true when confirmed', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      bool confirmed = false;
      final ctx = tester.element(find.byType(SettingsScreen));
      final future = SettingsDialogs.showDeleteConfirmation(
        ctx,
        title: 'Remove Pack?',
        description: 'Delete offline language pack.',
        onConfirm: () => confirmed = true,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(await future, isTrue);
      expect(confirmed, isTrue);
    });

    testWidgets('renders cleanly across compact phone, tablet, 1.3x text scale, Dark & Midnight', (tester) async {
      for (final spec in [
        (size: const Size(360, 640), theme: AppTheme.lightTheme, scale: 1.0),
        (size: const Size(800, 1280), theme: AppTheme.darkTheme, scale: 1.0),
        (size: const Size(390, 844), theme: AppTheme.midnightTheme, scale: 1.3),
      ]) {
        tester.view.physicalSize = Size(spec.size.width * 2, spec.size.height * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(buildApp(size: spec.size, theme: spec.theme, textScale: spec.scale));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('syncs Push Notifications toggle honestly with OS status and opens Device Settings sheet when permanently denied', (tester) async {
      NotificationPermissionHelper.testStatusOverride = () async => NotificationOsStatus.permanentlyDenied;
      when(() => notificationService.requestPermissions()).thenAnswer((_) async => false);

      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('Push Notifications'), 250);
      await tester.ensureVisible(find.text('Push Notifications'));
      await tester.pumpAndSettle();

      expect(find.text('Blocked in device settings — tap to open'), findsOneWidget);

      await tester.tap(find.text('Push Notifications'));
      await tester.pumpAndSettle();

      verify(() => notificationService.requestPermissions()).called(1);
      expect(find.text('Turn On Alerts in Device Settings'), findsOneWidget);
      expect(find.text('Open Device Settings'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
