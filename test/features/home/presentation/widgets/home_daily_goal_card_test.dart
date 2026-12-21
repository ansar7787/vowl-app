import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/error/failures.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/daily_words/data/services/daily_words_service.dart';
import 'package:vowl/features/home/presentation/utils/home_ritual_service.dart';
import 'package:vowl/features/home/presentation/utils/home_vault_state.dart';
import 'package:vowl/features/home/presentation/widgets/home_daily_goal_card.dart';
import 'package:vowl/features/home/presentation/widgets/home_daily_goal_parts.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockEconomyBloc extends MockBloc<EconomyEvent, EconomyState>
    implements EconomyBloc {}

class MockDailyWordsService extends Mock implements DailyWordsService {}

class MockHapticService extends Mock implements HapticService {}

class MockLocaleService extends Mock implements LocaleService {}

class _FakeAuthEvent extends Fake implements AuthEvent {}

class _FakeEconomyEvent extends Fake implements EconomyEvent {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthBloc mockAuthBloc;
  late MockEconomyBloc mockEconomyBloc;
  late MockDailyWordsService mockDailyWords;
  late MockHapticService mockHaptic;
  late MockLocaleService mockLocale;
  late List<String> pushedRoutes;

  setUpAll(() {
    registerFallbackValue(_FakeAuthEvent());
    registerFallbackValue(_FakeEconomyEvent());
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    VowlMotion.lowAnimationModeOverride.value = true;
    HomeVaultState.reset();
    pushedRoutes = [];

    mockAuthBloc = MockAuthBloc();
    mockEconomyBloc = MockEconomyBloc();
    mockDailyWords = MockDailyWordsService();
    mockHaptic = MockHapticService();
    mockLocale = MockLocaleService();

    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));
    when(
      () => mockLocale.tr(
        any(),
        fallback: any(named: 'fallback'),
        args: any(named: 'args'),
      ),
    ).thenAnswer((inv) {
      final fallback = inv.namedArguments[#fallback] as String?;
      final key = inv.positionalArguments.first as String;
      final args = inv.namedArguments[#args] as List<String>?;
      var out = fallback ?? key;
      if (args != null) {
        for (final arg in args) {
          out = out.replaceFirst('{}', arg);
        }
      }
      return out;
    });
    initLocaleServiceReference(mockLocale);

    for (final unregister in [
      () {
        if (di.sl.isRegistered<DailyWordsService>()) {
          di.sl.unregister<DailyWordsService>();
        }
      },
      () {
        if (di.sl.isRegistered<HapticService>()) {
          di.sl.unregister<HapticService>();
        }
      },
    ]) {
      unregister();
    }
    di.sl.registerSingleton<DailyWordsService>(mockDailyWords);
    di.sl.registerSingleton<HapticService>(mockHaptic);

    when(() => mockDailyWords.isTodayCompleted).thenReturn(false);
    when(() => mockDailyWords.wordsForReview).thenReturn(const []);
    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.light()).thenAnswer((_) async {});
    when(() => mockHaptic.warning()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});

