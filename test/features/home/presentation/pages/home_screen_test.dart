import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_tactile_card.dart';
import 'package:vowl/core/theme/app_color_tokens.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/progression_bloc.dart';
import 'package:vowl/features/daily_words/data/services/daily_words_service.dart';
import 'package:vowl/features/daily_words/domain/entities/daily_word.dart';
import 'package:vowl/features/home/presentation/pages/home_screen.dart';
import 'package:vowl/features/home/presentation/utils/home_vault_state.dart';
import 'package:vowl/features/home/presentation/widgets/home_daily_goal_card.dart';
import 'package:vowl/features/home/presentation/widgets/home_dashboard_scroll_view.dart';
import 'package:vowl/features/home/presentation/widgets/home_hero_header.dart';
import 'package:vowl/features/home/presentation/widgets/home_hero_lesson_card.dart';
import 'package:vowl/features/home/presentation/widgets/home_kpi_strip.dart';
import 'package:vowl/features/home/presentation/widgets/home_load_error_view.dart';
import 'package:vowl/features/home/presentation/widgets/home_power_word_card.dart';
import 'package:vowl/features/home/presentation/widgets/home_quick_practice_strip.dart';
import 'package:vowl/features/leaderboard/domain/repositories/leaderboard_repository.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockEconomyBloc extends MockBloc<EconomyEvent, EconomyState>
    implements EconomyBloc {}

class MockProgressionBloc extends MockBloc<ProgressionEvent, ProgressionState>
    implements ProgressionBloc {}

class MockLeaderboardRepository extends Mock implements LeaderboardRepository {}

class MockNetworkInfo extends Mock implements NetworkInfo {}

class MockDailyWordsService extends Mock implements DailyWordsService {}

class MockTtsService extends Mock implements TtsService {}

class MockHapticService extends Mock implements HapticService {}

class MockSoundService extends Mock implements SoundService {}

class MockLocaleService extends Mock implements LocaleService {}

class _FakeAuthEvent extends Fake implements AuthEvent {}

class _FakeEconomyEvent extends Fake implements EconomyEvent {}

class _FakeProgressionEvent extends Fake implements ProgressionEvent {}

class _FakeDailyWord extends Fake implements DailyWord {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthBloc mockAuthBloc;
  late MockEconomyBloc mockEconomyBloc;
  late MockProgressionBloc mockProgressionBloc;
  late MockLeaderboardRepository mockLeaderboardRepo;
  late MockNetworkInfo mockNetworkInfo;
  late MockDailyWordsService mockDailyWords;
  late MockTtsService mockTts;
  late MockHapticService mockHaptic;
  late MockSoundService mockSound;
  late MockLocaleService mockLocale;
  late ScrollController homeScrollController;

  const sampleWords = DailyWordSet(
    day: 1,
    theme: 'Core',
    words: [
      DailyWord(
        id: 'w1',
        word: 'lucid',
        phonetic: '/ˈluː.sɪd/',
        partOfSpeech: 'adjective',
        definition: 'Expressed clearly; easy to understand.',
        example: 'She gave a lucid explanation.',
        difficulty: 2,
        frequencyRank: 300,
      ),
      DailyWord(
        id: 'w2',
        word: 'candid',
        phonetic: '/ˈkæn.dɪd/',
        partOfSpeech: 'adjective',
        definition: 'Truthful and straightforward.',
        example: 'He was candid about the challenge.',
        difficulty: 2,
        frequencyRank: 400,
      ),
      DailyWord(
        id: 'w3',
        word: 'agile',
        phonetic: '/ˈædʒ.aɪl/',
        partOfSpeech: 'adjective',
        definition: 'Able to move quickly and easily.',
        example: 'An agile thinker solves problems fast.',
        difficulty: 2,
        frequencyRank: 450,
      ),
    ],
  );

  final activeUser = UserEntity(
    id: 'u_home_1',
    email: 'learner@vowl.app',
    displayName: 'Aria',
    currentStreak: 5,
    streakFreezes: 1,
    coins: 450,
    totalExp: 1120,
    completedLevels: const {
      'wordQuiz': [1, 2],
    },
    categoryStats: const {'vocabulary': 70, 'grammar': 35},
    dailyXpHistory: const {'2026-12-19': 15},
    lastDailyRewardDate: DateTime(2026, 12, 18),
  );

