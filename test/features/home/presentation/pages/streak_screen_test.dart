import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/vowl_tactile_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/progression_bloc.dart';
import 'package:vowl/features/home/presentation/pages/streak_screen.dart';
import 'package:vowl/features/home/presentation/widgets/home_load_error_view.dart';
import 'package:vowl/features/home/presentation/widgets/streak_bento_header.dart';
import 'package:vowl/features/home/presentation/widgets/streak_bento_shimmer.dart';
import 'package:vowl/features/home/presentation/widgets/streak_milestones_card.dart';
import 'package:vowl/features/home/presentation/widgets/streak_protection_pair.dart';
import 'package:vowl/features/home/presentation/widgets/streak_pulse_card.dart';
import 'package:vowl/features/home/presentation/widgets/streak_repair_alert.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockProgressionBloc extends MockBloc<ProgressionEvent, ProgressionState>
    implements ProgressionBloc {}

class MockLocaleService extends Mock implements LocaleService {}

class MockHapticService extends Mock implements HapticService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthBloc mockAuthBloc;
  late MockProgressionBloc mockProgressionBloc;
  late MockLocaleService mockLocale;
  late MockHapticService mockHaptic;
  late StreamController<ProgressionState> progressionCtrl;

  final now = DateTime.now();
  final todayKey =
      '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  final yesterday = now.subtract(const Duration(days: 1));
  final yesterdayKey =
      '${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';

  final activeUser = UserEntity(
    id: 'streak-u1',
    email: 'streak@vowl.app',
    coins: 2500,
    totalExp: 51 * UserGameConstants.kXpPerLevel, // level 52
    currentStreak: 9,
    previousStreak: 0,
    streakFreezes: 1,
    lastLoginDate: yesterday,
    claimedStreakMilestones: const [],
    dailyXpHistory: {yesterdayKey: 40},
  );

  setUpAll(() {
    registerFallbackValue(const AuthReloadUser());
    registerFallbackValue(const ProgressionRepairStreakRequested(300));
    registerFallbackValue(const ProgressionPurchaseStreakFreezeRequested(500));
    registerFallbackValue(const ProgressionActivateDoubleXPRequested(1000));
    registerFallbackValue(const ProgressionClaimStreakMilestoneRequested(7));
    registerFallbackValue(const ProgressionClearMessageRequested());
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    mockAuthBloc = MockAuthBloc();
    mockProgressionBloc = MockProgressionBloc();
    mockLocale = MockLocaleService();
    mockHaptic = MockHapticService();

    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));
    when(
      () => mockLocale.tr(any(), fallback: any(named: 'fallback'), args: any(named: 'args')),
    ).thenAnswer((inv) {
      final fallback = inv.namedArguments[#fallback] as String? ?? '';
      return fallback;
    });
    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockHaptic.error()).thenAnswer((_) async {});

    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
    di.sl.registerSingleton<LocaleService>(mockLocale);
    di.sl.registerSingleton<HapticService>(mockHaptic);
    try {
      initLocaleServiceReference(mockLocale);
    } catch (_) {}

    when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(activeUser));
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream<AuthState>.empty());
    progressionCtrl = StreamController<ProgressionState>.broadcast();
    when(() => mockProgressionBloc.state).thenReturn(const ProgressionState());
    when(() => mockProgressionBloc.stream).thenAnswer((_) => progressionCtrl.stream);
  });

  tearDown(() async {
    CustomSnackBar.dismissCurrent();
    await progressionCtrl.close();
    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
  });

  Widget buildHarness({
    required ThemeData theme,
    Size size = const Size(375, 812),
    double textScale = 1.0,
    TextDirection textDirection = TextDirection.ltr,
  }) {
    final router = GoRouter(
      initialLocation: AppRouter.streakRoute,
      routes: [
        GoRoute(path: AppRouter.streakRoute, builder: (_, _) => const StreakScreen()),
        for (final p in [AppRouter.homeRoute, AppRouter.gamesRoute, AppRouter.questCoinsRoute])
          GoRoute(path: p, builder: (_, _) => Scaffold(body: Text('route:$p'))),
      ],
    );
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: mockAuthBloc),
        BlocProvider<ProgressionBloc>.value(value: mockProgressionBloc),
      ],
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        minTextAdapt: true,
        builder: (_, _) => MaterialApp.router(
          theme: theme,
          routerConfig: router,
          builder: (_, child) => MediaQuery(
            data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
            child: Directionality(textDirection: textDirection, child: child!),
          ),
        ),
      ),
    );
  }

  testWidgets('shows shimmer on unknown state and error view on null unauthenticated user', (tester) async {
    when(() => mockAuthBloc.state).thenReturn(const AuthState.unknown());
    await tester.pumpWidget(buildHarness(theme: AppTheme.lightTheme));
    await tester.pump();
    expect(find.byType(StreakBentoShimmer), findsOneWidget);

    when(() => mockAuthBloc.state).thenReturn(const AuthState.unauthenticated());
    await tester.pumpWidget(buildHarness(theme: AppTheme.lightTheme));
    await tester.pump();
    expect(find.byType(HomeLoadErrorView), findsOneWidget);
  });

  testWidgets('renders Clean Swiss Bento Streak hub, claims milestone, toggles All, buys shield & 2x XP', (
    tester,
  ) async {
    await tester.pumpWidget(buildHarness(theme: AppTheme.lightTheme));
    await tester.pumpAndSettle();

    expect(find.byType(VowlTactileCard), findsNothing);
    expect(find.byType(StreakBentoHeader), findsOneWidget);
    expect(find.byType(StreakPulseCard), findsOneWidget);
    expect(find.byType(StreakMilestonesCard), findsOneWidget);

    // No repair alert when currentStreak > 0
    expect(find.text('Streak Broken — Restore Now'), findsNothing);
    expect(find.text('9 Days'), findsOneWidget);
    expect(find.text('Lv.50 Safe'), findsOneWidget);
    expect(find.text('Complete 1 Quest to Extend'), findsOneWidget);

    // Claim reachable 7-day milestone
    expect(find.text('7-Day Milestone Reached!'), findsOneWidget);
    await tester.tap(find.text('Claim'));
    await tester.pump();
    verify(() => mockProgressionBloc.add(const ProgressionClaimStreakMilestoneRequested(7))).called(1);

    // Expand milestone ladder
    await tester.tap(find.text('All ${UserGameConstants.kStreakMilestoneRewards.length} ›'));
    await tester.pump();
    expect(find.text('Less'), findsOneWidget);

    // Purchase Streak Shield via confirm sheet
    await tester.scrollUntilVisible(find.text('Streak Shield'), 200);
    expect(find.byType(StreakProtectionPair), findsOneWidget);
    await tester.tap(find.text('Streak Shield'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm Purchase'));
    await tester.pumpAndSettle();
    verify(
      () => mockProgressionBloc.add(
        const ProgressionPurchaseStreakFreezeRequested(UserGameConstants.kStreakShieldCost),
      ),
    ).called(1);

    // Emit completion message to unlock in-flight purchase guard
    progressionCtrl.add(const ProgressionState(message: 'progression.streak_shield_purchased'));
    await tester.pump();
    CustomSnackBar.dismissCurrent();
    await tester.pump();

    // Activate 24h Double XP via confirm sheet
    await tester.tap(find.text('Double XP'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm Purchase'));
    await tester.pumpAndSettle();
    verify(
      () => mockProgressionBloc.add(
        const ProgressionActivateDoubleXPRequested(UserGameConstants.kDoubleXpCost),
      ),
    ).called(1);

    expect(tester.takeException(), isNull);
  });

  testWidgets('shows StreakRepairAlert when broken & routes low-coin user to Coins Details', (tester) async {
    final brokenLowCoinUser = activeUser.copyWith(
      currentStreak: 0,
      previousStreak: 12,
      coins: 120,
      dailyXpHistory: {todayKey: 40},
      streakFreezes: UserGameConstants.kMaxStreakShields,
      doubleXPExpiry: DateTime.now().add(const Duration(hours: 5)),
    );
    when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(brokenLowCoinUser));

    await tester.pumpWidget(buildHarness(theme: AppTheme.darkTheme));
    await tester.pumpAndSettle();

    expect(find.byType(StreakRepairAlert), findsOneWidget);
    expect(find.text('Streak Broken — Restore Now'), findsOneWidget);
    expect(find.text('Secured Today'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Max Equipped'), 200);
    expect(find.text('Max Equipped'), findsOneWidget);
    expect(find.text('ACTIVE'), findsOneWidget);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, 600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore 12d Flame · ${UserGameConstants.kStreakRepairCost} Coins'));
    await tester.pumpAndSettle();
    expect(find.text('Need 180 more'), findsOneWidget);
    await tester.tap(find.text('Get Coins'));
    await tester.pumpAndSettle();
    expect(find.text('route:${AppRouter.questCoinsRoute}'), findsOneWidget);
  });

  testWidgets('repairs broken streak when user can afford & survives 320x568@2.0x RTL Midnight + 800x1280', (
    tester,
  ) async {
    final brokenRichUser = activeUser.copyWith(currentStreak: 0, previousStreak: 9, coins: 900);
    when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(brokenRichUser));

    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      buildHarness(
        theme: AppTheme.midnightTheme,
        size: const Size(320, 568),
        textScale: 2.0,
        textDirection: TextDirection.rtl,
      ),
    );
    await tester.pumpAndSettle();

    final repairFinder = find.text(
      'Restore 9d Flame · ${UserGameConstants.kStreakRepairCost} Coins',
    );
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -160));
    await tester.pumpAndSettle();
    await tester.tap(repairFinder);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm Purchase'));
    await tester.pumpAndSettle();
    verify(
      () => mockProgressionBloc.add(
        const ProgressionRepairStreakRequested(UserGameConstants.kStreakRepairCost),
      ),
    ).called(1);
    expect(tester.takeException(), isNull);

    await tester.binding.setSurfaceSize(const Size(800, 1280));
    await tester.pumpWidget(buildHarness(theme: AppTheme.lightTheme, size: const Size(800, 1280)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