    when(
      () => mockEconomyBloc.state,
    ).thenReturn(const EconomyState(isDailyRewardAvailable: true));
  });

  tearDown(() {
    HomeVaultState.reset();
    VowlMotion.lowAnimationModeOverride.value = false;
    if (di.sl.isRegistered<DailyWordsService>()) {
      di.sl.unregister<DailyWordsService>();
    }
    if (di.sl.isRegistered<HapticService>()) {
      di.sl.unregister<HapticService>();
    }
  });

  Widget buildCard({
    required UserEntity user,
    void Function({required Offset originOffset, required int coins})? onClaimed,
    int? globalRank,
    ({int? nextRank, int? xpToNext})? rankChase,
    DateTime? nowOverride,
    ThemeData? theme,
    Size size = const Size(375, 812),
    double textScale = 1.0,
    TextDirection direction = TextDirection.ltr,
  }) {
    when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(user));
    final router = GoRouter(
      initialLocation: '/test',
      routes: [
        GoRoute(
          path: '/test',
          builder: (_, _) => Scaffold(
            body: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: HomeDailyGoalCard(
                  user: user,
                  globalRank: globalRank,
                  rankChase: rankChase,
                  nowOverride: nowOverride,
                  onClaimed: onClaimed ?? ({required originOffset, required coins}) {},
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: AppRouter.streakRoute,
          builder: (_, _) {
            pushedRoutes.add(AppRouter.streakRoute);
            return const Scaffold(body: Text('Streak Route'));
          },
        ),
        GoRoute(
          path: AppRouter.leaderboardRoute,
          builder: (_, _) {
            pushedRoutes.add(AppRouter.leaderboardRoute);
            return const Scaffold(body: Text('Leaderboard Route'));
          },
        ),
        GoRoute(
          path: AppRouter.progressDashboardRoute,
          builder: (_, _) {
            pushedRoutes.add(AppRouter.progressDashboardRoute);
            return const Scaffold(body: Text('Progress Route'));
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
        builder: (_, _) => MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: Directionality(
            textDirection: direction,
            child: MaterialApp.router(
              key: UniqueKey(),
              theme: theme ?? AppTheme.lightTheme,
              routerConfig: router,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'displays today XP progress, gate-locks Daily Vault before activity, and emits 0 bloc events',
    (tester) async {
      final now = DateTime(2026, 12, 19, 10, 0);
      final user = UserEntity(
        id: 'u_locked',
        email: 'u@vowl.app',
        currentStreak: 0,
        dailyXpHistory: const {},
        lastDailyRewardDate: DateTime(2026, 12, 18),
      );

      await tester.pumpWidget(buildCard(user: user, nowOverride: now));
      await tester.pumpAndSettle();

      expect(find.text("Today's Goal"), findsOneWidget);
      expect(find.text('0/30 XP'), findsOneWidget);
      expect(find.byType(DailyGoalWeekDots), findsOneWidget);
      expect(find.byType(VowlProgressBar), findsOneWidget);
      expect(
        find.text('1 lesson or word to unlock'),
        findsOneWidget,
      );

      await tester.tap(find.text('1 lesson or word to unlock'));
      await tester.pumpAndSettle();

      verify(() => mockHaptic.light()).called(1);
      verifyNever(() => mockAuthBloc.add(any()));
      verifyNever(() => mockEconomyBloc.add(any()));
    },
  );

  testWidgets(
    'shows green completion checkmark at 30+ XP and claims unlocked Daily Bonus optimistically',
    (tester) async {
      final now = DateTime(2026, 12, 19, 14, 0);
      final todayKey = HomeRitualSnapshot.formatDateKey(now);
      final user = UserEntity(
        id: 'u_claim',
        email: 'u@vowl.app',
        currentStreak: 4,
        dailyXpHistory: {todayKey: 35},
        lastStreakDate: todayKey,
        lastDailyRewardDate: DateTime(2026, 12, 18),
      );

      int? burstCoins;
      when(() => mockEconomyBloc.add(any())).thenAnswer((inv) {
        final event = inv.positionalArguments.first;
        if (event is EconomyClaimDailyChestRequested) {
          event.completer?.complete(const Right(null));
        }
      });

      await tester.pumpWidget(
        buildCard(
          user: user,
          nowOverride: now,
          onClaimed: ({required originOffset, required coins}) {
            burstCoins = coins;
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('35/30 XP'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
      expect(find.text('Claim Daily Bonus'), findsOneWidget);
      final xpBar = tester.widget<VowlProgressBar>(find.byType(VowlProgressBar));
      expect(xpBar.activeColor, AppColors.emerald600);
      final vaultBtn = tester.widget<VowlBentoButton>(find.byType(VowlBentoButton));
      expect(vaultBtn.backgroundColor, AppColors.indigo600);
      expect(vaultBtn.foregroundColor, Colors.white);

      await tester.tap(find.text('Claim Daily Bonus'));
      await tester.pumpAndSettle();

      expect(burstCoins, isNotNull);
      expect(burstCoins!, greaterThan(0));
      verify(
        () => mockAuthBloc.add(any(that: isA<AuthCoinsAwardedOptimistic>())),
      ).called(1);
      verify(
        () => mockEconomyBloc.add(
          any(that: isA<EconomyClaimDailyChestRequested>()),
        ),
      ).called(1);
      expect(find.text('Goal hit — +5 bonus XP today ✓'), findsOneWidget);
      expect(
        find.text('+$burstCoins Coins Claimed Today'),
        findsOneWidget,
      );
      expect(find.text('+$burstCoins'), findsOneWidget);

      // Receipt bar stays smooth and auto-tucks after 5 seconds cleanly.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(
        find.text('+$burstCoins Coins Claimed Today'),
        findsNothing,
      );
      expect(find.text('+$burstCoins'), findsOneWidget);

      // Tapping small coin chip reveals the receipt again, then auto-tucks.
      await tester.tap(find.text('+$burstCoins'));
      await tester.pumpAndSettle();
      expect(
        find.text('+$burstCoins Coins Claimed Today'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(
        find.text('+$burstCoins Coins Claimed Today'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'rolls back optimistic coins on ServerFailure during Daily Bonus claim',
    (tester) async {
      final now = DateTime(2026, 12, 19, 14, 0);
      final todayKey = HomeRitualSnapshot.formatDateKey(now);
      final user = UserEntity(
        id: 'u_fail',
        email: 'u@vowl.app',
        currentStreak: 2,
        dailyXpHistory: {todayKey: 20},
        lastStreakDate: todayKey,
        lastDailyRewardDate: DateTime(2026, 12, 18),
      );

      when(() => mockEconomyBloc.add(any())).thenAnswer((inv) {
        final event = inv.positionalArguments.first;
        if (event is EconomyClaimDailyChestRequested) {
          event.completer?.complete(const Left(ServerFailure('fail')));
        }
      });

      await tester.pumpWidget(buildCard(user: user, nowOverride: now));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Claim Daily Bonus'));
      await tester.pumpAndSettle();

      verify(
        () => mockAuthBloc.add(any(that: isA<AuthCoinsRollback>())),
      ).called(1);
      expect(find.text('Claim Daily Bonus'), findsOneWidget);
    },
  );

  testWidgets(
    'shows evening streak urgency, 0-shield bar navigation, and passes 320x568 2.0x RTL Dark invariants',
    (tester) async {
      final now = DateTime(2026, 12, 19, 20, 0);
      final user = UserEntity(
        id: 'u_urgent',
        email: 'u@vowl.app',
        currentStreak: 5,
        coins: 500,
        streakFreezes: 0,
        lastStreakDate: '2026-12-18',
        dailyXpHistory: const {},
      );

      await tester.pumpWidget(
        buildCard(
          user: user,
          nowOverride: now,
          theme: AppTheme.darkTheme,
          size: const Size(320, 568),
          textScale: 2.0,
          direction: TextDirection.rtl,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      expect(find.text('Save 5d streak (4h left)'), findsOneWidget);
      expect(find.text('0 Shields — Protect streak ›'), findsOneWidget);
      expect(find.byType(Divider), findsNothing);
      expect(find.byType(BackdropFilter), findsNothing);
      for (final text in tester.widgetList<Text>(find.byType(Text))) {
        expect(text.overflow, isNot(TextOverflow.ellipsis));
      }
      for (final box in tester.widgetList<FittedBox>(find.byType(FittedBox))) {
        expect(
          find.descendant(
            of: find.byWidget(box),
            matching: find.byType(Text),
          ),
          findsNothing,
        );
      }

      await tester.tap(find.text('0 Shields — Protect streak ›'));
      await tester.pumpAndSettle();
      expect(pushedRoutes, contains(AppRouter.streakRoute));
    },
  );

  testWidgets(
    'connects M-S weekly XP strip to Weekly League overtake target and routes on tap',
    (tester) async {
      final now = DateTime(2026, 12, 16, 14, 0); // Wednesday
      final user = UserEntity(
        id: 'u_chase',
        email: 'u@vowl.app',
        currentStreak: 3,
        dailyXpHistory: const {
          '2026-12-14': 30,
          '2026-12-15': 20,
          '2026-12-16': 15,
        },
        lastDailyRewardDate: now,
      );

      await tester.pumpWidget(
        buildCard(
          user: user,
          globalRank: 24,
          rankChase: (nextRank: 23, xpToNext: 12),
          nowOverride: now,
          theme: AppTheme.midnightTheme,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('This week: 65 XP'), findsOneWidget);
      expect(find.text('Pass #23 (+12 XP) ›'), findsOneWidget);
      final xpBar = tester.widget<VowlProgressBar>(find.byType(VowlProgressBar));
      expect(xpBar.activeColor, AppColors.indigo500);

      await tester.tap(find.text('Pass #23 (+12 XP) ›'));
      await tester.pumpAndSettle();
      expect(pushedRoutes, contains(AppRouter.leaderboardRoute));
    },
  );

  testWidgets(
    'renders missed past day in error red and flips to green when streak is restored',
    (tester) async {
      final now = DateTime(2026, 12, 17, 14, 0); // Thursday
      final brokenUser = UserEntity(
        id: 'u_missed',
        email: 'u@vowl.app',
        currentStreak: 0,
        previousStreak: 4,
        dailyXpHistory: const {
          '2026-12-14': 30, // Mon done
          // Tue (15) = 0, Wed (16) = 0 missed!
        },
        lastDailyRewardDate: now,
      );

      await tester.pumpWidget(
        buildCard(user: brokenUser, nowOverride: now, theme: AppTheme.lightTheme),
      );
      await tester.pumpAndSettle();

      // Verify Tuesday (index 1) has crisp error border & red square indicator.
      final redContainers = tester
          .widgetList<Container>(find.descendant(
            of: find.byType(DailyGoalWeekDots),
            matching: find.byType(Container),
          ))
          .where((c) {
            final dec = c.decoration;
            return dec is BoxDecoration && dec.color == AppColors.red500;
          });
      expect(redContainers.length, 2); // Tue + Wed missed

      // Now simulate user restoring 4d streak + practicing today: past streak days turn green.
      final restoredUser = brokenUser.copyWith(
        currentStreak: 5,
        previousStreak: 0,
        lastStreakDate: '2026-12-17',
      );
      await tester.pumpWidget(
        buildCard(user: restoredUser, nowOverride: now, theme: AppTheme.lightTheme),
      );
      await tester.pumpAndSettle();

      final remainingRed = tester
          .widgetList<Container>(find.descendant(
            of: find.byType(DailyGoalWeekDots),
            matching: find.byType(Container),
          ))
          .where((c) {
            final dec = c.decoration;
            return dec is BoxDecoration && dec.color == AppColors.red500;
          });
      expect(remainingRed, isEmpty);

      // Brand-new Day-1 user with 1 completed level & empty dailyXpHistory must never see red boxes.
      const dayOneUser = UserEntity(
        id: 'u_day1_after_lv1',
        email: 'd1@vowl.app',
        currentStreak: 1,
        previousStreak: 0,
        completedLevels: {'vocabulary': [1]},
        dailyXpHistory: {},
      );
      await tester.pumpWidget(
        buildCard(user: dayOneUser, nowOverride: now, theme: AppTheme.lightTheme),
      );
      await tester.pumpAndSettle();
      final dayOneRed = tester
          .widgetList<Container>(find.descendant(
            of: find.byType(DailyGoalWeekDots),
            matching: find.byType(Container),
          ))
          .where((c) {
            final dec = c.decoration;
            return dec is BoxDecoration && dec.color == AppColors.red500;
          });
      expect(dayOneRed, isEmpty);
    },
  );

  testWidgets(
    'isolates claimed Daily Bonus and green week dots when switching accounts',
    (tester) async {
      await HomeVaultState.persistClaimDate('user_A', coins: 25);
      HomeVaultState.syncLoadedClaim('user_A', isClaimed: true);

      const userB = UserEntity(
        id: 'user_B',
        email: 'b@vowl.app',
        currentStreak: 0,
        dailyXpHistory: {},
      );
      await tester.pumpWidget(
        buildCard(user: userB, nowOverride: DateTime(2026, 12, 17)),
      );
      await tester.pumpAndSettle();

      expect(find.text('0/30 XP'), findsOneWidget);
      expect(find.text('1 lesson or word to unlock'), findsOneWidget);
      expect(find.text('+25'), findsNothing);
      expect(find.text('Daily Bonus Claimed'), findsNothing);
    },
  );
}