  setUpAll(() {
    registerFallbackValue(_FakeAuthEvent());
    registerFallbackValue(_FakeEconomyEvent());
    registerFallbackValue(_FakeProgressionEvent());
    registerFallbackValue(_FakeDailyWord());
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    VowlMotion.lowAnimationModeOverride.value = true;
    HomeVaultState.reset();

    mockAuthBloc = MockAuthBloc();
    mockEconomyBloc = MockEconomyBloc();
    mockProgressionBloc = MockProgressionBloc();
    mockLeaderboardRepo = MockLeaderboardRepository();
    mockNetworkInfo = MockNetworkInfo();
    mockDailyWords = MockDailyWordsService();
    mockTts = MockTtsService();
    mockHaptic = MockHapticService();
    mockSound = MockSoundService();
    mockLocale = MockLocaleService();
    homeScrollController = ScrollController();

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

    when(() => mockEconomyBloc.state).thenReturn(const EconomyState());
    when(() => mockProgressionBloc.state).thenReturn(const ProgressionState());
    when(() => mockNetworkInfo.isCurrentlyOffline).thenReturn(false);
    when(() => mockNetworkInfo.currentStatus).thenReturn(AppNetworkStatus.online);
    when(
      () => mockNetworkInfo.onStatusChange,
    ).thenAnswer((_) => const Stream<AppNetworkStatus>.empty());
    when(() => mockNetworkInfo.isConnected).thenAnswer((_) async => true);
    when(() => mockNetworkInfo.hasRealConnection).thenAnswer((_) async => true);
    when(
      () => mockLeaderboardRepo.getTopUsers(limit: any(named: 'limit')),
    ).thenAnswer(
      (_) async => Right(
        LeaderboardResult(
          users: [
            const UserEntity(
              id: 'u_top',
              email: 'top@vowl.app',
              displayName: 'Top',
              totalExp: 2000,
              cachedWeeklyExp: 400,
            ),
            activeUser,
          ],
          lastUpdated: DateTime(2026, 12, 19),
        ),
      ),
    );

    when(() => mockDailyWords.isInitialized).thenReturn(true);
    when(() => mockDailyWords.currentDay).thenReturn(1);
    when(() => mockDailyWords.completedDay).thenReturn(0);
    when(
      () => mockDailyWords.init(
        userId: any(named: 'userId'),
        skillTier: any(named: 'skillTier'),
        totalLevelsCompleted: any(named: 'totalLevelsCompleted'),
      ),
    ).thenAnswer((_) async {});
    when(() => mockDailyWords.completeDailySession()).thenAnswer((_) async {});
    when(() => mockDailyWords.todaysWords).thenReturn(sampleWords);
    when(() => mockDailyWords.isTodayCompleted).thenReturn(false);
    when(() => mockDailyWords.unlockedWordLimitToday).thenReturn(5);
    when(() => mockDailyWords.wordBankSize).thenReturn(0);
    when(() => mockDailyWords.wordsForReview).thenReturn(const []);
    when(() => mockDailyWords.isWordLearnedToday(any())).thenReturn(false);
    when(() => mockDailyWords.isWordLearned(any())).thenReturn(false);
    when(
      () => mockDailyWords.loadTodaysWords(isPremium: any(named: 'isPremium')),
    ).thenAnswer((_) async => sampleWords);
    when(
      () => mockDailyWords.markWordLearned(any(), mastered: any(named: 'mastered')),
    ).thenAnswer((_) async {});

    when(() => mockTts.speak(any())).thenAnswer((_) async {});
    when(() => mockTts.speakComparison(any())).thenAnswer((_) async {});
    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.light()).thenAnswer((_) async {});
    when(() => mockHaptic.warning()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockSound.playSoftWrong()).thenAnswer((_) async {});
    when(
      () => mockSound.playCorrect(comboStep: any(named: 'comboStep')),
    ).thenAnswer((_) async {});
    when(() => mockSound.playMascotInteraction()).thenAnswer((_) async {});
    when(
      () => mockSound.playCoinTally(count: any(named: 'count')),
    ).thenAnswer((_) async {});

    for (final unregister in [
      () {
        if (di.sl.isRegistered<LeaderboardRepository>()) {
          di.sl.unregister<LeaderboardRepository>();
        }
      },
      () {
        if (di.sl.isRegistered<NetworkInfo>()) {
          di.sl.unregister<NetworkInfo>();
        }
      },
      () {
        if (di.sl.isRegistered<DailyWordsService>()) {
          di.sl.unregister<DailyWordsService>();
        }
      },
      () {
        if (di.sl.isRegistered<TtsService>()) di.sl.unregister<TtsService>();
      },
      () {
        if (di.sl.isRegistered<HapticService>()) {
          di.sl.unregister<HapticService>();
        }
      },
      () {
        if (di.sl.isRegistered<SoundService>()) di.sl.unregister<SoundService>();
      },
      () {
        if (di.sl.isRegistered<LocaleService>()) {
          di.sl.unregister<LocaleService>();
        }
      },
      () {
        if (di.sl.isRegistered<ScrollController>(instanceName: 'home')) {
          di.sl.unregister<ScrollController>(instanceName: 'home');
        }
      },
    ]) {
      unregister();
    }

    di.sl.registerSingleton<LeaderboardRepository>(mockLeaderboardRepo);
    di.sl.registerSingleton<NetworkInfo>(mockNetworkInfo);
    di.sl.registerSingleton<DailyWordsService>(mockDailyWords);
    di.sl.registerSingleton<TtsService>(mockTts);
    di.sl.registerSingleton<HapticService>(mockHaptic);
    di.sl.registerSingleton<SoundService>(mockSound);
    di.sl.registerSingleton<LocaleService>(mockLocale);
    di.sl.registerSingleton<ScrollController>(
      homeScrollController,
      instanceName: 'home',
    );
  });

  tearDown(() {
    HomeVaultState.reset();
    VowlMotion.lowAnimationModeOverride.value = false;
    homeScrollController.dispose();
    for (final unregister in [
      () {
        if (di.sl.isRegistered<LeaderboardRepository>()) {
          di.sl.unregister<LeaderboardRepository>();
        }
      },
      () {
        if (di.sl.isRegistered<NetworkInfo>()) di.sl.unregister<NetworkInfo>();
      },
      () {
        if (di.sl.isRegistered<DailyWordsService>()) {
          di.sl.unregister<DailyWordsService>();
        }
      },
      () {
        if (di.sl.isRegistered<TtsService>()) di.sl.unregister<TtsService>();
      },
      () {
        if (di.sl.isRegistered<HapticService>()) {
          di.sl.unregister<HapticService>();
        }
      },
      () {
        if (di.sl.isRegistered<SoundService>()) di.sl.unregister<SoundService>();
      },
      () {
        if (di.sl.isRegistered<LocaleService>()) {
          di.sl.unregister<LocaleService>();
        }
      },
      () {
        if (di.sl.isRegistered<ScrollController>(instanceName: 'home')) {
          di.sl.unregister<ScrollController>(instanceName: 'home');
        }
      },
    ]) {
      unregister();
    }
  });

  Future<void> pumpHome(
    WidgetTester tester, {
    required AuthState authState,
    ThemeData? theme,
    Size size = const Size(375, 812),
    double textScale = 1.0,
    TextDirection direction = TextDirection.ltr,
  }) async {
    tester.view.physicalSize = Size(
      size.width * tester.view.devicePixelRatio,
      size.height * tester.view.devicePixelRatio,
    );
    addTearDown(() => tester.view.resetPhysicalSize());

    when(() => mockAuthBloc.state).thenReturn(authState);
    final router = GoRouter(
      initialLocation: AppRouter.homeRoute,
      routes: [
        GoRoute(
          path: AppRouter.homeRoute,
          builder: (_, _) => const HomeScreen(),
        ),
      ],
    );

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: mockAuthBloc),
          BlocProvider<EconomyBloc>.value(value: mockEconomyBloc),
          BlocProvider<ProgressionBloc>.value(value: mockProgressionBloc),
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
      ),
    );
  }

  testWidgets('renders HomeShimmerLoading when AuthStatus is unknown', (
    tester,
  ) async {
    await pumpHome(tester, authState: const AuthState.unknown());
    await tester.pump();
    expect(find.byType(HomeShimmerLoading), findsOneWidget);
    expect(find.byType(HomeHeroLessonSkeleton), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('renders HomeLoadErrorView for unauthenticated state and retries reload', (
    tester,
  ) async {
    await pumpHome(tester, authState: const AuthState.unauthenticated());
    await tester.pumpAndSettle();

    expect(find.byType(HomeLoadErrorView), findsOneWidget);
    expect(
      find.text('Session unavailable. Please reload or sign in again.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Try Again'));
    verify(() => mockAuthBloc.add(const AuthReloadUser())).called(1);
  });

  testWidgets(
    'renders HomeLoadErrorView for unknown error message and retries reload',
    (tester) async {
      await pumpHome(
        tester,
        authState: const AuthState.unknown().copyWith(
          message: () => 'timeout',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HomeLoadErrorView), findsOneWidget);
      await tester.tap(find.text('Try Again'));
      verify(() => mockAuthBloc.add(const AuthReloadUser())).called(1);
    },
  );

  testWidgets(
    'renders 5-zone Home V3 tree on #FFFFFF canvas within 2.15x scroll and equal KPI cell heights',
    (tester) async {
      await pumpHome(
        tester,
        authState: AuthState.authenticated(activeUser),
        theme: AppTheme.lightTheme,
        size: const Size(375, 812),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      expect(find.byType(HomeDashboardScrollView), findsOneWidget);
      expect(find.byType(HomeHeroHeader), findsOneWidget);
      expect(find.byType(HomeHeroLessonCard), findsOneWidget);
      expect(find.byType(HomeDailyGoalCard), findsOneWidget);
      expect(find.byType(HomeKpiStrip), findsOneWidget);

      expect(homeScrollController.hasClients, isTrue);
      expect(homeScrollController.position.maxScrollExtent, greaterThan(450.0));
      expect(homeScrollController.position.maxScrollExtent, lessThan(935.0));

      final kpiCards = find.descendant(
        of: find.descendant(
          of: find.byType(HomeKpiStrip),
          matching: find.byType(IntrinsicHeight),
        ),
        matching: find.byType(VowlBentoCard),
      );
      expect(kpiCards, findsNWidgets(2));
      final leftRect = tester.getRect(kpiCards.first);
      final rightRect = tester.getRect(kpiCards.last);
      expect((leftRect.height - rightRect.height).abs(), lessThan(2.0));
      expect(
        tester.widget<VowlBentoCard>(kpiCards.first).backgroundColor,
        tester.widget<VowlBentoCard>(kpiCards.last).backgroundColor,
      );

      homeScrollController.jumpTo(320.0);
      await tester.pumpAndSettle();
      expect(find.byType(HomePowerWordCard), findsOneWidget);

      homeScrollController.jumpTo(homeScrollController.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(find.byType(HomeQuickPracticeStrip), findsOneWidget);
      homeScrollController.jumpTo(0.0);
      await tester.pumpAndSettle();

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, AppColors.canvasLight);

      final scrollSubtree = find.byType(HomeDashboardScrollView);
      expect(
        find.descendant(of: scrollSubtree, matching: find.byType(VowlTactileCard)),
        findsNothing,
      );
      expect(
        find.descendant(
          of: scrollSubtree,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsNothing,
      );
      expect(
        find.descendant(of: scrollSubtree, matching: find.byType(BackdropFilter)),
        findsNothing,
      );
      for (final container in tester.widgetList<Container>(
        find.descendant(of: scrollSubtree, matching: find.byType(Container)),
      )) {
        final deco = container.decoration;
        if (deco is BoxDecoration) {
          expect(deco.gradient, isNull);
        }
      }
      for (final text in tester.widgetList<Text>(
        find.descendant(of: scrollSubtree, matching: find.byType(Text)),
      )) {
        expect(text.overflow, isNot(TextOverflow.ellipsis));
      }
      for (final box in tester.widgetList<FittedBox>(
        find.descendant(of: scrollSubtree, matching: find.byType(FittedBox)),
      )) {
        expect(
          find.descendant(of: find.byWidget(box), matching: find.byType(Text)),
          findsNothing,
        );
      }
    },
  );

  testWidgets(
    'verifies Dark #111318 and Midnight #000000 canvases and overflow-free de/ta/ar RTL stress layouts',
    (tester) async {
      final matrix = [
        (
          theme: AppTheme.darkTheme,
          canvas: AppColors.canvasDark,
          size: const Size(320, 568),
          scale: 2.0,
          dir: TextDirection.ltr,
          word: 'Verlängerung',
        ),
        (
          theme: AppTheme.darkTheme,
          canvas: AppColors.canvasDark,
          size: const Size(320, 568),
          scale: 2.0,
          dir: TextDirection.ltr,
          word: 'பயிற்சி',
        ),
        (
          theme: AppTheme.darkTheme,
          canvas: AppColors.canvasDark,
          size: const Size(800, 1280),
          scale: 1.5,
          dir: TextDirection.ltr,
          word: 'Aria',
        ),
        (
          theme: AppTheme.midnightTheme,
          canvas: AppColors.midnightBase,
          size: const Size(375, 812),
          scale: 2.0,
          dir: TextDirection.rtl,
          word: 'المراجعة السريعة',
        ),
      ];

      for (final spec in matrix) {
        final user = activeUser.copyWith(displayName: spec.word);
        await pumpHome(
          tester,
          authState: AuthState.authenticated(user),
          theme: spec.theme,
          size: spec.size,
          textScale: spec.scale,
          direction: spec.dir,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
        expect(scaffold.backgroundColor, spec.canvas);
        for (final text in tester.widgetList<Text>(find.byType(Text))) {
          expect(text.overflow, isNot(TextOverflow.ellipsis));
        }
      }
    },
  );

  testWidgets(
    'locks left/right edges at 16dp and delivers 1.50x-2.15x scroll on 412x915 baseline phone',
    (tester) async {
      const plainUser = UserEntity(
        id: 'u_plain_412',
        email: 'plain@vowl.app',
        displayName: 'Muhammad Ibrahim',
        currentStreak: 2,
        coins: 120,
      );

      await pumpHome(
        tester,
        authState: AuthState.authenticated(plainUser),
        theme: AppTheme.lightTheme,
        size: const Size(412, 915),
      );
      await tester.pumpAndSettle();

      final headerRect = tester.getRect(find.byType(HomeHeroHeader));
      final heroRect = tester.getRect(find.byType(HomeHeroLessonCard));
      final goalRect = tester.getRect(find.byType(HomeDailyGoalCard));
      final kpiRect = tester.getRect(find.byType(HomeKpiStrip));
      final powerRect = tester.getRect(find.byType(HomePowerWordCard));

      for (final rect in [heroRect, goalRect, kpiRect, powerRect]) {
        expect((rect.left - headerRect.left).abs(), lessThan(0.5));
        expect((rect.right - headerRect.right).abs(), lessThan(0.5));
      }

      final totalScreens =
          (915.0 + homeScrollController.position.maxScrollExtent) / 915.0;
      expect(totalScreens, greaterThanOrEqualTo(1.50));
      expect(totalScreens, lessThanOrEqualTo(2.15));

      // Sticky header stays pinned on standard viewports and activates 1px border on scroll.
      final headerTopAtRest = tester.getRect(find.byType(HomeHeroHeader)).top;
      final restBar = tester.widget<Container>(
        find.byKey(const Key('home_sticky_header_bar')),
      );
      expect(
        ((restBar.decoration! as BoxDecoration).border! as Border).bottom.color,
        Colors.transparent,
      );

      homeScrollController.jumpTo(180.0);
      await tester.pumpAndSettle();
      expect(
        (tester.getRect(find.byType(HomeHeroHeader)).top - headerTopAtRest).abs(),
        lessThan(0.5),
      );
      final scrolledBar = tester.widget<Container>(
        find.byKey(const Key('home_sticky_header_bar')),
      );
      expect(
        ((scrolledBar.decoration! as BoxDecoration).border! as Border)
            .bottom
            .color,
        AppColorTokens.light.border,
      );
    },
  );
}
