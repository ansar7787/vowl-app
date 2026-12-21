import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_reward_helper.dart';
import 'package:vowl/features/leaderboard/presentation/bloc/leaderboard_bloc.dart';
import 'package:vowl/features/leaderboard/presentation/bloc/leaderboard_bloc_event_state.dart';
import 'package:vowl/features/leaderboard/presentation/pages/leaderboard_screen.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/leaderboard_bento_podium.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/leaderboard_standing_hero_pair.dart';

class MockAuthBloc extends Mock implements AuthBloc {}

class MockLeaderboardBloc extends Mock implements LeaderboardBloc {}

class MockLocaleService extends Mock implements LocaleService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthBloc mockAuthBloc;
  late MockLeaderboardBloc mockLeaderboardBloc;
  late MockLocaleService mockLocaleService;

  final prevWeek = WeeklyLeagueRewardHelper.getPreviousWeekKey();
  final meUser = UserEntity(
    id: 'me',
    email: 'me@vowl.app',
    displayName: 'Sam',
    cachedWeeklyExp: 180,
    totalExp: 2000,
    previousRank: 2,
    previousRankWeekKey: prevWeek,
  );
  final players = [
    const UserEntity(id: 'u1', email: '1@v.app', displayName: 'Elena', cachedWeeklyExp: 900, totalExp: 5000),
    const UserEntity(id: 'u2', email: '2@v.app', displayName: 'Marco', cachedWeeklyExp: 700, totalExp: 4500),
    const UserEntity(id: 'u3', email: '3@v.app', displayName: 'Yuki', cachedWeeklyExp: 500, totalExp: 4000),
    const UserEntity(id: 'u4', email: '4@v.app', displayName: 'Nadia', cachedWeeklyExp: 350, totalExp: 3500),
    const UserEntity(id: 'u5', email: '5@v.app', displayName: 'Tariq', cachedWeeklyExp: 220, totalExp: 2400),
    meUser,
  ];

  setUpAll(() {
    registerFallbackValue(const LoadLeaderboard());
    mockLocaleService = MockLocaleService();
    try {
      initLocaleServiceReference(mockLocaleService);
    } catch (_) {}
  });

  setUp(() {
    mockAuthBloc = MockAuthBloc();
    mockLeaderboardBloc = MockLeaderboardBloc();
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
    if (di.sl.isRegistered<LeaderboardBloc>()) di.sl.unregister<LeaderboardBloc>();
    di.sl.registerSingleton<LocaleService>(mockLocaleService);
    di.sl.registerFactory<LeaderboardBloc>(() => mockLeaderboardBloc);

    when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(meUser));
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => mockLeaderboardBloc.state).thenReturn(
      LeaderboardLoaded(players, DateTime(2026, 12, 20)),
    );
    when(() => mockLeaderboardBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => mockLeaderboardBloc.close()).thenAnswer((_) async {});
  });

  tearDown(() async {
    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    if (di.sl.isRegistered<LeaderboardBloc>()) di.sl.unregister<LeaderboardBloc>();
  });

  Widget buildHarness({
    required ThemeData theme,
    Size size = const Size(375, 812),
    double textScale = 1.0,
    TextDirection textDirection = TextDirection.ltr,
    bool showBackButton = false,
  }) {
    final router = GoRouter(
      initialLocation: '/ranks',
      routes: [
        GoRoute(
          path: '/ranks',
          builder: (_, _) => LeaderboardScreen(showBackButton: showBackButton),
        ),
        GoRoute(
          path: AppRouter.gamesRoute,
          builder: (_, _) => const Scaffold(body: Text('games')),
        ),
        GoRoute(
          path: AppRouter.homeRoute,
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
      ],
    );
    return MediaQuery(
      data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
      child: Directionality(
        textDirection: textDirection,
        child: BlocProvider<AuthBloc>.value(
          value: mockAuthBloc,
          child: MaterialApp.router(theme: theme, routerConfig: router),
        ),
      ),
    );
  }

  testWidgets('renders Clean Swiss Bento 2-1-3 Podium, Next Rival Chase & Claim Banner', (
    tester,
  ) async {
    await tester.pumpWidget(buildHarness(theme: AppTheme.lightTheme));
    await tester.pump();

    expect(find.byType(MeshGradientBackground), findsNothing);
    expect(find.byType(LeaderboardStandingHeroPair), findsOneWidget);
    expect(find.byType(LeaderboardBentoPodium), findsOneWidget);
    expect(find.text('#2 WEEKLY PRIZE'), findsOneWidget);
    expect(find.text('300'), findsOneWidget);
    expect(find.text('3d VIP'), findsOneWidget);
    expect(find.text('Claim'), findsOneWidget);
    final lbClaimBtn = tester.widget<VowlBentoButton>(find.byType(VowlBentoButton));
    expect(lbClaimBtn.backgroundColor, AppColors.amber600);
    expect(lbClaimBtn.foregroundColor, Colors.white);
    expect(find.text('#5 Tariq'), findsOneWidget);
    expect(find.text('+41 XP needed'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('switches to All-Time & survives 320x568@2.0x RTL Dark/Midnight & Tablet', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      buildHarness(
        theme: AppTheme.midnightTheme,
        size: const Size(320, 568),
        textScale: 2.0,
        textDirection: TextDirection.rtl,
        showBackButton: true,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('All-Time'));
    await tester.pump();
    expect(find.text('Claim'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.binding.setSurfaceSize(const Size(800, 1280));
    await tester.pumpWidget(
      buildHarness(theme: AppTheme.darkTheme, size: const Size(800, 1280)),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    verifyNever(() => mockAuthBloc.add(const AuthRefreshUser()));
  });
}
