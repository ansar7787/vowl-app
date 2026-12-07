import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/home/presentation/widgets/continue_learning_card.dart';

class MockHapticService extends Mock implements HapticService {}

class MockLocaleService extends Mock implements LocaleService {}

class MockSoundService extends Mock implements SoundService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockHapticService mockHapticService;
  late MockLocaleService mockLocaleService;
  late MockSoundService mockSoundService;
  late List<String> navigatedRoutes;

  setUp(() {
    VowlMotion.lowAnimationModeOverride.value = true;
    mockHapticService = MockHapticService();
    mockLocaleService = MockLocaleService();
    mockSoundService = MockSoundService();
    navigatedRoutes = [];

    when(() => mockHapticService.selection()).thenAnswer((_) async {});
    when(() => mockSoundService.playStreakFlameIgnite()).thenAnswer((_) async {});
    when(() => mockLocaleService.currentLocale).thenReturn(const Locale('en'));
    when(
      () => mockLocaleService.tr(
        any(),
        fallback: any(named: 'fallback'),
        args: any(named: 'args'),
      ),
    ).thenAnswer((inv) {
      final fallback = inv.namedArguments[#fallback] as String?;
      final args = inv.namedArguments[#args] as List<String>?;
      if (fallback != null && args != null && args.isNotEmpty) {
        var res = fallback;
        for (int i = 0; i < args.length; i++) {
          res = res.replaceAll('{$i}', args[i]);
        }
        for (final arg in args) {
          res = res.replaceFirst('{}', arg);
        }
        return res;
      }
      return fallback ?? (inv.positionalArguments.first as String);
    });

    if (di.sl.isRegistered<HapticService>()) {
      di.sl.unregister<HapticService>();
    }
    di.sl.registerSingleton<HapticService>(mockHapticService);

    if (di.sl.isRegistered<LocaleService>()) {
      di.sl.unregister<LocaleService>();
    }
    di.sl.registerSingleton<LocaleService>(mockLocaleService);
    initLocaleServiceReference(mockLocaleService);

    if (di.sl.isRegistered<SoundService>()) {
      di.sl.unregister<SoundService>();
    }
    di.sl.registerSingleton<SoundService>(mockSoundService);
  });

  tearDown(() {
    VowlMotion.lowAnimationModeOverride.value = false;
    if (di.sl.isRegistered<HapticService>()) {
      di.sl.unregister<HapticService>();
    }
    if (di.sl.isRegistered<LocaleService>()) {
      di.sl.unregister<LocaleService>();
    }
    if (di.sl.isRegistered<SoundService>()) {
      di.sl.unregister<SoundService>();
    }
  });

  Widget createSubject({
    UserEntity? user,
    bool isShimmer = false,
    ThemeMode themeMode = ThemeMode.dark,
    bool useMidnight = false,
    double width = 393,
    double height = 852,
    TextDirection textDirection = TextDirection.ltr,
  }) {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Directionality(
            textDirection: textDirection,
            child: Scaffold(
              body: isShimmer || user == null
                  ? const ContinueLearningCard.shimmer()
                  : ContinueLearningCard(user: user),
            ),
          ),
        ),
        GoRoute(
          path: AppRouter.categoryGamesRoute,
          builder: (context, state) {
            final cat = state.uri.queryParameters['category'] ?? '';
            navigatedRoutes.add(
              '${AppRouter.categoryGamesRoute}?category=$cat',
            );
            return Scaffold(body: Text('Category: $cat'));
          },
        ),
        GoRoute(
          path: AppRouter.levelsRoute,
          builder: (context, state) {
            final cat = state.uri.queryParameters['category'] ?? '';
            final gameType = state.uri.queryParameters['gameType'] ?? '';
            navigatedRoutes.add(
              '${AppRouter.levelsRoute}?category=$cat&gameType=$gameType',
            );
            return Scaffold(body: Text('Levels: $cat/$gameType'));
          },
        ),
      ],
    );

    return ScreenUtilInit(
      designSize: Size(width, height),
      builder: (context, _) => MaterialApp.router(
        routerConfig: router,
        themeMode: useMidnight ? ThemeMode.dark : themeMode,
        theme: AppTheme.lightTheme,
        darkTheme: useMidnight ? AppTheme.midnightTheme : AppTheme.darkTheme,
      ),
    );
  }

  UserEntity buildUser({
    Map<String, List<int>> completedLevels = const {
      'flashcards': [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14],
    },
    List<Map<String, dynamic>> recentActivities = const [
      {'type': 'quest', 'gameType': 'flashcards'},
    ],
  }) {
    return UserEntity(
      id: 'user_123',
      email: 'test@vowl.app',
      displayName: 'Muhammed Ansar',
      completedLevels: completedLevels,
      recentActivities: recentActivities,
    );
  }

  testWidgets(
    'renders ContinueLearningCard with specific game title, level chip, milestone progress, and Resume CTA',
    (tester) async {
      final user = buildUser();
      await tester.pumpWidget(createSubject(user: user));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(ContinueLearningCard), findsOneWidget);
      expect(find.text('Vocabulary'), findsOneWidget);
      expect(find.text('Flashcards'), findsOneWidget);
      expect(find.text('Lv.15'), findsOneWidget);
      expect(find.text('14 / 20'), findsOneWidget);
      expect(find.text('6 levels to reach next goal'), findsOneWidget);
      expect(find.text('Resume'), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    },
  );

  testWidgets('renders new learner state when totalLevelsCompleted is 0', (
    tester,
  ) async {
    final newUser = buildUser(completedLevels: {}, recentActivities: []);

    await tester.pumpWidget(createSubject(user: newUser));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Start Your Journey'), findsOneWidget);
    expect(find.text('New Journey'), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);
    expect(find.text('First step in Vocabulary'), findsOneWidget);

    await tester.tap(find.byType(ContinueLearningCard));
    await tester.pumpAndSettle();

    expect(
      navigatedRoutes.single,
      '${AppRouter.categoryGamesRoute}?category=vocabulary',
    );
  });

  testWidgets(
    'tapping card with active subtype triggers selection haptics and directly resumes level map',
    (tester) async {
      final user = buildUser();
      await tester.pumpWidget(createSubject(user: user));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      await tester.tap(find.byType(ContinueLearningCard));
      await tester.pumpAndSettle();

      verify(() => mockHapticService.selection()).called(1);
      verifyNever(() => mockSoundService.playStreakFlameIgnite());
      expect(navigatedRoutes.length, 1);
      expect(
        navigatedRoutes.first,
        '${AppRouter.levelsRoute}?category=vocabulary&gameType=flashcards',
      );
    },
  );

  testWidgets(
    'skips mastered recent subtype and falls back to next unmastered category/game',
    (tester) async {
      final masteredLevels = List<int>.generate(200, (i) => i + 1);
      final user = buildUser(
        completedLevels: {
          'flashcards': masteredLevels,
          'audioFillBlanks': [1, 2],
        },
        recentActivities: const [
          {'type': 'quest', 'gameType': 'flashcards'},
        ],
      );

      await tester.pumpWidget(createSubject(user: user));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Listening'), findsOneWidget);
      expect(find.text('Audio Fill Blanks'), findsOneWidget);
      expect(find.text('Lv.3'), findsOneWidget);
      expect(find.text('2 / 10'), findsOneWidget);
    },
  );

  testWidgets(
    'renders shared ContinueLearningCardSkeleton when isShimmer is true',
    (tester) async {
      await tester.pumpWidget(createSubject(isShimmer: true));
      await tester.pump();

      expect(find.byType(ContinueLearningCard), findsOneWidget);
      expect(find.byType(ContinueLearningCardSkeleton), findsOneWidget);
      expect(find.text('Continue Learning'), findsNothing);
    },
  );

  testWidgets(
    'renders cleanly on small screen 320dp without RenderFlex overflow',
    (tester) async {
      final user = buildUser();
      await tester.pumpWidget(
        createSubject(user: user, width: 320, height: 568),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(tester.takeException(), isNull);
      expect(find.byType(ContinueLearningCard), findsOneWidget);
    },
  );

  testWidgets('renders cleanly in Light and Midnight theme modes', (
    tester,
  ) async {
    final user = buildUser();
    await tester.pumpWidget(
      createSubject(user: user, themeMode: ThemeMode.light),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(createSubject(user: user, useMidnight: true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
    expect(find.byType(ContinueLearningCard), findsOneWidget);
  });

  testWidgets(
    'uses CategoryColors.onEliteMastery foreground color on Elite Mastery CTA',
    (tester) async {
      final user = buildUser(
        completedLevels: const {
          'storyBuilder': [1, 2, 3],
        },
        recentActivities: const [
          {'type': 'quest', 'gameType': 'storyBuilder'},
        ],
      );

      await tester.pumpWidget(
        createSubject(user: user, themeMode: ThemeMode.light),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      final ctaText = tester.widget<Text>(find.text('Resume'));
      expect(ctaText.style?.color, CategoryColors.onEliteMastery);
    },
  );

  testWidgets(
    'displays urgent habit spotlight and plays streak flame sound on tap when streak is pending today',
    (tester) async {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final yesterdayKey =
          '${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';
      final user = UserEntity(
        id: 'user_streak',
        email: 'streak@vowl.app',
        currentStreak: 5,
        dailyXpHistory: {yesterdayKey: 50},
        completedLevels: const {
          'flashcards': [1, 2, 3],
        },
      );

      await tester.pumpWidget(createSubject(user: user));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Daily Goal'), findsOneWidget);
      expect(find.text('Secure'), findsOneWidget);
      expect(find.byIcon(Icons.local_fire_department_rounded), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
      expect(find.textContaining('protect your 5d streak'), findsOneWidget);

      await tester.tap(find.byType(ContinueLearningCard));
      await tester.pumpAndSettle();

      verify(() => mockSoundService.playStreakFlameIgnite()).called(1);
    },
  );

  testWidgets(
    'displays secured habit badge and omits streak flame sound when streak is completed today',
    (tester) async {
      final now = DateTime.now();
      final todayKey =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final user = UserEntity(
        id: 'user_secured',
        email: 'secured@vowl.app',
        currentStreak: 6,
        dailyXpHistory: {todayKey: 100},
        completedLevels: const {
          'flashcards': [1, 2, 3, 4],
        },
      );

      await tester.pumpWidget(createSubject(user: user));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Streak Secured'), findsOneWidget);
      expect(find.text('Resume'), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);

      await tester.tap(find.byType(ContinueLearningCard));
      await tester.pumpAndSettle();

      verifyNever(() => mockSoundService.playStreakFlameIgnite());
    },
  );

  testWidgets(
    'milestone bar width stays proportional to displayed fraction at milestone boundaries',
    (tester) async {
      final user = buildUser(
        completedLevels: {
          'flashcards': List<int>.generate(10, (i) => i + 1),
        },
        recentActivities: const [
          {'type': 'quest', 'gameType': 'flashcards'},
        ],
      );

      await tester.pumpWidget(createSubject(user: user));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('10 / 20'), findsOneWidget);
      final bar = tester.widget<FractionallySizedBox>(
        find.byType(FractionallySizedBox),
      );
      expect(bar.widthFactor, closeTo(0.5, 0.001));
    },
  );

  testWidgets('renders empty progress track when 0 levels are completed', (
    tester,
  ) async {
    final newUser = buildUser(completedLevels: {}, recentActivities: []);

    await tester.pumpWidget(createSubject(user: newUser));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('0 / 10'), findsOneWidget);
    expect(find.byType(FractionallySizedBox), findsNothing);
  });

  testWidgets(
    'handles long game title and 1.3x text scaling on 320dp screen without overflow',
    (tester) async {
      final user = buildUser(
        completedLevels: const {
          'directIndirectSpeech': [1, 2, 3, 4],
        },
        recentActivities: const [
          {'type': 'quest', 'gameType': 'directIndirectSpeech'},
        ],
      );

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: createSubject(user: user, width: 320, height: 568),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(tester.takeException(), isNull);
      expect(find.text('Direct/Indirect Speech'), findsOneWidget);
      expect(find.text('Lv.5'), findsOneWidget);
    },
  );

  testWidgets(
    'picks lowest missing level when highest level is completed out of order',
    (tester) async {
      final user = buildUser(
        completedLevels: const {
          'flashcards': [200],
        },
        recentActivities: const [
          {'type': 'quest', 'gameType': 'flashcards'},
        ],
      );

      await tester.pumpWidget(createSubject(user: user));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Flashcards'), findsOneWidget);
      expect(find.text('Lv.1'), findsOneWidget);
      expect(find.text('1 / 10'), findsOneWidget);
    },
  );

  testWidgets(
    'matches recentActivities gameType case-insensitively and renders cleanly in RTL',
    (tester) async {
      final user = buildUser(
        completedLevels: const {
          'academicWord': [1, 2],
        },
        recentActivities: const [
          {'type': 'quest', 'gameType': 'academicword'},
        ],
      );

      await tester.pumpWidget(
        createSubject(user: user, textDirection: TextDirection.rtl),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(tester.takeException(), isNull);
      expect(find.text('Academic Word'), findsOneWidget);
      expect(find.text('Lv.3'), findsOneWidget);
      final watermarkAlign = tester.widget<Align>(
        find.descendant(
          of: find.byType(ContinueLearningCard),
          matching: find.byType(Align),
        ),
      );
      expect(watermarkAlign.alignment, const Alignment(-1.0, -0.12));
      final progressBar = tester.widget<FractionallySizedBox>(
        find.descendant(
          of: find.byType(ContinueLearningCard),
          matching: find.byType(FractionallySizedBox),
        ),
      );
      expect(progressBar.alignment, AlignmentDirectional.centerStart);
      final flippedTransforms = tester
          .widgetList<Transform>(
            find.descendant(
              of: find.byType(ContinueLearningCard),
              matching: find.byType(Transform),
            ),
          )
          .where((t) => t.transform.storage[0] == -1.0);
      expect(flippedTransforms, isNotEmpty);
    },
  );
}
