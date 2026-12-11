import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/games/presentation/pages/games_screen.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockEconomyBloc extends MockBloc<EconomyEvent, EconomyState>
    implements EconomyBloc {}

class MockHapticService extends Mock implements HapticService {}

class MockLocaleService extends Mock implements LocaleService {}

class MockAppLogger extends Mock implements AppLogger {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthBloc mockAuthBloc;
  late MockEconomyBloc mockEconomyBloc;
  late MockHapticService mockHapticService;
  late MockAppLogger mockLogger;
  late ScrollController gamesScrollController;
  late List<String> navigatedRoutes;
  final mockLocaleService = MockLocaleService();

  const testUser = UserEntity(
    id: 'user_123',
    email: 'learner@vowl.app',
    displayName: 'Aria Stark',
    currentStreak: 12,
    totalExp: 4500,
    coins: 350,
    completedLevels: {
      'readAndAnswer': [1, 2, 3],
      'repeatSentence': [1, 2],
      'grammarQuest': [1, 2, 3, 4],
    },
    unlockedLevels: {
      'grammarQuest': 5,
    },
  );

  setUpAll(() {
    try {
      initLocaleServiceReference(mockLocaleService);
    } catch (_) {}
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    navigatedRoutes = [];
    reset(mockLocaleService);

    mockAuthBloc = MockAuthBloc();
    mockEconomyBloc = MockEconomyBloc();
    mockHapticService = MockHapticService();
    mockLogger = MockAppLogger();
    gamesScrollController = ScrollController();

    if (di.sl.isRegistered<ScrollController>(instanceName: 'games')) {
      di.sl.unregister<ScrollController>(instanceName: 'games');
    }
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    if (di.sl.isRegistered<AppLogger>()) di.sl.unregister<AppLogger>();

    di.sl.registerSingleton<ScrollController>(
      gamesScrollController,
      instanceName: 'games',
    );
    di.sl.registerSingleton<HapticService>(mockHapticService);
    di.sl.registerSingleton<LocaleService>(mockLocaleService);
    di.sl.registerSingleton<AppLogger>(mockLogger);

    when(() => mockLocaleService.currentLocale).thenReturn(const Locale('en'));
    when(
      () => mockLocaleService.tr(
        any(),
        fallback: any(named: 'fallback'),
        args: any(named: 'args'),
      ),
    ).thenAnswer(
      (inv) =>
          inv.namedArguments[#fallback] as String? ??
          inv.positionalArguments.first as String,
    );

    when(
      () => mockAuthBloc.state,
    ).thenReturn(AuthState.authenticated(testUser));
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream.empty());

    when(() => mockEconomyBloc.state).thenReturn(const EconomyState());
    when(() => mockEconomyBloc.stream).thenAnswer((_) => const Stream.empty());
  });

  tearDown(() {
    gamesScrollController.dispose();
  });

