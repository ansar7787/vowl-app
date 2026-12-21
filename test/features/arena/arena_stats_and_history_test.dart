import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/arena/domain/entities/arena_challenge.dart';
import 'package:vowl/features/arena/domain/entities/arena_match_record.dart';
import 'package:vowl/features/arena/domain/entities/arena_rank.dart';
import 'package:vowl/features/arena/domain/repositories/arena_repository.dart';
import 'package:vowl/features/arena/presentation/pages/arena_match_history_screen.dart';
import 'package:vowl/features/arena/presentation/pages/arena_stats_screen.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_ledger_match_card.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_match_history_round_review.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_match_history_tile.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_play_dock.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_rank_record_card.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _MockArenaRepository extends Mock implements ArenaRepository {}

void main() {
  late _MockAuthBloc authBloc;
  late _MockArenaRepository arenaRepo;

  final now = DateTime.now();

  final testUser = UserEntity(
    id: 'user_1',
    email: 'arena@vowl.app',
    displayName: 'Alex Challenger',
    coins: 250,
    duelWins: 12,
    duelLosses: 4,
    lastDuelDate: now,
    dailyDuelsPlayedToday: 1,
    coinHistory: [
      {
        'titleKey': 'arena_duel_win',
        'amount': 50,
        'date': now.toIso8601String(),
      },
      {
        'titleKey': 'arena_duel_stake',
        'amount': -30,
        'date': now.toIso8601String(),
      },
    ],
  );

  final sampleRecords = [
    ArenaMatchRecord(
      id: 'm_win',
      roomCode: 'VOWL01',
      opponentName: 'Rival Win',
      opponentRank: ArenaRank.contender,
      result: 'win',
      myScore: 420,
      rivalScore: 310,
      myCorrectCount: 6,
      rivalCorrectCount: 4,
      myTotalTimeMs: 9200,
      rivalTotalTimeMs: 11400,
      timestamp: now.subtract(const Duration(minutes: 10)),
      rounds: const [
        ArenaRoundResult(
          mechanic: ArenaMechanicType.mcq,
          isCorrect: true,
          myTimeMs: 1200,
          myPoints: 80,
          prompt: 'Select the precise synonym.',
          correctAnswer: 'meticulous',
          explanation: 'Meticulous means showing great attention to detail.',
        ),
        ArenaRoundResult(
          mechanic: ArenaMechanicType.rapidJudge,
          isCorrect: false,
          myTimeMs: 1500,
          myPoints: 20,
          rapidCorrectItems: 3,
          rapidTotalItems: 6,
        ),
      ],
    ),
    ArenaMatchRecord(
      id: 'm_loss',
      roomCode: 'VOWL02',
      opponentName: 'Rival Loss',
      result: 'loss',
      myScore: 210,
      rivalScore: 380,
      myCorrectCount: 3,
      rivalCorrectCount: 5,
      timestamp: now.subtract(const Duration(hours: 2)),
    ),
    ArenaMatchRecord(
      id: 'm_draw',
      roomCode: 'VOWL03',
      opponentName: 'Rival Draw',
      result: 'draw',
      myScore: 300,
      rivalScore: 300,
      myCorrectCount: 4,
      rivalCorrectCount: 4,
      timestamp: now.subtract(const Duration(days: 1)),
    ),
  ];

  setUp(() async {
    authBloc = _MockAuthBloc();
    arenaRepo = _MockArenaRepository();
    when(() => authBloc.state).thenReturn(AuthState.authenticated(testUser));
    await di.sl.reset();
    di.sl.registerLazySingleton<ArenaRepository>(() => arenaRepo);
  });

  tearDown(() async {
    await di.sl.reset();
  });

  Widget wrapApp(
    Widget child, {
    ThemeData? theme,
    TextDirection textDirection = TextDirection.ltr,
    double textScale = 1.0,
  }) {
    return BlocProvider<AuthBloc>.value(
      value: authBloc,
      child: MaterialApp(
        theme: theme ?? AppTheme.lightTheme,
        home: Builder(
          builder: (ctx) => Directionality(
            textDirection: textDirection,
            child: MediaQuery(
              data: MediaQuery.of(ctx).copyWith(textScaler: TextScaler.linear(textScale)),
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  group('ArenaStatsScreen & ArenaRankRecordCard', () {
    test('calculateDailyDuelsPlayedToday respects calendar day and history', () {
      expect(ArenaStatsScreen.calculateDailyDuelsPlayedToday(testUser), 1);

      final yesterdayUser = UserEntity(
        id: 'u_yest',
        email: 'y@vowl.app',
        lastDuelDate: now.subtract(const Duration(days: 1)),
        dailyDuelsPlayedToday: 4,
        coinHistory: const [],
      );
      expect(ArenaStatsScreen.calculateDailyDuelsPlayedToday(yesterdayUser), 0);
    });

    for (final spec in [
      (name: 'Light 390dp', theme: AppTheme.lightTheme, size: const Size(390, 844), scale: 1.0, dir: TextDirection.ltr),
      (name: 'Dark 320dp 1.4x RTL', theme: AppTheme.darkTheme, size: const Size(320, 568), scale: 1.4, dir: TextDirection.rtl),
      (name: 'Midnight Tablet 768dp', theme: AppTheme.midnightTheme, size: const Size(768, 1024), scale: 1.0, dir: TextDirection.ltr),
    ]) {
      testWidgets('renders cleanly across ${spec.name} without overflow', (tester) async {
        tester.view.physicalSize = spec.size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        when(() => arenaRepo.getMatchHistory(userId: 'user_1', limit: 3))
            .thenAnswer((_) async => [sampleRecords.first]);

        await tester.pumpWidget(
          wrapApp(
            ArenaStatsScreen(user: testUser),
            theme: spec.theme,
            textDirection: spec.dir,
            textScale: spec.scale,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ArenaRankRecordCard), findsOneWidget);
        expect(find.byType(ArenaPlayDock), findsOneWidget);
        expect(find.text('1v1 Word Arena'), findsOneWidget);
        expect(find.text('250'), findsOneWidget);
        expect(find.text('Play Duel · 30'), findsOneWidget);
        expect(find.text('Friend Room'), findsOneWidget);
        expect(find.byKey(const ValueKey('arena_metric_tile_wins')), findsOneWidget);
        expect(find.byKey(const ValueKey('arena_metric_tile_losses')), findsOneWidget);
        expect(find.byKey(const ValueKey('arena_metric_tile_win_rate')), findsOneWidget);
        expect(find.byKey(const ValueKey('arena_metric_tile_net_coins')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('isLoading shows Bento skeleton cleanly without crash', (tester) async {
      await tester.pumpWidget(wrapApp(ArenaStatsScreen(user: testUser, isLoading: true)));
      await tester.pump();

      expect(find.byType(ArenaRankRecordCard), findsNothing);
      expect(find.byType(ArenaPlayDock), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('ArenaMatchHistoryScreen filters and round review', () {
    testWidgets('filters All/Wins/Losses/Draws and opens round review drawer', (tester) async {
      when(() => arenaRepo.getMatchHistory(userId: 'user_1', limit: 50))
          .thenAnswer((_) async => sampleRecords);

      await tester.pumpWidget(wrapApp(ArenaMatchHistoryScreen(user: testUser)));
      await tester.pumpAndSettle();

      expect(find.text('Match History'), findsOneWidget);
      expect(find.text('12W · 4L'), findsOneWidget);
      expect(find.byType(ArenaMatchHistoryTile), findsNWidgets(3));

      await tester.tap(find.text('Wins'));
      await tester.pumpAndSettle();
      expect(find.byType(ArenaMatchHistoryTile), findsOneWidget);
      expect(find.text('Rival Win'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('arena_history_round_chip_0')));
      await tester.pumpAndSettle();
      expect(find.byType(ArenaRoundReviewBox), findsOneWidget);
      expect(find.text('Answer: meticulous'), findsOneWidget);

      await tester.tap(find.text('Losses'));
      await tester.pumpAndSettle();
      expect(find.byType(ArenaMatchHistoryTile), findsOneWidget);
      expect(find.text('Rival Loss'), findsOneWidget);

      await tester.tap(find.text('Draws'));
      await tester.pumpAndSettle();
      expect(find.byType(ArenaMatchHistoryTile), findsOneWidget);
      expect(find.text('Rival Draw'), findsOneWidget);

      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      expect(find.byType(ArenaMatchHistoryTile), findsNWidgets(3));
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows Retry empty card on error and ledger fallback when empty', (tester) async {
      when(() => arenaRepo.getMatchHistory(userId: 'user_1', limit: 50))
          .thenThrow(Exception('network error'));

      final emptyUser = UserEntity(id: 'user_1', email: 'e@vowl.app');
      await tester.pumpWidget(wrapApp(ArenaMatchHistoryScreen(user: emptyUser)));
      await tester.pumpAndSettle();

      expect(find.text('Could Not Load Match History'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      when(() => arenaRepo.getMatchHistory(userId: 'user_1', limit: 50))
          .thenAnswer((_) async => const []);
      await tester.pumpWidget(wrapApp(ArenaMatchHistoryScreen(user: testUser)));
      await tester.pumpAndSettle();

      expect(find.byType(ArenaLedgerMatchCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
