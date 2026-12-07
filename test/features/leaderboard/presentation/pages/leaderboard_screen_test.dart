import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/leaderboard/presentation/bloc/leaderboard_bloc.dart';
import 'package:vowl/features/leaderboard/presentation/bloc/leaderboard_bloc_event_state.dart';
import 'package:vowl/features/leaderboard/presentation/pages/leaderboard_screen.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/leaderboard_header.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/leaderboard_podium.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/leaderboard_rank_card.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/weekly_league_rewards_banner.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/rival_challenge_sheet.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockLeaderboardBloc extends MockBloc<LeaderboardEvent, LeaderboardState>
    implements LeaderboardBloc {}

class MockLocaleService extends Mock implements LocaleService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(const LoadLeaderboard());
    registerFallbackValue(const LeaderboardInitial());
  });

  late MockAuthBloc mockAuthBloc;
  late MockLeaderboardBloc mockLeaderboardBloc;
  late MockLocaleService mockLocaleService;
  late StreamController<LeaderboardState> leaderboardStateController;

  final now = DateTime.now();
  final todayUtc = DateTime.now().toUtc();
  final todayKey =
      '${todayUtc.year}-${todayUtc.month.toString().padLeft(2, '0')}-${todayUtc.day.toString().padLeft(2, '0')}';

  final testCurrentUser = UserEntity(
    id: 'user_me',
    email: 'alice@vowl.app',
    displayName: 'Alice Champion',
    totalExp: 8400,
    dailyXpHistory: {todayKey: 8400},
    currentStreak: 15,
    coins: 100,
    completedLevels: {
      'reading': List.generate(42, (i) => i + 1),
    },
  );

  final List<UserEntity> testUsersList = <UserEntity>[
    UserEntity(
      id: 'user_1',
      email: 'bob@vowl.app',
      displayName: 'Bob The Master',
      totalExp: 15200,
      dailyXpHistory: {todayKey: 15200},
      currentStreak: 45,
      completedLevels: {
        'reading': List.generate(95, (i) => i + 1),
      },
    ),
    UserEntity(
      id: 'user_2',
      email: 'charlie@vowl.app',
      displayName: 'Charlie Prodigy',
      totalExp: 12100,
      dailyXpHistory: {todayKey: 12100},
      currentStreak: 30,
      completedLevels: {
        'reading': List.generate(80, (i) => i + 1),
      },
    ),
    UserEntity(
      id: 'user_3',
      email: 'diana@vowl.app',
      displayName: 'Diana Star',
      totalExp: 10500,
      dailyXpHistory: {todayKey: 10500},
      currentStreak: 25,
      completedLevels: {
        'reading': List.generate(70, (i) => i + 1),
      },
    ),
    UserEntity(
      id: 'user_4',
      email: 'evan@vowl.app',
      displayName: 'Evan Great',
      totalExp: 9500,
      dailyXpHistory: {todayKey: 9500},
      currentStreak: 8,
      completedLevels: {'reading': List.generate(60, (i) => i + 1)},
    ),
    UserEntity(
      id: 'user_5',
      email: 'fiona@vowl.app',
      displayName: 'Fiona Swift',
      totalExp: 9100,
      dailyXpHistory: {todayKey: 9100},
      currentStreak: 6,
      completedLevels: {'reading': List.generate(55, (i) => i + 1)},
    ),
    UserEntity(
      id: 'user_6',
      email: 'george@vowl.app',
      displayName: 'George Sharp',
      totalExp: 8800,
      dailyXpHistory: {todayKey: 8800},
      currentStreak: 12,
      completedLevels: {'reading': List.generate(50, (i) => i + 1)},
    ),
    testCurrentUser, // Rank 7 (index 6) -> triggers showFindMe!
    UserEntity(
      id: 'user_8',
      email: 'hannah@vowl.app',
      displayName: 'Hannah Bold',
      totalExp: 7500,
      dailyXpHistory: {todayKey: 7500},
      currentStreak: 4,
      completedLevels: {'reading': List.generate(35, (i) => i + 1)},
    ),
    UserEntity(
      id: 'user_9',
      email: 'ian@vowl.app',
      displayName: 'Ian Brave',
      totalExp: 6800,
      dailyXpHistory: {todayKey: 6800},
      currentStreak: 5,
      completedLevels: {'reading': List.generate(30, (i) => i + 1)},
    ),
    UserEntity(
      id: 'user_10',
      email: 'julia@vowl.app',
      displayName: 'Julia Bright',
      totalExp: 6200,
      dailyXpHistory: {todayKey: 6200},
      currentStreak: 3,
      completedLevels: {'reading': List.generate(25, (i) => i + 1)},
    ),
  ];

  setUp(() {
    mockAuthBloc = MockAuthBloc();
    mockLeaderboardBloc = MockLeaderboardBloc();
    mockLocaleService = MockLocaleService();
    leaderboardStateController = StreamController<LeaderboardState>.broadcast();

    when(
      () => mockAuthBloc.state,
    ).thenReturn(AuthState.authenticated(testCurrentUser));
    when(
      () => mockLeaderboardBloc.state,
    ).thenReturn(LeaderboardLoaded(testUsersList, now));
    when(
      () => mockLeaderboardBloc.stream,
    ).thenAnswer((_) => leaderboardStateController.stream);

    if (di.sl.isRegistered<LeaderboardBloc>()) {
      di.sl.unregister<LeaderboardBloc>();
    }
    di.sl.registerFactory<LeaderboardBloc>(() => mockLeaderboardBloc);

    if (di.sl.isRegistered<LocaleService>()) {
      di.sl.unregister<LocaleService>();
    }
    di.sl.registerSingleton<LocaleService>(mockLocaleService);
    when(
      () => mockLocaleService.tr(
        any(),
        args: any(named: 'args'),
        fallback: any(named: 'fallback'),
      ),
    ).thenAnswer((inv) {
      final fallback = inv.namedArguments[#fallback] as String?;
      if (fallback != null) {
        final args = inv.namedArguments[#args] as List<String>? ?? [];
        var result = fallback;
        for (var i = 0; i < args.length; i++) {
          result = result.replaceAll('{$i}', args[i]);
        }
        return result;
      }
      return inv.positionalArguments[0] as String;
    });
    initLocaleServiceReference(mockLocaleService);
  });

  tearDown(() async {
    await leaderboardStateController.close();
    if (di.sl.isRegistered<LeaderboardBloc>()) {
      di.sl.unregister<LeaderboardBloc>();
    }
    if (di.sl.isRegistered<LocaleService>()) {
      di.sl.unregister<LocaleService>();
    }
  });

  Widget buildTestWidget({
    bool? showBackButton,
    ThemeData? theme,
    double fontScale = 1.0,
    Size screenSize = const Size(390, 844),
    TextDirection textDirection = TextDirection.ltr,
  }) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      builder: (context, child) => MediaQuery(
        data: MediaQueryData(
          size: screenSize,
          textScaler: TextScaler.linear(fontScale),
        ),
        child: MaterialApp(
          theme: (theme ?? AppTheme.lightTheme).copyWith(
            splashFactory: InkRipple.splashFactory,
          ),
          builder: textDirection == TextDirection.rtl
              ? (_, appChild) => Directionality(
                    textDirection: TextDirection.rtl,
                    child: appChild!,
                  )
              : null,
          home: BlocProvider<AuthBloc>.value(
            value: mockAuthBloc,
            child: LeaderboardScreen(
              showBackButton: showBackButton,
            ),
          ),
        ),
      ),
    );
  }

  group('Group 1: Initial & Loading States', () {
    testWidgets(
      'renders LeaderboardShimmerLoading when state is LeaderboardLoading',
      (tester) async {
        when(
          () => mockLeaderboardBloc.state,
        ).thenReturn(const LeaderboardLoading());

        await tester.pumpWidget(buildTestWidget());
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(LeaderboardShimmerLoading), findsOneWidget);
        expect(find.text('Weekly League'), findsOneWidget);
        expect(find.text('Hall of Fame'), findsOneWidget);
        verify(
          () => mockLeaderboardBloc.add(const LoadLeaderboard()),
        ).called(1);
      },
    );

    testWidgets(
      'renders LeaderboardShimmerLoading when state is LeaderboardInitial',
      (tester) async {
        when(
          () => mockLeaderboardBloc.state,
        ).thenReturn(const LeaderboardInitial());

        await tester.pumpWidget(buildTestWidget());
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(LeaderboardShimmerLoading), findsOneWidget);
      },
    );
  });

  group('Group 2: Error State & Retry Flow', () {
    testWidgets(
      'renders error view with retry button and tapping retry dispatches LoadLeaderboard',
      (tester) async {
        when(() => mockLeaderboardBloc.state).thenReturn(
          const LeaderboardError('Failed to synchronize leaderboard rankings.'),
        );

        await tester.pumpWidget(buildTestWidget());
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byIcon(Icons.cloud_off_rounded), findsOneWidget);
        expect(
          find.text('Failed to synchronize leaderboard rankings.'),
          findsOneWidget,
        );
        final retryButton = find.text('Retry');
        expect(retryButton, findsOneWidget);

        await tester.tap(retryButton);
        await tester.pump(const Duration(milliseconds: 100));

        // Initial add on create + 1 tap on retry = 2 calls
        verify(
          () => mockLeaderboardBloc.add(const LoadLeaderboard()),
        ).called(2);
      },
    );
  });

  group('Group 3: Empty State Handling', () {
    testWidgets('renders empty state when users list is empty', (tester) async {
      when(
        () => mockLeaderboardBloc.state,
      ).thenReturn(LeaderboardLoaded(const [], now));

      await tester.pumpWidget(buildTestWidget());
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.byIcon(Icons.emoji_events_outlined), findsOneWidget);
      expect(find.text('No rankings yet'), findsOneWidget);
      expect(
        find.text('Complete lessons to appear on the leaderboard!'),
        findsOneWidget,
      );
    });

    testWidgets(
      'renders empty placeholder under podium when users length <= 3',
      (tester) async {
        // Top 3 only, with currentUser in the top 3 so total count <= 3
        final top3Only = testUsersList.take(3).toList();
        when(
          () => mockAuthBloc.state,
        ).thenReturn(AuthState.authenticated(top3Only.first));
        when(
          () => mockLeaderboardBloc.state,
        ).thenReturn(LeaderboardLoaded(top3Only, now));

        await tester.pumpWidget(buildTestWidget());
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          find.text('Complete more quests to climb the ranks!'),
          findsOneWidget,
        );
        expect(find.text("This week's rankings"), findsWidgets);
      },
    );
  });

  group('Group 4: Populated Leaderboard — Header, Podium & Rank Card', () {
    testWidgets(
      'renders LeaderboardHeader, LeaderboardPodium, and LeaderboardRankCard',
      (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(LeaderboardHeader), findsOneWidget);
        expect(find.byType(LeaderboardPodium), findsOneWidget);

        // Verify Header details
        expect(find.text('Leaderboard'), findsOneWidget);
        expect(find.byIcon(Icons.leaderboard_rounded), findsOneWidget);
        expect(find.byIcon(Icons.update_rounded), findsOneWidget);

        // Verify Podium Top 3 details (podium slot displays first word of displayName)
        expect(find.text('Bob'), findsOneWidget);
        expect(find.text('Charlie'), findsOneWidget);
        expect(find.text('Diana'), findsOneWidget);
        expect(find.textContaining('15200'), findsOneWidget);
        expect(find.textContaining('12100'), findsOneWidget);
        expect(find.textContaining('10500'), findsOneWidget);

        // Scroll down slightly so sticky LeaderboardRankCard enters layout
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -250));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(LeaderboardRankCard), findsOneWidget);

        // Verify Sticky Rank Card details for currentUser (Rank 7)
        expect(find.text('Your Standing'), findsOneWidget);
        expect(
          find.text('#7'),
          findsWidgets,
        ); // In rank card and rank tile/FindMe
        expect(
          find.descendant(
            of: find.byType(LeaderboardRankCard),
            matching: find.text('8400 Weekly XP'),
          ),
          findsOneWidget,
        );
      },
    );
  });

  group(
    'Group 5: Populated Leaderboard — Rank 4-N List & Current User Highlighting',
    () {
      testWidgets(
        'renders Top Challengers section and ranks 4 to 10 with current user highlight',
        (tester) async {
          await tester.pumpWidget(buildTestWidget());
          await tester.pump(const Duration(milliseconds: 500));
          await tester.pump(const Duration(milliseconds: 500));

          // Scroll down to reveal ranks in the list
          await tester.drag(
            find.byType(CustomScrollView),
            const Offset(0, -450),
          );
          await tester.pump(const Duration(milliseconds: 500));
          await tester.pump(const Duration(seconds: 1));

          expect(find.text('Top Challengers'), findsOneWidget);

          // Rank 4 & 5
          expect(find.text('Evan Great'), findsOneWidget);
          expect(find.text('Fiona Swift'), findsOneWidget);

          // Scroll slightly more to bring currentUser (Rank 7) fully into list viewport
          await tester.drag(
            find.byType(CustomScrollView),
            const Offset(0, -250),
          );
          await tester.pump(const Duration(milliseconds: 500));

          // Current user appears in Sticky RankCard and in RankTile list
          expect(find.text('Alice Champion'), findsNWidgets(2));
          expect(
            find.descendant(
              of: find.byType(LeaderboardRankCard),
              matching: find.text('Alice Champion'),
            ),
            findsOneWidget,
          );

          // Find RankTile with Key for currentUser
          final meTileFinder = find.byKey(const ValueKey('rank_tile_user_me'));
          expect(meTileFinder, findsOneWidget);
          expect(
            find.descendant(
              of: meTileFinder,
              matching: find.text('Alice Champion'),
            ),
            findsOneWidget,
          );

          // Verify 'You' badge on currentUser tile
          expect(
            find.descendant(of: meTileFinder, matching: find.text('You')),
            findsOneWidget,
          );
        },
      );

      testWidgets('tapping podium slot opens RivalChallengeSheet for rivals', (
        tester,
      ) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        // Scroll so Bob on the podium is visible within 800x600 test viewport
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -180));
        await tester.pump(const Duration(milliseconds: 500));

        // Tap Bob (Rank 1 champion on podium)
        expect(find.text('Bob'), findsOneWidget);
        await tester.tap(find.text('Bob'));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(RivalChallengeSheet), findsOneWidget);
        expect(find.text('Bob The Master'), findsOneWidget);
        expect(find.text('Sprint Quests to Overtake'), findsOneWidget);
      });
    },
  );

  group('Group 6: Main Leaderboard Hero Switch & Back Navigation', () {
    testWidgets(
      'toggles between Weekly League and Hall of Fame views on main leaderboard',
      (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text('Weekly League'), findsOneWidget);
        expect(find.text('Hall of Fame'), findsOneWidget);

        // Initially in Weekly League mode
        expect(find.byType(WeeklyLeagueRewardsBanner), findsOneWidget);
        expect(find.textContaining('Weekly XP'), findsWidgets);

        // Tap Hall of Fame
        await tester.tap(find.text('Hall of Fame'));
        await tester.pump(const Duration(milliseconds: 300));

        // In Hall of Fame, weekly rewards banner is absent and standing shows Lifetime XP
        expect(find.byType(WeeklyLeagueRewardsBanner), findsNothing);
        expect(find.textContaining('Lifetime XP'), findsWidgets);

        // Tap Weekly League back
        await tester.tap(find.text('Weekly League'));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(seconds: 1));

        expect(find.byType(WeeklyLeagueRewardsBanner), findsOneWidget);
        expect(find.textContaining('Weekly XP'), findsWidgets);
      },
    );

    testWidgets(
      'renders back button and Home label when showBackButton is true on main leaderboard',
      (tester) async {
        await tester.pumpWidget(buildTestWidget(showBackButton: true));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);
        expect(find.text('Home'), findsOneWidget);
      },
    );

    testWidgets(
      'hides back button when showBackButton is false on main leaderboard',
      (tester) async {
        await tester.pumpWidget(buildTestWidget(showBackButton: false));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsNothing);
        expect(find.text('Home'), findsNothing);
      },
    );
  });

  group('Group 7: Pull-To-Refresh', () {
    testWidgets('pull to refresh dispatches LoadLeaderboard event', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pump(const Duration(milliseconds: 500));

      // Fling down from podium to trigger RefreshIndicator
      await tester.fling(
        find.byType(LeaderboardPodium),
        const Offset(0, 300),
        1000,
      );
      await tester.pump(const Duration(milliseconds: 100));

      verify(
        () => mockLeaderboardBloc.add(any(that: isA<LoadLeaderboard>())),
      ).called(greaterThanOrEqualTo(1));
    });
  });

  group('Group 8: "Find Me" Floating Action Button', () {
    testWidgets(
      'renders Find Me button when current user is rank 7 and tapping scrolls to user',
      (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        // Find Me FAB is visible for rankIndex = 6 (Rank 7 >= 6)
        expect(find.byIcon(Icons.my_location_rounded), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(Positioned),
            matching: find.text('#7'),
          ),
          findsOneWidget,
        );

        // Tap Find Me button
        await tester.tap(find.byIcon(Icons.my_location_rounded));
        await tester.pump(const Duration(milliseconds: 600));
      },
    );

    testWidgets('hides Find Me button when current user is in top 3 podium', (
      tester,
    ) async {
      // Set current user as Bob (Rank 1)
      when(
        () => mockAuthBloc.state,
      ).thenReturn(AuthState.authenticated(testUsersList[0]));

      await tester.pumpWidget(buildTestWidget());
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byIcon(Icons.my_location_rounded), findsNothing);
    });

    testWidgets('tapping LeaderboardRankCard triggers smooth scroll to user', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      // Scroll to reveal LeaderboardRankCard
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -250));
      await tester.pump(const Duration(milliseconds: 300));

      // Tap LeaderboardRankCard
      expect(find.byType(LeaderboardRankCard), findsOneWidget);
      await tester.tap(find.byType(LeaderboardRankCard), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 600));
    });
  });

  group('Group 9: Responsive Viewports, Accessibility & Themes', () {
    testWidgets(
      'renders cleanly on compact mobile (320x568) without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320 * 2, 568 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          buildTestWidget(screenSize: const Size(320, 568)),
        );
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(LeaderboardScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'renders cleanly on tablet viewport (800x1280) without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(800 * 1.5, 1280 * 1.5);
        tester.view.devicePixelRatio = 1.5;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          buildTestWidget(screenSize: const Size(800, 1280)),
        );
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(LeaderboardScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('renders cleanly with 1.3x accessibility text scale', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestWidget(fontScale: 1.3));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(LeaderboardScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders cleanly in dark theme mode', (tester) async {
      await tester.pumpWidget(buildTestWidget(theme: AppTheme.darkTheme));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(LeaderboardScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders cleanly in midnight theme mode', (tester) async {
      await tester.pumpWidget(buildTestWidget(theme: AppTheme.midnightTheme));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(LeaderboardScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Group 10: Production Audit Regressions', () {
    testWidgets(
      'does not truncate last ranked user when currentUser is injected',
      (tester) async {
        final injectedUser = UserEntity(
          id: 'injected_tail_user',
          email: 'injected@vowl.app',
          displayName: 'Injected Contender',
          totalExp: 2000,
          dailyXpHistory: {todayKey: 2000},
          currentStreak: 2,
          completedLevels: const {'reading': [1, 2]},
        );
        final serverUsersWithoutCurrent = testUsersList.take(5).toList();

        when(
          () => mockAuthBloc.state,
        ).thenReturn(AuthState.authenticated(injectedUser));
        when(
          () => mockLeaderboardBloc.state,
        ).thenReturn(LeaderboardLoaded(serverUsersWithoutCurrent, now));

        await tester.pumpWidget(buildTestWidget());
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        final verticalScrollable = find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first;
        final fionaFinder = find.descendant(
          of: find.byType(SliverList),
          matching: find.text('Fiona Swift'),
        );
        final injectedFinder = find.descendant(
          of: find.byType(SliverList),
          matching: find.text('Injected Contender'),
        );

        await tester.scrollUntilVisible(
          fionaFinder,
          150.0,
          scrollable: verticalScrollable,
        );
        expect(fionaFinder, findsOneWidget);

        await tester.scrollUntilVisible(
          injectedFinder,
          150.0,
          scrollable: verticalScrollable,
        );
        expect(injectedFinder, findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'renders 0.0 progress bars without fake fill when user has 0 XP',
      (tester) async {
        final zeroXpUser = UserEntity(
          id: 'zero_xp_user',
          email: 'zero@vowl.app',
          displayName: 'Zero Learner',
          totalExp: 0,
          dailyXpHistory: const {},
          currentStreak: 0,
          completedLevels: const {},
        );
        final topFive = testUsersList.take(5).toList();

        when(
          () => mockAuthBloc.state,
        ).thenReturn(AuthState.authenticated(zeroXpUser));
        when(
          () => mockLeaderboardBloc.state,
        ).thenReturn(LeaderboardLoaded(topFive, now));

        await tester.pumpWidget(buildTestWidget());
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        final indicators = tester
            .widgetList<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .toList();
        expect(indicators, isNotEmpty);
        for (final indicator in indicators) {
          expect(indicator.value, 0.0);
        }
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'renders cleanly in RTL layout at 320x568 with 1.3x font scale',
      (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            showBackButton: true,
            screenSize: const Size(320, 568),
            fontScale: 1.3,
            textDirection: TextDirection.rtl,
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        await tester.drag(
          find.byType(CustomScrollView),
          const Offset(0, -350),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(LeaderboardScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'RivalChallengeSheet displays Tied XP instead of +0 XP Gap when tied at 0 XP',
      (tester) async {
        final tiedRival = UserEntity(
          id: 'tied_rival_0xp',
          email: 'tiedrival@vowl.app',
          displayName: 'RivalOne Zero',
          totalExp: 0,
          dailyXpHistory: const {},
          currentStreak: 5,
          completedLevels: const {},
        );
        final tiedMe = UserEntity(
          id: 'tied_me_0xp',
          email: 'tiedme@vowl.app',
          displayName: 'MeTwo Zero',
          totalExp: 0,
          dailyXpHistory: const {},
          currentStreak: 2,
          completedLevels: const {},
        );

        when(
          () => mockAuthBloc.state,
        ).thenReturn(AuthState.authenticated(tiedMe));
        when(
          () => mockLeaderboardBloc.state,
        ).thenReturn(LeaderboardLoaded([tiedRival, tiedMe], now));

        await tester.pumpWidget(buildTestWidget());
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        await tester.drag(find.byType(CustomScrollView), const Offset(0, -180));
        await tester.pump(const Duration(milliseconds: 500));

        final rivalFirstName = find.text('RivalOne');
        expect(rivalFirstName, findsOneWidget);
        await tester.tap(rivalFirstName);
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(RivalChallengeSheet), findsOneWidget);
        expect(find.text('Head-to-Head Comparison'), findsOneWidget);
        expect(find.text('Tied XP'), findsOneWidget);
        expect(find.text('+0 XP Gap'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'podium and rank card render Gold for #1, Silver for #2, and Bronze for #3',
      (tester) async {
        expect(
          LeaderboardPodium.medalGradientForRank(1),
          equals(AppColors.goldGradient),
        );
        expect(
          LeaderboardPodium.medalGradientForRank(2),
          equals(const [Color(0xFFE2E8F0), Color(0xFF94A3B8)]),
        );
        expect(
          LeaderboardPodium.medalGradientForRank(3),
          equals(const [Color(0xFFFDBA74), AppColors.bronze]),
        );

        // Make currentUser #1 on the leaderboard so both podium #1 and rank card #1 show Gold.
        final championMe = UserEntity(
          id: 'u_me',
          email: 'me@vowl.app',
          displayName: 'Champion Me',
          totalExp: 9000,
          dailyXpHistory: {todayKey: 900},
          currentStreak: 15,
          completedLevels: const {'reading': [1, 2, 3]},
        );
        final secondUser = UserEntity(
          id: 'u_2',
          email: 'second@vowl.app',
          displayName: 'Silver Rival',
          totalExp: 7000,
          dailyXpHistory: {todayKey: 700},
        );
        final thirdUser = UserEntity(
          id: 'u_3',
          email: 'third@vowl.app',
          displayName: 'Bronze Rival',
          totalExp: 5000,
          dailyXpHistory: {todayKey: 500},
        );

        when(() => mockAuthBloc.state).thenReturn(
          AuthState.authenticated(championMe),
        );
        when(() => mockLeaderboardBloc.state).thenReturn(
          LeaderboardLoaded([championMe, secondUser, thirdUser], now),
        );

        await tester.pumpWidget(buildTestWidget());
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        // Verify #1 badge on podium uses Gold gradient, #2 uses Silver, #3 uses Bronze.
        for (final entry in {
          1: AppColors.goldGradient,
          2: const [Color(0xFFE2E8F0), Color(0xFF94A3B8)],
          3: const [Color(0xFFFDBA74), AppColors.bronze],
        }.entries) {
          final textFinder = find.descendant(
            of: find.byType(LeaderboardPodium),
            matching: find.text('#${entry.key}'),
          );
          expect(textFinder, findsOneWidget);
          final badgeContainer = tester.widget<Container>(
            find
                .ancestor(of: textFinder, matching: find.byType(Container))
                .first,
          );
          final decoration = badgeContainer.decoration as BoxDecoration;
          final gradient = decoration.gradient as LinearGradient;
          expect(gradient.colors, equals(entry.value));
        }

        // Verify LeaderboardRankCard's #1 circle uses Gold gradient instead of Indigo.
        final cardRankText = find.descendant(
          of: find.byType(LeaderboardRankCard),
          matching: find.text('#1'),
        );
        expect(cardRankText, findsOneWidget);
        final cardRankCircle = tester.widget<Container>(
          find
              .ancestor(of: cardRankText, matching: find.byType(Container))
              .first,
        );
        final cardDecoration = cardRankCircle.decoration as BoxDecoration;
        final cardGradient = cardDecoration.gradient as LinearGradient;
        expect(cardGradient.colors, equals(AppColors.goldGradient));
      },
    );

    testWidgets(
      'weekly Contender Zone banner after rank 10 never ellipsizes or overflows on normal and compact 1.3x viewports',
      (tester) async {
        final rankedUsers = List<UserEntity>.generate(12, (i) {
          final xp = 2000 - (i * 100);
          return UserEntity(
            id: i == 11 ? testCurrentUser.id : 'ranked_$i',
            email: 'u$i@vowl.app',
            displayName: 'Learner ${i + 1}',
            totalExp: xp,
            dailyXpHistory: {todayKey: xp},
            currentStreak: 5,
          );
        });

        when(() => mockAuthBloc.state).thenReturn(
          AuthState.authenticated(rankedUsers.last),
        );
        when(() => mockLeaderboardBloc.state).thenReturn(
          LeaderboardLoaded(rankedUsers, now),
        );

        Future<void> verifyViewport(
          Size size,
          double scale, {
          required bool expectInitialCardVisible,
        }) async {
          tester.view.physicalSize = Size(size.width * 2, size.height * 2);
          tester.view.devicePixelRatio = 2.0;

          await tester.pumpWidget(
            buildTestWidget(screenSize: size, fontScale: scale),
          );
          await tester.pump(const Duration(milliseconds: 500));
          await tester.pump(const Duration(milliseconds: 500));

          if (expectInitialCardVisible) {
            final cardZoneFinder = find.text('Contender · Push for Top 10');
            expect(cardZoneFinder, findsOneWidget);
            final cardZoneText = tester.widget<Text>(cardZoneFinder);
            expect(cardZoneText.overflow, isNot(TextOverflow.ellipsis));
          }

          final zoneFinder = find.text('Contender Zone · Push for Top 10');
          await tester.scrollUntilVisible(
            zoneFinder,
            250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pump(const Duration(milliseconds: 300));

          expect(zoneFinder, findsOneWidget);
          final zoneText = tester.widget<Text>(zoneFinder);
          expect(zoneText.overflow, isNot(TextOverflow.ellipsis));

          final zoneParagraph = tester.renderObject<RenderParagraph>(
            zoneFinder,
          );
          expect(zoneParagraph.didExceedMaxLines, isFalse);

          expect(tester.takeException(), isNull);
        }

        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await verifyViewport(
          const Size(390, 844),
          1.0,
          expectInitialCardVisible: true,
        );
        await verifyViewport(
          const Size(320, 568),
          1.3,
          expectInitialCardVisible: false,
        );

        // Also verify LeaderboardRankCard itself never ellipsizes or overflows
        // on compact 320px width with 1.3x text scaling.
        tester.view.physicalSize = const Size(320 * 2, 568 * 2);
        tester.view.devicePixelRatio = 2.0;
        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(390, 844),
            minTextAdapt: true,
            builder: (context, _) => MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 568),
                textScaler: TextScaler.linear(1.3),
              ),
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                home: BlocProvider<AuthBloc>.value(
                  value: mockAuthBloc,
                  child: Scaffold(
                    body: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: LeaderboardRankCard(
                        allUsers: rankedUsers,
                        isWeekly: true,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        final compactCardZoneFinder = find.text('Contender · Push for Top 10');
        expect(compactCardZoneFinder, findsOneWidget);
        expect(
          tester.widget<Text>(compactCardZoneFinder).overflow,
          isNot(TextOverflow.ellipsis),
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
