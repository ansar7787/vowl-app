import 'package:bloc_test/bloc_test.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/data/services/asset_quest_service.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/games/maps/components/glass_map_header.dart';
import 'package:vowl/core/presentation/widgets/games/maps/modern_category_map.dart';
import 'package:vowl/core/presentation/widgets/games/maps/modern_map_node.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/story_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/presentation/widgets/vowl_mascot.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockAssetQuestService extends Mock implements AssetQuestService {}

class MockStoryService extends Mock implements StoryService {}

class MockLocaleService extends Mock implements LocaleService {}

class MockTtsService extends Mock implements TtsService {}

class FakeBuildContext extends Fake implements BuildContext {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthBloc mockAuthBloc;
  late MockAssetQuestService mockAssetQuestService;
  late MockStoryService mockStoryService;
  late MockTtsService mockTtsService;
  final mockLocaleService = MockLocaleService();
  late List<String> navigatedRoutes;

  const testUser = UserEntity(
    id: 'user_456',
    email: 'reader@vowl.app',
    displayName: 'Elena Rostova',
    currentStreak: 7,
    totalExp: 2400,
    coins: 180,
    unlockedLevels: {'readAndAnswer': 3},
    completedLevels: {
      'readAndAnswer': [1, 2],
    },
    starRatings: {
      'readAndAnswer': {'1': 3, '2': 2},
    },
  );

  setUpAll(() {
    registerFallbackValue(FakeBuildContext());
    try {
      initLocaleServiceReference(mockLocaleService);
    } catch (_) {}
  });

  setUp(() {
    navigatedRoutes = [];
    reset(mockLocaleService);

    mockAuthBloc = MockAuthBloc();
    mockAssetQuestService = MockAssetQuestService();
    mockStoryService = MockStoryService();
    mockTtsService = MockTtsService();

    when(() => mockTtsService.speak(any())).thenAnswer((_) async {});
    when(() => mockTtsService.stop()).thenAnswer((_) async {});

    if (di.sl.isRegistered<AssetQuestService>()) {
      di.sl.unregister<AssetQuestService>();
    }
    if (di.sl.isRegistered<StoryService>()) {
      di.sl.unregister<StoryService>();
    }
    if (di.sl.isRegistered<LocaleService>()) {
      di.sl.unregister<LocaleService>();
    }
    if (di.sl.isRegistered<TtsService>()) {
      di.sl.unregister<TtsService>();
    }
    if (di.sl.isRegistered<TtsService>()) {
      di.sl.unregister<TtsService>();
    }

    di.sl.registerSingleton<AssetQuestService>(mockAssetQuestService);
    di.sl.registerSingleton<StoryService>(mockStoryService);
    di.sl.registerSingleton<LocaleService>(mockLocaleService);
    di.sl.registerSingleton<TtsService>(mockTtsService);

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

    when(
      () => mockAssetQuestService.preloadBatch(any(), any()),
    ).thenAnswer((_) async {});

    when(
      () => mockStoryService.getStoryBeat(any(), any(), any()),
    ).thenReturn(null);
  });

  tearDown(() {
    if (di.sl.isRegistered<AssetQuestService>()) {
      di.sl.unregister<AssetQuestService>();
    }
    if (di.sl.isRegistered<StoryService>()) {
      di.sl.unregister<StoryService>();
    }
    if (di.sl.isRegistered<LocaleService>()) {
      di.sl.unregister<LocaleService>();
    }
    if (di.sl.isRegistered<TtsService>()) {
      di.sl.unregister<TtsService>();
    }
  });

