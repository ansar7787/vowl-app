import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/vowl_tactile_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/profile/presentation/pages/progress_dashboard_screen.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockLocaleService extends Mock implements LocaleService {}

class MockHapticService extends Mock implements HapticService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthBloc mockAuthBloc;
  late MockLocaleService mockLocale;
  late MockHapticService mockHaptic;
  late List<String> pushedRoutes;

  setUpAll(() {
    registerFallbackValue(const AuthRefreshUser());
  });

  setUp(() {
    pushedRoutes = [];
    mockAuthBloc = MockAuthBloc();
    mockLocale = MockLocaleService();
    mockHaptic = MockHapticService();

    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));
    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(
      () => mockLocale.tr(
        any(),
        fallback: any(named: 'fallback'),
        args: any(named: 'args'),
      ),
    ).thenAnswer((inv) => inv.namedArguments[#fallback] as String? ?? '');

    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
    di.sl.registerSingleton<LocaleService>(mockLocale);
    di.sl.registerSingleton<HapticService>(mockHaptic);
  });

  tearDown(() {
    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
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
      initialLocation: AppRouter.progressDashboardRoute,
      routes: [
        GoRoute(
          path: AppRouter.profileRoute,
          builder: (_, _) => const Scaffold(body: Text('PROFILE_SCREEN')),
        ),
        GoRoute(
          path: AppRouter.adventureXPRoute,
          builder: (_, _) => const Scaffold(body: Text('XP_SCREEN')),
        ),
        GoRoute(
          path: AppRouter.categoryGamesRoute,
          builder: (_, state) {
            final cat = state.uri.queryParameters['category'] ?? '';
            pushedRoutes.add('category:$cat');
            return Scaffold(body: Text('CAT:$cat'));
          },
        ),
        GoRoute(
          path: AppRouter.levelsRoute,
          builder: (_, state) {
            final cat = state.uri.queryParameters['category'] ?? '';
            final game = state.uri.queryParameters['gameType'] ?? '';
            pushedRoutes.add('levels:$cat:$game');
            return Scaffold(body: Text('LEVELS:$cat:$game'));
          },
        ),
        GoRoute(
          path: AppRouter.progressDashboardRoute,
          builder: (_, _) => const ProgressDashboardScreen(),
        ),
      ],
    );

    return BlocProvider<AuthBloc>.value(
      value: mockAuthBloc,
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

  testWidgets('unauthenticated user sees signed-out fallback and clean back navigation', (
    tester,
  ) async {
    await tester.pumpWidget(buildHarness(user: null));
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Learning Report'), findsOneWidget);
    expect(
      find.text('Sign in to view your curriculum mastery report.'),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();
    expect(find.text('PROFILE_SCREEN'), findsOneWidget);
  });

  testWidgets('renders Hero Strongest/Focus split, stars, XP Log shortcut & Focus routing', (
    tester,
  ) async {
    const activeUser = UserEntity(
      id: 'rep-1',
      email: 'rep@vowl.app',
      displayName: 'Maya',
      completedLevels: {
        'flashcards': [1, 2, 3, 4],
      },
      starRatings: {
        'flashcards': {'1': 3, '2': 2, '3': 3, '4': 3},
      },
    );

    await tester.pumpWidget(buildHarness(user: activeUser));
    await tester.pumpAndSettle();

    expect(find.text('CURRICULUM MASTERY'), findsOneWidget);
    expect(find.text('STRONGEST'), findsOneWidget);
    expect(find.text('FOCUS SKILL'), findsOneWidget);
    expect(find.text('WEEKLY XP TREND'), findsNothing);
    expect(find.byType(VowlTactileCard), findsNothing);

    await tester.tap(find.text('XP Log'));
    await tester.pumpAndSettle();
    expect(find.text('XP_SCREEN'), findsOneWidget);
  });

  testWidgets('9-pillar card filters All/Active/Focus & pushes elitemastery serializedName', (
    tester,
  ) async {
    const activeUser = UserEntity(
      id: 'rep-2',
      email: 'rep2@vowl.app',
      displayName: 'Leo',
      completedLevels: {
        'flashcards': [1, 2],
        'storyBuilder': [1],
      },
      starRatings: {
        'storyBuilder': {'1': 3},
      },
    );

    await tester.pumpWidget(buildHarness(user: activeUser));
    await tester.pumpAndSettle();

    expect(find.text('All (9)'), findsOneWidget);
    expect(find.text('Active (2)'), findsOneWidget);

    await tester.tap(find.text('Active (2)'));
    await tester.pumpAndSettle();

    expect(find.text('Elite Mastery'), findsOneWidget);
    expect(find.text('Listening'), findsNothing);

    await tester.ensureVisible(find.text('Elite Mastery'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Elite Mastery'));
    await tester.pumpAndSettle();
    expect(pushedRoutes, contains('category:elitemastery'));
  });

  testWidgets('newcomer with zero levels gets Start Lesson 1 CTA', (
    tester,
  ) async {
    const newcomer = UserEntity(
      id: 'rep-new',
      email: 'new@vowl.app',
      displayName: 'Zara',
    );
    await tester.pumpWidget(buildHarness(user: newcomer));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Start Lesson 1'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Start Lesson 1'), findsOneWidget);
  });

  testWidgets('returning learner sees active quests ordered by recency', (
    tester,
  ) async {
    const returning = UserEntity(
      id: 'rep-ret',
      email: 'ret@vowl.app',
      displayName: 'Kai',
      completedLevels: {
        'flashcards': [1, 2],
        'sentenceBuilder': [1],
      },
      recentActivities: [
        {'type': 'quest', 'gameType': 'sentenceBuilder'},
      ],
    );
    await tester.pumpWidget(buildHarness(user: returning));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('2 Recent'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.scrollUntilVisible(
      find.textContaining('Level 2 ·'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.scrollUntilVisible(
      find.textContaining('Level 3 ·'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('2 Recent'), findsOneWidget);
    expect(
      tester.getTopLeft(find.textContaining('Level 2 ·')).dy,
      lessThan(tester.getTopLeft(find.textContaining('Level 3 ·')).dy),
    );
  });

  testWidgets('renders cleanly across 320x568@2.0x RTL Midnight & Dark Tablet 800x1280', (
    tester,
  ) async {
    const user = UserEntity(
      id: 'rep-edge',
      email: 'edge@vowl.app',
      displayName: 'Nadia',
      completedLevels: {
        'flashcards': [1, 2, 3],
      },
    );

    await tester.pumpWidget(
      buildHarness(
        user: user,
        theme: AppTheme.midnightTheme,
        viewport: const Size(320, 568),
        textScale: 2.0,
        textDirection: TextDirection.rtl,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      buildHarness(
        user: user,
        theme: AppTheme.darkTheme,
        viewport: const Size(800, 1280),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