  Widget createWidgetUnderTest({ThemeMode themeMode = ThemeMode.light}) {
    final router = GoRouter(
      initialLocation: '/games',
      routes: [
        GoRoute(
          path: '/games',
          builder: (context, state) => const GamesScreen(),
        ),
        GoRoute(
          path: '/game',
          builder: (context, state) {
            navigatedRoutes.add(state.uri.toString());
            return Scaffold(
              body: Center(
                child: Text(
                  'Game Screen: ${state.uri.queryParameters['gameType']}',
                ),
              ),
            );
          },
        ),
        GoRoute(
          path: '/learn',
          builder: (context, state) {
            navigatedRoutes.add(state.uri.toString());
            return Scaffold(
              body: Center(
                child: Text(
                  'Learn Screen: ${state.uri.queryParameters['gameType']}',
                ),
              ),
            );
          },
        ),
        GoRoute(
          path: '/practice',
          builder: (context, state) {
            navigatedRoutes.add(state.uri.toString());
            return Scaffold(
              body: Center(
                child: Text(
                  'Practice Screen: ${state.uri.queryParameters['gameType']}',
                ),
              ),
            );
          },
        ),
        GoRoute(
          path: '/levels',
          builder: (context, state) {
            navigatedRoutes.add(state.uri.toString());
            return Scaffold(
              body: Center(
                child: Text(
                  'Level Map: ${state.uri.queryParameters['gameType']}',
                ),
              ),
            );
          },
        ),
        GoRoute(
          path: '/category-games',
          builder: (context, state) {
            navigatedRoutes.add(state.uri.toString());
            return Scaffold(
              body: Center(
                child: Text(
                  'Category Games: ${state.uri.queryParameters['category']}',
                ),
              ),
            );
          },
        ),
        GoRoute(
          path: '/word-snap',
          builder: (context, state) {
            navigatedRoutes.add(state.uri.toString());
            return const Scaffold(body: Center(child: Text('Word Snap')));
          },
        ),
        GoRoute(
          path: '/word-mixer',
          builder: (context, state) {
            navigatedRoutes.add(state.uri.toString());
            return const Scaffold(body: Center(child: Text('Word Mixer')));
          },
        ),
      ],
    );

    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: mockAuthBloc),
        BlocProvider<EconomyBloc>.value(value: mockEconomyBloc),
      ],
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (context, child) => MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
        ),
      ),
    );
  }

  group('GamesScreen - Loading / Shimmer State Tests', () {
    testWidgets('renders shimmer placeholder when auth state user is null', (
      tester,
    ) async {
      when(
        () => mockAuthBloc.state,
      ).thenReturn(const AuthState.unauthenticated());

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pump();

      expect(find.byType(CustomScrollView), findsNothing);
      expect(find.byType(Scaffold), findsOneWidget);
    });
  });

  group('GamesScreen - Authenticated Header & 10/10 Components', () {
    testWidgets('renders Quest Hub App Bar with user coins and streak stats', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Quest Hub'), findsOneWidget);
      expect(find.text('350'), findsOneWidget); // User coins
      expect(find.text('12'), findsOneWidget); // User streak
    });

    testWidgets(
      'renders Quick Resume Hero Card with active game and PLAY button',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Quick Resume'), findsOneWidget);
        expect(find.text('Play'), findsWidgets);
        // Ensure no raw translation placeholder "{}" is rendered
        expect(find.textContaining('{}'), findsNothing);
        // Verify progress level text under progress bar
        expect(find.textContaining(' / 20'), findsOneWidget);
        // Verify linear progress indicator is rendered
        expect(find.byType(LinearProgressIndicator), findsWidgets);
      },
    );

    testWidgets(
      'renders Quick Resume Hero Card with UNLOCK button and key icon, intercepting with TollGateBottomSheet when at toll gate',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        const tollGateUser = UserEntity(
          id: 'user_toll',
          email: 'toll@vowl.app',
          displayName: 'Alex Learner',
          coins: 100,
          currentStreak: 5,
          isPremium: false,
          completedLevels: {
            'sentenceBuilder': [1, 2, 3],
          },
          unlockedLevels: {
            'sentenceBuilder': 3,
          },
          categoryStats: {
            'writing': 65,
          },
        );

        when(() => mockAuthBloc.state)
            .thenReturn(AuthState.authenticated(tollGateUser));

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Quick Resume'), findsOneWidget);
        expect(find.text('Unlock'), findsWidgets);
        expect(find.byIcon(Icons.lock_rounded), findsWidgets);
        expect(find.byIcon(Icons.vpn_key_rounded), findsWidgets);

        // Tapping the unlock button opens TollGateBottomSheet instead of pushing /game
        await tester.tap(find.text('Unlock').first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(BottomSheet), findsOneWidget);
        expect(navigatedRoutes.any((r) => r.contains('/game')), isFalse);
      },
    );

    testWidgets(
      'renders 1v1 PvP Duel flagship card with exact production rewards',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('1v1 Duel'), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('1v1 Duel')).dy,
          lessThan(tester.getTopLeft(find.text('Quick Resume')).dy),
        );
        // Exact production rewards verified from repository implementations
        expect(find.textContaining('Win 50'), findsOneWidget); // 1v1 duel winner
        expect(find.textContaining('+5 XP'), findsOneWidget);
        expect(find.textContaining('30 coins entry'), findsOneWidget);
        expect(
          find.text('+50 XP'),
          findsNothing,
        ); // 50 XP economy inflation bug fixed
        expect(
          find.text('+40 XP'),
          findsNothing,
        ); // Erroneous placeholder absent
      },
    );

    testWidgets('renders Curriculum Mastery Card with achievable tier', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('Beginner Tier'), findsOneWidget);
    });

    testWidgets('renders Category Filter Dock and search field', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Quest Archive'), findsOneWidget);
      expect(find.text('100+ Games'), findsOneWidget);
      expect(find.text('All (100)'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });
  });

  group('GamesScreen - Overworld Realms & Serpentine Map Integration', () {
    testWidgets('renders Overworld Realm Cards in default view', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('Speaking'), findsWidgets);
      expect(find.text('Play'), findsWidgets);
    });

    testWidgets('tapping a category filter pill renders in-place CategoryOverworldMap', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Tap Speaking filter pill (visible in the initial dock scroll position)
      await tester.tap(find.text('Speaking').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Verifies active realm header banner renders cleanly without redundant All Topics button
      expect(find.text('All Topics'), findsNothing);
      expect(find.textContaining('Tap any level to play'), findsOneWidget);

      // Tapping "All" category pill in the dock restores the Overworld Realms Sliver
      await tester.tap(find.textContaining('All ('), warnIfMissed: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('Speaking'), findsWidgets);
    });
  });

  group('GamesScreen - Theme & Small Screen Layout Safety', () {
    testWidgets('renders cleanly in dark mode without visual glitches', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createWidgetUnderTest(themeMode: ThemeMode.dark));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(GamesScreen), findsOneWidget);
      expect(find.text('Quest Hub'), findsOneWidget);
    });

    testWidgets('small screen (320dp width) zero-overflow layout safety', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(tester.takeException(), isNull);
      expect(find.byType(GamesScreen), findsOneWidget);
    });
  });

  group('GamesScreen - Production Logic & Accessibility Regressions', () {
    testWidgets(
      'Quick Resume prioritizes recentActivities unmastered quest over highest count',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final recentActivityUser = testUser.copyWith(
          completedLevels: const {
            'flashcards': [1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
            'readAndAnswer': [1],
          },
          recentActivities: const [
            {'type': 'quest', 'gameType': 'readAndAnswer'},
          ],
        );

        when(
          () => mockAuthBloc.state,
        ).thenReturn(AuthState.authenticated(recentActivityUser));

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Read & Answer'), findsOneWidget);
        expect(find.textContaining('Level 2 /'), findsOneWidget);
      },
    );

    testWidgets(
      'new user shows 0.0 empty progress bars and ignores invalid duplicate levels',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        const freshUser = UserEntity(
          id: 'new_user_1',
          email: 'new@vowl.app',
          displayName: 'Fresh Learner',
        );

        when(
          () => mockAuthBloc.state,
        ).thenReturn(AuthState.authenticated(freshUser));

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Sentence Builder'), findsOneWidget);
        expect(find.textContaining('Level 1 /'), findsOneWidget);
        expect(find.text('(0 lvls)'), findsOneWidget);

        final bars = tester.widgetList<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        );
        expect(bars, isNotEmpty);
        // Quick Resume (first) and Mastery Card (second) must both be strictly 0.0
        expect(bars.first.value, equals(0.0));
        expect(bars.elementAt(1).value, equals(0.0));

        // Out-of-range & duplicate level IDs must not inflate tier count
        final noisyUser = freshUser.copyWith(
          completedLevels: const {
            'readAndAnswer': [1, 1, 0, -3, 99999],
          },
        );
        when(
          () => mockAuthBloc.state,
        ).thenReturn(AuthState.authenticated(noisyUser));

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('(1 lvls)'), findsOneWidget);
      },
    );

    testWidgets(
      'renders cleanly in Midnight AMOLED mode and RTL layout without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.rtl,
            child: MultiBlocProvider(
              providers: [
                BlocProvider<AuthBloc>.value(value: mockAuthBloc),
                BlocProvider<EconomyBloc>.value(value: mockEconomyBloc),
              ],
              child: ScreenUtilInit(
                designSize: const Size(390, 844),
                minTextAdapt: true,
                splitScreenMode: true,
                builder: (context, child) => MaterialApp(
                  theme: AppTheme.midnightTheme,
                  home: const Directionality(
                    textDirection: TextDirection.rtl,
                    child: GamesScreen(),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(tester.takeException(), isNull);
        expect(find.byType(GamesScreen), findsOneWidget);
        expect(find.text('1v1 Duel'), findsOneWidget);
      },
    );

    testWidgets(
      'search grid and empty search render with zero overflow at 320dp and 1.3x scale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 1200),
              textScaler: TextScaler.linear(1.3),
            ),
            child: createWidgetUnderTest(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Search matching grid cards
        await tester.enterText(find.byType(TextField), 'grammar');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(tester.takeException(), isNull);
        expect(find.text('Grammar Quest'), findsWidgets);

        // Search empty state
        await tester.enterText(find.byType(TextField), 'zzzz_nonexistent_quest');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(tester.takeException(), isNull);
        expect(find.text('No matching quests found'), findsOneWidget);
      },
    );

    testWidgets(
      'Curriculum Mastery Master tier (350 levels) shows 150 to 500 instead of blank label',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        // 350 valid levels across non-legacy quests -> Master tier (300..500)
        final masterUser = testUser.copyWith(
          completedLevels: {
            'grammarQuest': List.generate(100, (i) => i + 1),
            'readAndAnswer': List.generate(100, (i) => i + 1),
            'repeatSentence': List.generate(100, (i) => i + 1),
            'sentenceBuilder': List.generate(50, (i) => i + 1),
          },
        );
        when(
          () => mockAuthBloc.state,
        ).thenReturn(AuthState.authenticated(masterUser));

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.textContaining('Master Tier'), findsOneWidget);
        expect(find.text('(350 lvls)'), findsOneWidget);
        expect(find.text('150 to 500 👑'), findsOneWidget);
      },
    );

    testWidgets(
      'Quick Resume routes phased elite_mastery game to /learn before /practice and /game',
      (tester) async {
        tester.view.physicalSize = const Size(800, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        const eliteResumeUser = UserEntity(
          id: 'user_elite_resume',
          email: 'elite@vowl.app',
          displayName: 'Nova',
          isPremium: true,
          completedLevels: {
            'storyBuilder': [1],
          },
          unlockedLevels: {
            'storyBuilder': 2,
          },
          recentActivities: [
            {'type': 'quest', 'gameType': 'storyBuilder'},
          ],
        );

        when(
          () => mockAuthBloc.state,
        ).thenReturn(AuthState.authenticated(eliteResumeUser));

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        await tester.tap(find.text('Play').first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          navigatedRoutes.first,
          equals('/learn?category=elite_mastery&gameType=storyBuilder&level=2'),
        );
      },
    );
  });
}
