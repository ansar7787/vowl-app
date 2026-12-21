import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/ad_reward_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_tactile_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/progression_bloc.dart';
import 'package:vowl/features/profile/presentation/pages/adventure_xp_screen.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockProgressionBloc extends MockBloc<ProgressionEvent, ProgressionState>
    implements ProgressionBloc {}

class MockLocaleService extends Mock implements LocaleService {}

class MockHapticService extends Mock implements HapticService {}

class MockAppLogger extends Mock implements AppLogger {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthBloc mockAuthBloc;
  late MockProgressionBloc mockProgressionBloc;
  late MockLocaleService mockLocale;
  late MockHapticService mockHaptic;
  late MockAppLogger mockLogger;

  setUpAll(() async {
    await initializeDateFormatting('en');
    registerFallbackValue(const AuthRefreshUser());
    registerFallbackValue(const ProgressionClearMessageRequested());
    registerFallbackValue(
      const ProgressionActivateDoubleXPRequested(UserGameConstants.kDoubleXpCost),
    );
    registerFallbackValue(const ProgressionPurchasePermanentXPBoostRequested(2000));
  });

  setUp(() {
    mockAuthBloc = MockAuthBloc();
    mockProgressionBloc = MockProgressionBloc();
    mockLocale = MockLocaleService();
    mockHaptic = MockHapticService();
    mockLogger = MockAppLogger();

    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));
    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.light()).thenAnswer((_) async {});
    when(
      () => mockLocale.tr(
        any(),
        fallback: any(named: 'fallback'),
        args: any(named: 'args'),
      ),
    ).thenAnswer((inv) => inv.namedArguments[#fallback] as String? ?? '');

    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
    if (di.sl.isRegistered<AppLogger>()) di.sl.unregister<AppLogger>();
    di.sl.registerSingleton<LocaleService>(mockLocale);
    di.sl.registerSingleton<HapticService>(mockHaptic);
    di.sl.registerSingleton<AppLogger>(mockLogger);

    when(() => mockProgressionBloc.state).thenReturn(const ProgressionState());
  });

  tearDown(() {
    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
    if (di.sl.isRegistered<AppLogger>()) di.sl.unregister<AppLogger>();
  });

  Widget buildHarness({
    required UserEntity? user,
    ThemeData? theme,
    Size viewport = const Size(390, 844),
    double textScale = 1.0,
    TextDirection textDirection = TextDirection.ltr,
  }) {
    when(() => mockAuthBloc.state).thenReturn(
      user == null
          ? const AuthState.unauthenticated()
          : AuthState.authenticated(user),
    );

    final router = GoRouter(
      initialLocation: AppRouter.adventureXPRoute,
      routes: [
        GoRoute(
          path: AppRouter.profileRoute,
          builder: (_, _) => const Scaffold(body: Text('PROFILE_SCREEN')),
        ),
        GoRoute(
          path: AppRouter.questCoinsRoute,
          builder: (_, _) => const Scaffold(body: Text('COINS_SCREEN')),
        ),
        GoRoute(
          path: AppRouter.levelRoute,
          builder: (_, _) => const Scaffold(body: Text('LEVEL_SCREEN')),
        ),
        GoRoute(
          path: AppRouter.progressDashboardRoute,
          builder: (_, _) => const Scaffold(body: Text('REPORT_SCREEN')),
        ),
        GoRoute(
          path: AppRouter.adventureXPRoute,
          builder: (_, _) => const AdventureXPScreen(),
        ),
      ],
    );

    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: mockAuthBloc),
        BlocProvider<ProgressionBloc>.value(value: mockProgressionBloc),
      ],
      child: MaterialApp.router(
        theme: theme ?? AppTheme.lightTheme,
        routerConfig: router,
        builder: (context, child) {
          final mq = MediaQuery.of(context).copyWith(
            size: viewport,
            textScaler: TextScaler.linear(textScale),
            disableAnimations: true,
          );
          return Directionality(
            textDirection: textDirection,
            child: MediaQuery(data: mq, child: child!),
          );
        },
      ),
    );
  }

  testWidgets('unauthenticated user sees signed-out prompt and clean back navigation', (
    tester,
  ) async {
    await tester.pumpWidget(buildHarness(user: null));
    await tester.pumpAndSettle();

    expect(find.text('Adventure XP'), findsOneWidget);
    expect(find.text('Sign in to view your XP velocity and power-ups.'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();
    expect(find.text('PROFILE_SCREEN'), findsOneWidget);
  });

  testWidgets('renders 2.2x stacked multiplier, 3-metric footer, chart tap & routing', (
    tester,
  ) async {
    final now = DateTime.now();
    final todayKey = DateFormat('yyyy-MM-dd').format(now);
    final startOfWeek = DateTime(now.year, now.month, now.day - (now.weekday - 1));
    final monKey = DateFormat('yyyy-MM-dd').format(startOfWeek);
    final monLabel = DateFormat.E('en').format(startOfWeek);

    final stackedUser = UserEntity(
      id: 'xp-stacked',
      email: 'xp@vowl.app',
      displayName: 'Aria',
      coins: 1500,
      totalExp: 2645,
      hasPermanentXPBoost: true,
      doubleXPExpiry: now.add(const Duration(hours: 5)),
      dailyXpHistory: {todayKey: 120, if (monKey != todayKey) monKey: 75},
      completedLevels: const {
        'flashcards': [1, 2],
      },
    );

    await tester.pumpWidget(buildHarness(user: stackedUser));
    await tester.pumpAndSettle();

    expect(find.text('EXPERIENCE ENGINE'), findsOneWidget);
    expect(find.text('2,645 XP'), findsOneWidget);
    expect(find.textContaining('2.2x Stacked'), findsOneWidget);
    expect(find.text('Lvl 11'), findsOneWidget);
    expect(find.text('1,500'), findsOneWidget);

    expect(find.text('LANGUAGE MASTERY'), findsNothing);
    expect(find.text('Streak Shield'), findsNothing);
    expect(find.byType(VowlTactileCard), findsNothing);
    expect(find.byType(AdRewardCard), findsNothing);

    if (monKey != todayKey) {
      await tester.tap(find.text(monLabel));
      await tester.pumpAndSettle();
      expect(find.text('$monLabel · 75 XP'), findsOneWidget);
    }

    await tester.tap(find.text('Lvl 11'));
    await tester.pumpAndSettle();
    expect(find.text('LEVEL_SCREEN'), findsOneWidget);
  });

  testWidgets('XP store locks Golden Scroll honestly, confirms Double XP & links report', (
    tester,
  ) async {
    final user = UserEntity(
      id: 'xp-store',
      email: 'store@vowl.app',
      displayName: 'Kian',
      coins: 1500,
      totalExp: 500,
    );

    await tester.pumpWidget(buildHarness(user: user));
    await tester.pumpAndSettle();

    expect(find.text('XP MULTIPLIERS'), findsOneWidget);
    expect(find.text('VIP · Lvl 200'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Double XP (24h)'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Double XP (24h)'));
    await tester.pumpAndSettle();

    expect(find.text('COST'), findsOneWidget);
    expect(find.text('500 Coins'), findsOneWidget);
    await tester.tap(find.text('Purchase'));
    await tester.pumpAndSettle();

    verify(
      () => mockProgressionBloc.add(
        const ProgressionActivateDoubleXPRequested(UserGameConstants.kDoubleXpCost),
      ),
    ).called(1);

    await tester.scrollUntilVisible(
      find.text('Curriculum Report'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Curriculum Report'));
    await tester.pumpAndSettle();
    expect(find.text('REPORT_SCREEN'), findsOneWidget);
  });

  testWidgets('Recent XP Ledger filters Quests/Rewards & expands beyond 6 rows', (
    tester,
  ) async {
    final activities = [
      {'gameType': 'wordClash', 'xpEarned': 25},
      {'gameType': 'arenaDuel', 'xpEarned': 40, 'coinsEarned': 15},
      {'gameType': 'dailyWords', 'xpEarned': 15},
      {'gameType': 'phraseDuel', 'xpEarned': 20},
      {'gameType': 'sentenceStrike', 'xpEarned': 30},
      {'gameType': 'contextBlitz', 'xpEarned': 35},
      {'gameType': 'badgeReward', 'badgeName': 'Bronze Wings', 'xpEarned': 50},
      {'gameType': 'coinOnlyBonus', 'xpEarned': 0, 'coinsEarned': 25},
    ];
    final ledgerUser = UserEntity(
      id: 'xp-ledger',
      email: 'ledger@vowl.app',
      displayName: 'Nora',
      coins: 200,
      recentActivities: activities,
    );

    await tester.pumpWidget(buildHarness(user: ledgerUser));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Show All (7)'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Show All (7)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show All (7)'));
    await tester.pumpAndSettle();
    expect(find.text('Bronze Wings'), findsOneWidget);
    expect(find.text('Show Less'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Rewards'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Rewards'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rewards'));
    await tester.pumpAndSettle();
    expect(find.text('Bronze Wings'), findsOneWidget);
    expect(find.text('Word Clash'), findsNothing);
  });

  testWidgets('ProgressionBloc listener maps progression keys & ServerFailure cleanly', (
    tester,
  ) async {
    final user = UserEntity(
      id: 'xp-msg',
      email: 'msg@vowl.app',
      displayName: 'Eli',
      coins: 500,
    );

    whenListen(
      mockProgressionBloc,
      Stream<ProgressionState>.fromIterable([
        const ProgressionState(),
        const ProgressionState(
          message: 'progression.double_xp_activated',
          lastPurchaseSuccess: true,
        ),
        const ProgressionState(
          message: 'ServerFailure: timeout',
          lastPurchaseSuccess: false,
        ),
      ]),
      initialState: const ProgressionState(),
    );

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => buildHarness(user: user),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('progression.double_xp_activated'), findsNothing);
    verify(() => mockLogger.error(any(), error: any(named: 'error'))).called(1);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('renders cleanly in 320x568@2.0x RTL Midnight & Dark Tablet 800x1280', (
    tester,
  ) async {
    final edgeUser = UserEntity(
      id: 'xp-edge',
      email: 'edge@vowl.app',
      displayName: 'Omar',
      coins: 9999,
      totalExp: 205 * 250,
      isPremium: true,
      hasPermanentXPBoost: true,
    );

    await tester.pumpWidget(
      buildHarness(
        user: edgeUser,
        theme: AppTheme.midnightTheme,
        viewport: const Size(320, 568),
        textScale: 2.0,
        textDirection: TextDirection.rtl,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('OWNED'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('OWNED'), findsOneWidget);

    await tester.pumpWidget(
      buildHarness(
        user: edgeUser,
        theme: AppTheme.darkTheme,
        viewport: const Size(800, 1280),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