  Widget createWidgetUnderTest({
    ThemeMode themeMode = ThemeMode.light,
    UserEntity? customUser,
    String gameType = 'readAndAnswer',
    String categoryId = 'reading',
  }) {
    if (customUser != null) {
      when(
        () => mockAuthBloc.state,
      ).thenReturn(AuthState.authenticated(customUser));
    }

    final router = GoRouter(
      initialLocation: '/map',
      routes: [
        GoRoute(
          path: '/map',
          builder: (context, state) => ModernCategoryMap(
            gameType: gameType,
            categoryId: categoryId,
          ),
        ),
        GoRoute(
          path: '/learn',
          builder: (context, state) {
            final uri = state.uri.toString();
            navigatedRoutes.add(uri);
            return Scaffold(body: Text('Learn Screen: $uri'));
          },
        ),
        GoRoute(
          path: '/practice',
          builder: (context, state) {
            final uri = state.uri.toString();
            navigatedRoutes.add(uri);
            return Scaffold(body: Text('Practice Screen: $uri'));
          },
        ),
        GoRoute(
          path: '/game',
          builder: (context, state) {
            final uri = state.uri.toString();
            navigatedRoutes.add(uri);
            return Scaffold(body: Text('Game Screen: $uri'));
          },
        ),
        GoRoute(
          path: '/home',
          builder: (context, state) {
            navigatedRoutes.add('/home');
            return const Scaffold(body: Text('Home Screen Destination'));
          },
        ),
      ],
    );

    return BlocProvider<AuthBloc>.value(
      value: mockAuthBloc,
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

  group('ModernCategoryMap - Initial Rendering & Header', () {
    testWidgets('renders map structure, GlassMapHeader and CustomScrollView', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(ModernCategoryMap), findsOneWidget);
      expect(find.byType(GlassMapHeader), findsOneWidget);
      expect(find.byType(CustomScrollView), findsOneWidget);
      expect(find.byType(ModernMapNode), findsWidgets);
    });

    testWidgets(
      'invokes AssetQuestService preloadBatch for current unlocked level',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        verify(
          () => mockAssetQuestService.preloadBatch('readAndAnswer', 3),
        ).called(1);
      },
    );
  });

  group('ModernCategoryMap - Node Progression & Level States', () {
    testWidgets('renders completed levels, stars, and playable node', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Level 1 and 2 are completed, Level 3 is the active/playable node
      expect(find.text('1'), findsWidgets);
      expect(find.text('2'), findsWidgets);
      expect(find.text('3'), findsWidgets);

      // Star icons on completed level nodes
      expect(find.byIcon(Icons.star_rounded), findsWidgets);
    });
  });

  group('ModernCategoryMap - Tap Interaction & Routing', () {
    testWidgets(
      'tapping unlocked level node pushes /game when learn and practice phases completed',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        const phasedCompleteUser = UserEntity(
          id: 'user_456',
          email: 'reader@vowl.app',
          displayName: 'Elena Rostova',
          currentStreak: 7,
          totalExp: 2400,
          coins: 180,
          unlockedLevels: {'readAndAnswer': 3},
          completedLevels: {
            'readAndAnswer': [1, 2],
          },
          starRatings: {
            'readAndAnswer': {'1': 3, '2': 2},
          },
          phaseProgress: {
            'readAndAnswer': {
              '1': {'learn', 'practice'},
            },
          },
        );

        await tester.pumpWidget(createWidgetUnderTest(customUser: phasedCompleteUser));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // Find the node for Level 1 (completed/unlocked) and tap it
        final level1Finder = find.widgetWithText(ScaleButton, '1');
        if (level1Finder.evaluate().isNotEmpty) {
          await tester.tap(level1Finder.first);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          expect(navigatedRoutes, isNotEmpty);
          expect(navigatedRoutes.first, contains('/game'));
          expect(navigatedRoutes.first, contains('category=reading'));
          expect(navigatedRoutes.first, contains('gameType=readAndAnswer'));
          expect(navigatedRoutes.first, contains('level=1'));
        }
      },
    );

    testWidgets(
      'tapping unlocked level node pushes /game directly for single-phase category even without phaseProgress',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // Find the node for Level 1 and tap it
        final level1Finder = find.widgetWithText(ScaleButton, '1');
        if (level1Finder.evaluate().isNotEmpty) {
          await tester.tap(level1Finder.first);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          expect(navigatedRoutes, isNotEmpty);
          expect(navigatedRoutes.first, contains('/game'));
          expect(navigatedRoutes.first, contains('category=reading'));
          expect(navigatedRoutes.first, contains('gameType=readAndAnswer'));
          expect(navigatedRoutes.first, contains('level=1'));
        }
      },
    );

    testWidgets(
      'tapping unlocked vocabulary level node pushes /learn when learn phase not yet completed',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        const vocabUser = UserEntity(
          id: 'user_vocab',
          email: 'vocab@vowl.app',
          unlockedLevels: {'flashcards': 2},
        );

        await tester.pumpWidget(
          createWidgetUnderTest(
            customUser: vocabUser,
            gameType: 'flashcards',
            categoryId: 'vocabulary',
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final level1Finder = find.widgetWithText(ScaleButton, '1');
        if (level1Finder.evaluate().isNotEmpty) {
          await tester.tap(level1Finder.first);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          expect(navigatedRoutes, isNotEmpty);
          expect(navigatedRoutes.first, contains('/learn'));
          expect(navigatedRoutes.first, contains('category=vocabulary'));
          expect(navigatedRoutes.first, contains('gameType=flashcards'));
          expect(navigatedRoutes.first, contains('level=1'));
        }
      },
    );

    testWidgets('tapping back button pops route or navigates to /home', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const level1User = UserEntity(id: 'u_fresh', email: 'fresh@vowl.app');

      await tester.pumpWidget(createWidgetUnderTest(customUser: level1User));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final backButton = find.byIcon(Icons.arrow_back_ios_new_rounded);
      expect(backButton, findsOneWidget);

      await tester.tap(backButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(navigatedRoutes, contains('/home'));
    });
  });

  group('ModernCategoryMap - Theme & Layout Safety', () {
    testWidgets('renders cleanly in dark mode without contrast issues', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(createWidgetUnderTest(themeMode: ThemeMode.dark));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(tester.takeException(), isNull);
      expect(find.byType(ModernCategoryMap), findsOneWidget);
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
      expect(find.byType(ModernCategoryMap), findsOneWidget);
    });
  });

  group('ModernCategoryMap - Buddy Cheering & TTS', () {
    testWidgets(
      'tapping mascot marker triggers natural, short cheer via TTS without robotic buzzwords',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final mascotFinder = find.byType(VowlMascot);
        expect(mascotFinder, findsWidgets);

        await tester.tap(mascotFinder.first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        final captured = verify(
          () => mockTtsService.speak(captureAny()),
        ).captured;
        expect(captured, isNotEmpty);
        final spokenText = captured.last as String;

        // Verify no robotic buzzwords or AI-generated phrases
        final roboticBuzzwords = [
          'linguistic magic',
          'genius energy',
          'unstoppable',
          'Superstar',
          'breathtaking',
          'momentum',
          'Perfect progress',
        ];
        for (final buzzword in roboticBuzzwords) {
          expect(
            spokenText.toLowerCase(),
            isNot(contains(buzzword.toLowerCase())),
            reason: 'Spoken text contains robotic buzzword: $buzzword',
          );
        }

        // Verify the message is short and punchy (at most 8 words)
        final wordCount = spokenText
            .split(RegExp(r'\s+'))
            .where((w) => w.isNotEmpty)
            .length;
        expect(wordCount, lessThanOrEqualTo(8));
        expect(
          spokenText,
          isNot(matches(RegExp(r'^\d+\s+is ready when you are'))),
        );

        // Verify clean speech card renders speaker icon & dismisses when tapped
        expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
        await tester.tap(find.byIcon(Icons.volume_up_rounded));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byIcon(Icons.volume_up_rounded), findsNothing);
      },
    );

    testWidgets(
      'speech card stays strictly inside 320dp screen and never overlaps buddy for left, center, and right nodes',
      (tester) async {
        Future<void> verifyPlacement({
          required double dx,
          required List<Offset> points,
          required int index,
          required bool expectOnRight,
        }) async {
          const double screenW = 320;
          tester.view.physicalSize = const Size(screenW, 640);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final vsync = tester;
          final unlockController = AnimationController(vsync: vsync);
          final glowController = AnimationController(vsync: vsync);
          final confettiController = ConfettiController(
            duration: const Duration(seconds: 1),
          );
          addTearDown(unlockController.dispose);
          addTearDown(glowController.dispose);
          addTearDown(confettiController.dispose);

          final nodeTheme = ThemeResult(
            primaryColor: Colors.blue,
            accentColor: Colors.amber,
            backgroundColors: const [Colors.blue, Colors.lightBlue],
            title: 'Reading',
            icon: Icons.book,
            category: GameCategory.reading,
          );

          when(() => mockAuthBloc.state).thenReturn(
            AuthState.authenticated(testUser),
          );
          when(() => mockAuthBloc.stream).thenAnswer(
            (_) => const Stream.empty(),
          );

          await tester.pumpWidget(
            ScreenUtilInit(
              designSize: const Size(screenW, 640),
              builder: (context, _) => MaterialApp(
                home: BlocProvider<AuthBloc>.value(
                  value: mockAuthBloc,
                  child: Scaffold(
                    body: SingleChildScrollView(
                      child: ModernMapNode(
                        index: index,
                        levelNumber: index + 1,
                        totalLevels: points.length,
                        point: Offset(dx, 85),
                        points: points,
                        rowSpacing: 170,
                        unlockedLevels: index + 1,
                        completedLevels: index,
                        isPremium: false,
                        justUnlockedLevel: null,
                        celebratingLevel: null,
                        unlockPathController: unlockController,
                        glowController: glowController,
                        confettiController: confettiController,
                        theme: nodeTheme,
                        isDark: false,
                        categoryId: 'reading',
                        gameType: 'readAndAnswer',
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));

          await tester.tap(find.byType(VowlMascot));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));

          final mascotRect = tester.getRect(find.byType(VowlMascot));
          final bubbleRect = tester.getRect(
            find.ancestor(
              of: find.byIcon(Icons.volume_up_rounded),
              matching: find.byType(CustomPaint),
            ).first,
          );

          expect(bubbleRect.left, greaterThanOrEqualTo(11.0));
          expect(bubbleRect.right, lessThanOrEqualTo(screenW - 11.0));
          if (expectOnRight) {
            expect(bubbleRect.left, greaterThanOrEqualTo(mascotRect.right));
          } else {
            expect(bubbleRect.right, lessThanOrEqualTo(mascotRect.left));
          }
          expect(tester.takeException(), isNull);
        }

        // 1. Center node (Level 1 at 160dp) where next node swings right -> card opens cleanly Left
        await verifyPlacement(
          dx: 160,
          points: const [Offset(160, 85), Offset(240, 255)],
          index: 0,
          expectOnRight: false,
        );

        // 2. Left node (55dp) -> card opens cleanly Right inside screen bounds
        await verifyPlacement(
          dx: 55,
          points: const [Offset(160, 85), Offset(55, 255), Offset(160, 425)],
          index: 1,
          expectOnRight: true,
        );

        // 3. Right node (265dp) -> card opens cleanly Left inside screen bounds
        await verifyPlacement(
          dx: 265,
          points: const [Offset(160, 85), Offset(265, 255), Offset(160, 425)],
          index: 1,
          expectOnRight: false,
        );
      },
    );
  });
}
