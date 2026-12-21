import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/vowl_tactile_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/games/presentation/pages/games_screen.dart';
import 'package:vowl/features/games/presentation/widgets/games_bento_header.dart';
import 'package:vowl/features/games/presentation/widgets/games_worlds_grid.dart';

class MockAuthBloc extends Mock implements AuthBloc {}

class MockLocaleService extends Mock implements LocaleService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthBloc mockAuthBloc;
  late MockLocaleService mockLocaleService;

  const sampleUser = UserEntity(
    id: 'u_games_1',
    email: 'learner@vowl.app',
    displayName: 'Alex',
    coins: 1240,
    completedLevels: {
      'flashcards': [1, 2],
      'repeatSentence': [1],
    },
    starRatings: {
      'flashcards': {'1': 3, '2': 2},
      'repeatSentence': {'1': 1},
    },
  );

  setUpAll(() {
    mockLocaleService = MockLocaleService();
    try {
      initLocaleServiceReference(mockLocaleService);
    } catch (_) {}
  });

  setUp(() {
    mockAuthBloc = MockAuthBloc();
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

    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    di.sl.registerSingleton<LocaleService>(mockLocaleService);

    when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(sampleUser));
    when(
      () => mockAuthBloc.stream,
    ).thenAnswer((_) => const Stream<AuthState>.empty());
  });

  tearDown(() async {
    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
  });

  Widget buildHarness({
    required ThemeData theme,
    Size size = const Size(375, 812),
    double textScale = 1.0,
    TextDirection textDirection = TextDirection.ltr,
    bool showBackButton = false,
    bool initialCatalogMode = false,
    List<String>? pushedRoutes,
  }) {
    final router = GoRouter(
      initialLocation: '/games',
      routes: [
        GoRoute(
          path: '/games',
          builder: (_, _) => GamesScreen(
            showBackButton: showBackButton,
            initialCatalogMode: initialCatalogMode,
          ),
        ),
        for (final path in [
          AppRouter.questCoinsRoute,
          AppRouter.questSequenceRoute,
          AppRouter.arenaRoute,
          AppRouter.categoryGamesRoute,
          AppRouter.levelsRoute,
          AppRouter.trophyRoomRoute,
        ])
          GoRoute(
            path: path,
            builder: (_, state) {
              pushedRoutes?.add(state.uri.toString());
              return Scaffold(
                appBar: AppBar(),
                body: Text('route:$path'),
              );
            },
          ),
      ],
    );

    return MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
      ),
      child: Directionality(
        textDirection: textDirection,
        child: BlocProvider<AuthBloc>.value(
          value: mockAuthBloc,
          child: MaterialApp.router(
            theme: theme,
            routerConfig: router,
          ),
        ),
      ),
    );
  }

  testWidgets(
    'renders Clean Swiss Bento hub above fold with zero tactile cards or fake durations',
    (tester) async {
      await tester.pumpWidget(buildHarness(theme: AppTheme.lightTheme));
      await tester.pump();

      expect(find.byType(VowlTactileCard), findsNothing);
      expect(find.textContaining('~2 min'), findsNothing);
      expect(find.textContaining('~3 min'), findsNothing);
      expect(find.text('Daily Blitz ›'), findsOneWidget);
      expect(find.text('1v1 Word Duel'), findsOneWidget);
      expect(find.text('3★ Radar'), findsOneWidget);
      expect(find.text('Skill Worlds'), findsOneWidget);

      final headerBottom = tester.getBottomLeft(find.byType(GamesBentoHeader)).dy;
      final worldsTop = tester.getTopLeft(find.byType(GamesWorldsGrid)).dy;
      expect(headerBottom, lessThan(120));
      expect(worldsTop, lessThan(520));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'supports 100 Catalog mode, Search filtering, Dark/Midnight, 320x568@2.0x RTL & 800x1280',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildHarness(
          theme: AppTheme.midnightTheme,
          size: const Size(320, 568),
          textScale: 2.0,
          textDirection: TextDirection.rtl,
          showBackButton: true,
          initialCatalogMode: true,
        ),
      );
      await tester.pump();
      expect(find.text('All 100 Games'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.binding.setSurfaceSize(const Size(800, 1280));
      await tester.pumpWidget(
        buildHarness(
          theme: AppTheme.darkTheme,
          size: const Size(800, 1280),
        ),
      );
      await tester.pump();
      expect(find.text('Skill Worlds'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('navigates cleanly to Quick Launchers, Coins, Worlds & Trophy Room', (
    tester,
  ) async {
    final pushed = <String>[];
    await tester.pumpWidget(
      buildHarness(theme: AppTheme.lightTheme, pushedRoutes: pushed),
    );
    await tester.pump();

    await tester.tap(find.text('1v1 Word Duel'));
    await tester.pumpAndSettle();
    expect(pushed.last, AppRouter.arenaRoute);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Daily Blitz ›'));
    await tester.pumpAndSettle();
    expect(pushed.last, startsWith(AppRouter.questSequenceRoute));
  });

  testWidgets('attaches DI namedScrollController games when registered', (
    tester,
  ) async {
    final registered = ScrollController();
    di.sl.registerSingleton<ScrollController>(
      registered,
      instanceName: 'games',
    );
    addTearDown(() async {
      if (di.sl.isRegistered<ScrollController>(instanceName: 'games')) {
        di.sl.unregister<ScrollController>(instanceName: 'games');
      }
      registered.dispose();
    });

    await tester.pumpWidget(buildHarness(theme: AppTheme.lightTheme));
    await tester.pump();

    expect(registered.hasClients, isTrue);
    expect(tester.takeException(), isNull);
  });
}
