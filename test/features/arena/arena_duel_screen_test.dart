import 'dart:async';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/arena/domain/entities/arena_challenge.dart';
import 'package:vowl/features/arena/domain/entities/arena_duel_session.dart';
import 'package:vowl/features/arena/domain/entities/arena_match_record.dart';
import 'package:vowl/features/arena/domain/entities/arena_rank.dart';
import 'package:vowl/features/arena/domain/repositories/arena_repository.dart';
import 'package:vowl/features/arena/presentation/pages/arena_duel_screen.dart';
import 'package:vowl/features/arena/presentation/pages/arena_match_history_screen.dart';
import 'package:vowl/features/arena/presentation/pages/arena_stats_screen.dart';
import 'package:vowl/features/arena/presentation/utils/arena_refuel_helper.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_ledger_match_card.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_match_history_tile.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/domain/usecases/update_user_coins.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _MockNetworkInfo extends Mock implements NetworkInfo {}

class _MockAdService extends Mock implements AdService {}

class _MockUpdateUserCoins extends Mock implements UpdateUserCoins {}

class _MockSoundService extends Mock implements SoundService {}

class _MockHapticService extends Mock implements HapticService {}

class _ScreenFakeArenaRepository implements ArenaRepository {
  final StreamController<ArenaDuelSession> roomController =
      StreamController<ArenaDuelSession>.broadcast();
  final StreamController<Map<String, dynamic>> rematchController =
      StreamController<Map<String, dynamic>>.broadcast();
  final List<ArenaMatchRecord> savedRecords = [];
  bool acceptRematchCalled = false;
  bool declineRematchCalled = false;
  bool completeMatchCalled = false;
  bool rematchGhostAiCalled = false;

  @override
  Future<ArenaDuelSession> quickMatch({required UserEntity currentUser}) async =>
      throw UnimplementedError();

  @override
  Future<ArenaDuelSession> challengeRivalDirectly({
    required UserEntity currentUser,
    required UserEntity rival,
    required int rivalRank,
  }) async => throw UnimplementedError();

  @override
  Future<ArenaDuelSession> rematchGhostAi({
    required UserEntity currentUser,
    required String previousGuestId,
    required String previousGuestName,
    String? previousGuestPhotoUrl,
    required double previousAccuracy,
    int previousOpponentDuelWins = 0,
  }) async {
    rematchGhostAiCalled = true;
    return ArenaDuelSession(
      roomCode: 'VOWL-AI-REMATCH',
      hostId: currentUser.id,
      hostName: currentUser.safeDisplayName,
      guestId: previousGuestId,
      guestName: previousGuestName,
      guestPhotoUrl: previousGuestPhotoUrl,
      stake: 30,
      pot: 60,
      status: 'in_progress',
      isGhostRival: true,
      ghostAccuracy: previousAccuracy,
      challenges: [_build7Challenges()[1]],
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<ArenaDuelSession> createRoomCode({
    required UserEntity currentUser,
  }) async => throw UnimplementedError();

  @override
  Future<ArenaDuelSession> joinRoom({
    required String roomCode,
    required UserEntity currentUser,
  }) async => throw UnimplementedError();

  @override
  Stream<ArenaDuelSession> listenToRoom(String roomCode) =>
      roomController.stream;

  @override
  Future<void> submitScore({
    required String roomCode,
    required String userId,
    required int score,
    required bool isHost,
    int correctCount = 0,
    int totalTimeMs = 0,
    bool finished = false,
  }) async {}

  @override
  Future<void> updateTypingProgress({
    required String roomCode,
    required String userId,
    required int charactersTyped,
    int roundIndex = 0,
  }) async {}

  @override
  Stream<int> listenToRivalTypingProgress({
    required String roomCode,
    required String rivalId,
    int? roundIndex,
  }) => const Stream.empty();

  @override
  Future<void> sendRematchRequest({
    required String roomCode,
    required String requesterId,
    required String requesterName,
  }) async {}

  @override
  Stream<Map<String, dynamic>> listenToRematchRequest({
    required String roomCode,
  }) => rematchController.stream;

  @override
  Future<ArenaDuelSession> acceptRematch({
    required String originalRoomCode,
    required UserEntity currentUser,
  }) async {
    acceptRematchCalled = true;
    return ArenaDuelSession(
      roomCode: 'VOWL-DUEL-999111',
      hostId: currentUser.id,
      hostName: currentUser.safeDisplayName,
      guestId: 'rival_99',
      guestName: 'LexiconRival',
      status: 'in_progress',
      challenges: _build7Challenges(),
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<ArenaDuelSession> enterAcceptedRematch({
    required String newRoomCode,
    required UserEntity currentUser,
  }) async => throw UnimplementedError();

  @override
  Future<void> declineRematch({required String roomCode}) async {
    declineRematchCalled = true;
  }

  @override
  Future<void> writeMatchHistory({
    required String userId,
    required ArenaMatchRecord record,
  }) async {
    savedRecords.add(record);
  }

  @override
  Future<List<ArenaMatchRecord>> getMatchHistory({
    required String userId,
    int limit = 50,
  }) async => savedRecords;

  @override
  Future<void> completeMatch({
    required String roomCode,
    required UserEntity currentUser,
    required bool isWinner,
    required bool isDraw,
    bool isPerfect = false,
  }) async {
    completeMatchCalled = true;
  }

  @override
  Future<void> forfeitMatch({
    required String roomCode,
    required String userId,
  }) async {}

  @override
  Future<void> refundStake({required String userId}) async {}

  @override
  Future<void> cancelMatchmaking({required String userId}) async {}
}

List<ArenaChallenge> _build7Challenges() {
  return const [
    ArenaChallenge(
      mechanic: ArenaMechanicType.wordSnap,
      id: 'R1_WS',
      prompt: 'Happy',
      correctAnswer: 'glad',
      scrambledLetters: 'DLGA',
      explanation: 'Glad means happy.',
    ),
    ArenaChallenge(
      mechanic: ArenaMechanicType.typeDuel,
      id: 'R2_TD',
      prompt: 'Feeling of triumph',
      correctAnswer: 'win',
      letterCount: 3,
      explanation: 'Win means triumph.',
    ),
    ArenaChallenge(
      mechanic: ArenaMechanicType.rapidJudge,
      id: 'R3_RJ',
      prompt: 'Judge statements',
      correctAnswer: '',
      explanation: 'Grammar rules.',
      rapidItems: [
        RapidJudgeItem(
          sentence: 'She run fast.',
          isCorrect: false,
          rule: 'Use runs.',
        ),
        RapidJudgeItem(
          sentence: 'Dogs bark.',
          isCorrect: true,
          rule: 'Correct.',
        ),
      ],
    ),
    ArenaChallenge(
      mechanic: ArenaMechanicType.sentenceBuild,
      id: 'R4_SB',
      prompt: 'Arrange sentence',
      correctAnswer: 'Birds fly',
      shuffledWords: ['fly', 'Birds'],
      wordCount: 2,
      explanation: 'Simple sentence.',
    ),
    ArenaChallenge(
      mechanic: ArenaMechanicType.spotError,
      id: 'R5_SE',
      prompt: 'Spot the error',
      correctAnswer: 'less',
      sentenceTokens: ['I', 'have', 'less', 'pens'],
      errorTokenIndex: 2,
      errorToken: 'less',
      correctedToken: 'fewer',
      explanation: 'Fewer for countable nouns.',
    ),
    ArenaChallenge(
      mechanic: ArenaMechanicType.mcq,
      id: 'R6_MCQ',
      prompt: 'Synonym of QUICK?',
      correctAnswer: 'Fast',
      options: ['Slow', 'Fast', 'Cold', 'Hard'],
      correctIndex: 1,
      discipline: 'word_clash',
      explanation: 'Fast means quick.',
    ),
    ArenaChallenge(
      mechanic: ArenaMechanicType.speedSpell,
      id: 'R7_SS',
      prompt: 'Opposite of dark',
      correctAnswer: 'light',
      displayMask: 'l_g_t',
      missingLetters: ['i', 'h'],
      missingPositions: [1, 3],
      explanation: 'Light.',
    ),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const testUser = UserEntity(
    id: 'host_user_1',
    email: 'host@vowl.app',
    displayName: 'HostPlayer',
    coins: 120,
    duelWins: 18,
  );

  late _MockAuthBloc mockAuthBloc;
  late _MockNetworkInfo mockNetwork;
  late _ScreenFakeArenaRepository fakeRepo;
  late bool prevLowAnim;

  setUpAll(() async {
    final fontLoader = FontLoader('Outfit');
    for (final path in [
      'assets/fonts/Outfit-Regular.ttf',
      'assets/fonts/Outfit-Bold.ttf',
      'assets/fonts/Outfit-ExtraBold.ttf',
    ]) {
      final file = File(path);
      if (file.existsSync()) {
        final bytes = file.readAsBytesSync();
        fontLoader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
    }
    await fontLoader.load();
  });

  setUp(() async {
    prevLowAnim = VowlMotion.lowAnimationModeOverride.value;
    VowlMotion.lowAnimationModeOverride.value = true;

    await di.sl.reset();
    mockAuthBloc = _MockAuthBloc();
    mockNetwork = _MockNetworkInfo();
    fakeRepo = _ScreenFakeArenaRepository();

    when(() => mockAuthBloc.state)
        .thenReturn(AuthState.authenticated(testUser));
    when(() => mockNetwork.isCurrentlyOffline).thenReturn(false);
    when(() => mockNetwork.onStatusChange)
        .thenAnswer((_) => const Stream.empty());
    when(() => mockNetwork.hasRealConnection).thenAnswer((_) async => true);

    di.sl.registerSingleton<ArenaRepository>(fakeRepo);
    di.sl.registerSingleton<NetworkInfo>(mockNetwork);
  });

  tearDown(() async {
    VowlMotion.lowAnimationModeOverride.value = prevLowAnim;
    await fakeRepo.roomController.close();
    await fakeRepo.rematchController.close();
    await di.sl.reset();
  });

  Widget buildHarness(ArenaDuelSession session) {
    return ScreenUtilInit(
      designSize: const Size(393, 852),
      builder: (_, _) => BlocProvider<AuthBloc>.value(
        value: mockAuthBloc,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: ArenaDuelScreen(initialSession: session),
        ),
      ),
    );
  }

  testWidgets('ArenaDuelScreen plays through all 7 mechanics end-to-end and opens ArenaResultDialog', (
    tester,
  ) async {
    final ghostSession = ArenaDuelSession(
      roomCode: 'VOWL-AI-PENT1',
      hostId: testUser.id,
      hostName: testUser.safeDisplayName,
      guestId: 'computer_medium',
      guestName: 'Computer',
      stake: 30,
      pot: 60,
      status: 'in_progress',
      isGhostRival: true,
      ghostAccuracy: 0.78,
      challenges: _build7Challenges(),
      createdAt: DateTime.now(),
    );

    await tester.pumpWidget(buildHarness(ghostSession));
    await tester.pump();

    // Round 1: Word Snap
    expect(find.text('Round 1 of 7'), findsOneWidget);
    for (final ch in ['G', 'L', 'A', 'D']) {
      final tile = find.text(ch).last;
      await tester.ensureVisible(tile);
      await tester.pump();
      await tester.tap(tile);
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 1700));

    // Round 2: Type Duel (tap in-app keyboard keys -> auto-submits exact answer)
    expect(find.text('Round 2 of 7'), findsOneWidget);
    for (final keyId in ['arena_key_w', 'arena_key_i', 'arena_key_n']) {
      final keyFinder = find.byKey(Key(keyId));
      await tester.ensureVisible(keyFinder);
      await tester.pump();
      await tester.tap(keyFinder);
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 1700));

    // Round 3: Rapid Fire Judge (2 items)
    expect(find.text('Round 3 of 7'), findsOneWidget);
    await tester.ensureVisible(find.text('Wrong'));
    await tester.pump();
    await tester.tap(find.text('Wrong'));
    await tester.pump();
    await tester.ensureVisible(find.text('Correct'));
    await tester.pump();
    await tester.tap(find.text('Correct'));
    await tester.pump(const Duration(milliseconds: 1700));

    // Round 4: Sentence Build
    expect(find.text('Round 4 of 7'), findsOneWidget);
    for (final word in ['Birds', 'fly']) {
      final chip = find.text(word).last;
      await tester.ensureVisible(chip);
      await tester.pump();
      await tester.tap(chip);
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 1700));

    // Round 5: Spot the Error
    expect(find.text('Round 5 of 7'), findsOneWidget);
    await tester.ensureVisible(find.text('less'));
    await tester.pump();
    await tester.tap(find.text('less'));
    await tester.pump(const Duration(milliseconds: 1700));

    // Round 6: MCQ Classic
    expect(find.text('Round 6 of 7'), findsOneWidget);
    await tester.ensureVisible(find.text('Fast'));
    await tester.pump();
    await tester.tap(find.text('Fast'));
    await tester.pump(const Duration(milliseconds: 1700));

    // Round 7: Speed Spell (2 blanks -> tap in-app keyboard keys -> auto-submits)
    expect(find.text('Round 7 of 7'), findsOneWidget);
    for (final keyId in ['arena_key_i', 'arena_key_h']) {
      final keyFinder = find.byKey(Key(keyId));
      await tester.ensureVisible(keyFinder);
      await tester.pump();
      await tester.tap(keyFinder);
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 1700));

    // Advance past finalization suspense delay (1400ms) + allow Ghost timers to settle
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump();

    expect(fakeRepo.completeMatchCalled, isTrue);
    expect(fakeRepo.savedRecords.length, 1);
    expect(fakeRepo.savedRecords.first.rounds.length, 7);
    expect(find.text('Round breakdown'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('ArenaDuelScreen displays incoming live PvP rematch overlay and accepts cleanly', (
    tester,
  ) async {
    final liveSession = ArenaDuelSession(
      roomCode: 'VOWL-DUEL-555555',
      hostId: testUser.id,
      hostName: testUser.safeDisplayName,
      guestId: 'rival_99',
      guestName: 'LexiconRival',
      status: 'completed',
      isGhostRival: false,
      hostScore: 500,
      guestScore: 420,
      hostCorrectCount: 7,
      guestCorrectCount: 5,
      challenges: _build7Challenges(),
      createdAt: DateTime.now(),
    );

    await tester.pumpWidget(buildHarness(liveSession));
    await tester.pump();

    // Emit incoming rematch request from rival
    fakeRepo.rematchController.add({
      'status': 'pending',
      'requesterId': 'rival_99',
      'requesterName': 'LexiconRival',
    });
    await tester.pump();

    expect(find.text('LexiconRival wants a rematch'), findsOneWidget);

    await tester.tap(find.text('Accept (30 coins)'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(fakeRepo.acceptRematchCalled, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('ArenaDuelScreen declines rematch cleanly when rival has insufficient coins', (
    tester,
  ) async {
    const brokeUser = UserEntity(
      id: 'host_user_1',
      email: 'host@vowl.app',
      displayName: 'HostPlayer',
      coins: 10,
      duelWins: 5,
    );
    when(() => mockAuthBloc.state)
        .thenReturn(AuthState.authenticated(brokeUser));

    final liveSession = ArenaDuelSession(
      roomCode: 'VOWL-DUEL-666666',
      hostId: brokeUser.id,
      hostName: brokeUser.safeDisplayName,
      guestId: 'rival_99',
      guestName: 'LexiconRival',
      status: 'completed',
      isGhostRival: false,
      hostScore: 500,
      guestScore: 420,
      challenges: _build7Challenges(),
      createdAt: DateTime.now(),
    );

    await tester.pumpWidget(buildHarness(liveSession));
    await tester.pump();

    fakeRepo.rematchController.add({
      'status': 'pending',
      'requesterId': 'rival_99',
      'requesterName': 'LexiconRival',
    });
    await tester.pump();

    await tester.tap(find.text('Accept (30 coins)'));
    await tester.pump(const Duration(milliseconds: 50));

    // Must NOT try to accept or stall requester — auto-declines instead
    expect(fakeRepo.acceptRematchCalled, isFalse);
    expect(fakeRepo.declineRematchCalled, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('ArenaDuelScreen enters rounds directly with zero blocking intro popup even when animations are enabled', (
    tester,
  ) async {
    VowlMotion.lowAnimationModeOverride.value = false;

    final ghostSession = ArenaDuelSession(
      roomCode: 'VOWL-AI-INTRO1',
      hostId: testUser.id,
      hostName: testUser.safeDisplayName,
      guestId: 'computer_easy',
      guestName: 'Computer',
      stake: 30,
      pot: 60,
      status: 'in_progress',
      isGhostRival: true,
      ghostAccuracy: 0.65,
      challenges: _build7Challenges(),
      createdAt: DateTime.now(),
    );

    await tester.pumpWidget(buildHarness(ghostSession));
    await tester.pump();

    expect(find.text('Tap anywhere to start'), findsNothing);
    expect(find.byType(AppBar), findsNothing);
    expect(find.text('1v1 Match'), findsOneWidget);
    expect(find.text('Round 1 of 7'), findsOneWidget);
    expect(find.text('Unscramble the letters'), findsOneWidget);
    expect(find.text('Happy'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('ArenaStatsScreen displays rich ArenaMatchHistoryTile & Join/Invite dock actions', (
    tester,
  ) async {
    fakeRepo.savedRecords.add(
      ArenaMatchRecord(
        id: 'REC_HUB_1',
        roomCode: 'VOWL-DUEL-777',
        opponentName: 'AthenaPro',
        opponentRank: ArenaRank.gladiator,
        result: 'win',
        myScore: 610,
        rivalScore: 490,
        myCorrectCount: 6,
        rivalCorrectCount: 5,
        rounds: const [
          ArenaRoundResult(
            mechanic: ArenaMechanicType.wordSnap,
            isCorrect: true,
            myTimeMs: 3100,
            myPoints: 80,
          ),
        ],
        timestamp: DateTime.now(),
      ),
    );

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(393, 852),
        minTextAdapt: true,
        builder: (_, _) => BlocProvider<AuthBloc>.value(
          value: mockAuthBloc,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ArenaStatsScreen(user: testUser),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Play Arena Duel'), findsOneWidget);
    expect(find.text('Join'), findsOneWidget);
    expect(find.text('Invite'), findsOneWidget);
    final playButtonText = tester.renderObject<RenderParagraph>(
      find.text('Play Arena Duel'),
    );
    expect(playButtonText.didExceedMaxLines, isFalse);
    expect(find.byType(ArenaMatchHistoryTile), findsOneWidget);
    expect(find.text('AthenaPro'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('ArenaStatsScreen falls back cleanly on coinHistory and opens ArenaMatchHistoryScreen on card tap', (
    tester,
  ) async {
    final now = DateTime.now();
    final ledgerUser = testUser.copyWith(
      coinHistory: [
        {
          'titleKey': 'coin_history.arena_duel_win',
          'amount': 50,
          'isEarned': true,
          'date': now.subtract(const Duration(minutes: 10)).toIso8601String(),
        },
        {
          'titleKey': 'coin_history.arena_duel_stake',
          'amount': -30,
          'isEarned': false,
          'date': now.subtract(const Duration(minutes: 11)).toIso8601String(),
        },
        {
          'titleKey': 'coin_history.arena_duel_consolation',
          'amount': 10,
          'isEarned': true,
          'date': now.subtract(const Duration(hours: 2)).toIso8601String(),
        },
      ],
    );
    when(() => mockAuthBloc.state)
        .thenReturn(AuthState.authenticated(ledgerUser));

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(393, 852),
        minTextAdapt: true,
        builder: (_, _) => BlocProvider<AuthBloc>.value(
          value: mockAuthBloc,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: ArenaStatsScreen(user: ledgerUser),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ArenaLedgerMatchCard), findsNWidgets(2));
    expect(find.text('Victory'), findsOneWidget);
    expect(find.text('Defeat'), findsOneWidget);
    expect(find.text('Match Entry'), findsNothing);

    await tester.ensureVisible(find.text('Defeat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Defeat'));
    await tester.pumpAndSettle();

    expect(find.byType(ArenaMatchHistoryScreen), findsOneWidget);
    expect(find.text('No Match History Yet'), findsNothing);
    expect(
      find.text('Entry: 30 coins  ·  Reward: +10 coins  ·  Net: -20 coins'),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('ArenaMatchHistoryScreen merges rich records and deduplicates overlapping coinHistory entries', (
    tester,
  ) async {
    final now = DateTime.now();
    fakeRepo.savedRecords.add(
      ArenaMatchRecord(
        id: 'REC_RICH_1',
        roomCode: 'VOWL-AI-456789',
        opponentName: 'LexiconBot',
        opponentRank: ArenaRank.gladiator,
        isGhostRival: true,
        result: 'win',
        myScore: 550,
        rivalScore: 440,
        myCorrectCount: 7,
        rivalCorrectCount: 5,
        rounds: const [],
        timestamp: now.subtract(const Duration(seconds: 20)),
      ),
    );

    final mixedUser = testUser.copyWith(
      coinHistory: [
        {
          'titleKey': 'coin_history.arena_duel_win',
          'amount': 50,
          'isEarned': true,
          'date': now.subtract(const Duration(seconds: 15)).toIso8601String(),
        },
        {
          'titleKey': 'coin_history.arena_duel_consolation',
          'amount': 10,
          'isEarned': true,
          'date': now.subtract(const Duration(days: 2)).toIso8601String(),
        },
      ],
    );

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(393, 852),
        minTextAdapt: true,
        builder: (_, _) => MaterialApp(
          theme: AppTheme.lightTheme,
          home: ArenaMatchHistoryScreen(user: mixedUser),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ArenaMatchHistoryTile), findsOneWidget);
    expect(find.text('LexiconBot'), findsOneWidget);
    expect(find.text('Earlier Coin-Ledger Matches'), findsOneWidget);
    expect(find.byType(ArenaLedgerMatchCard), findsOneWidget);
    expect(find.text('Defeat'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('ArenaStatsScreen play dock displays full CTA label without ellipsis on 360px phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(393, 852),
        minTextAdapt: true,
        builder: (_, _) => BlocProvider<AuthBloc>.value(
          value: mockAuthBloc,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ArenaStatsScreen(user: testUser),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final playButtonText = tester.renderObject<RenderParagraph>(
      find.text('Play Arena Duel'),
    );
    expect(playButtonText.didExceedMaxLines, isFalse);
    expect(find.text('Join'), findsOneWidget);
    expect(find.text('Invite'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets(
    'ArenaDuelScreen gates exit interstitial for free users only and bypasses all ads for VIP',
    (tester) async {
      final mockAdService = _MockAdService();
      when(() => mockAdService.recordLevelCompletion()).thenReturn(true);
      when(
        () => mockAdService.showInterstitialAd(
          isPremium: any(named: 'isPremium'),
          onDismissed: any(named: 'onDismissed'),
          force: any(named: 'force'),
        ),
      ).thenAnswer((inv) {
        (inv.namedArguments[#onDismissed] as VoidCallback)();
      });
      di.sl.registerSingleton<AdService>(mockAdService);

      // 1. Free user completes 1-round match & taps Back to Arena -> triggers exit interstitial
      final freeSession = ArenaDuelSession(
        roomCode: 'VOWL-AI-AD1',
        hostId: testUser.id,
        hostName: testUser.safeDisplayName,
        guestId: 'computer_easy',
        guestName: 'Computer',
        stake: 30,
        pot: 60,
        status: 'in_progress',
        isGhostRival: true,
        ghostAccuracy: 0.65,
        challenges: [_build7Challenges()[1]], // Type Duel ('win')
        createdAt: DateTime.now(),
      );

      await tester.pumpWidget(buildHarness(freeSession));
      await tester.pump();
      for (final keyId in ['arena_key_w', 'arena_key_i', 'arena_key_n']) {
        final keyFinder = find.byKey(Key(keyId));
        await tester.ensureVisible(keyFinder);
        await tester.pump();
        await tester.tap(keyFinder);
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 1700));
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Double Coins'), findsOneWidget);
      expect(find.text('+60 coins'), findsNWidgets(2));
      final backToArena = find.text('Back to Arena');
      await tester.ensureVisible(backToArena);
      await tester.pump();
      await tester.tap(backToArena);
      await tester.pump();

      verify(() => mockAdService.recordLevelCompletion()).called(1);
      verify(
        () => mockAdService.showInterstitialAd(
          isPremium: false,
          onDismissed: any(named: 'onDismissed'),
          force: any(named: 'force'),
        ),
      ).called(1);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));

      // 2. VIP user completes match -> zero ad CTAs and zero interstitials on exit
      reset(mockAdService);
      when(() => mockAuthBloc.state).thenReturn(
        AuthState.authenticated(testUser.copyWith(isPremium: true)),
      );
      await tester.pumpWidget(buildHarness(freeSession));
      await tester.pump();
      for (final keyId in ['arena_key_w', 'arena_key_i', 'arena_key_n']) {
        final keyFinder = find.byKey(Key(keyId));
        await tester.ensureVisible(keyFinder);
        await tester.pump();
        await tester.tap(keyFinder);
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 1700));
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Double Coins'), findsNothing);
      expect(find.text('Get 20 Coins Back'), findsNothing);
      final vipBackToArena = find.text('Back to Arena');
      await tester.ensureVisible(vipBackToArena);
      await tester.pump();
      await tester.tap(vipBackToArena);
      await tester.pump();

      verifyNever(() => mockAdService.recordLevelCompletion());
      verifyNever(
        () => mockAdService.showInterstitialAd(
          isPremium: any(named: 'isPremium'),
          onDismissed: any(named: 'onDismissed'),
          force: any(named: 'force'),
        ),
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    },
  );

  testWidgets(
    'ArenaDuelScreen post-match rewarded ad awards bonus coins and skips duplicate exit interstitial',
    (tester) async {
      registerFallbackValue(const UpdateUserCoinsParams(amountChange: 0));
      final mockAdService = _MockAdService();
      final mockUpdateCoins = _MockUpdateUserCoins();

      when(() => mockAdService.recordLevelCompletion()).thenReturn(true);
      when(
        () => mockAdService.showRewardedAd(
          context: any(named: 'context'),
          isPremium: any(named: 'isPremium'),
          onUserEarnedReward: any(named: 'onUserEarnedReward'),
          onDismissed: any(named: 'onDismissed'),
        ),
      ).thenAnswer((inv) async {
        final onEarned =
            inv.namedArguments[#onUserEarnedReward] as Function(RewardItem);
        final onDismissed = inv.namedArguments[#onDismissed] as VoidCallback;
        onEarned(RewardItem(1, 'coins'));
        onDismissed();
      });
      when(() => mockUpdateCoins(any()))
          .thenAnswer((_) async => const Right(null));

      di.sl.registerSingleton<AdService>(mockAdService);
      di.sl.registerSingleton<UpdateUserCoins>(mockUpdateCoins);

      final freeSession = ArenaDuelSession(
        roomCode: 'VOWL-AI-AD2',
        hostId: testUser.id,
        hostName: testUser.safeDisplayName,
        guestId: 'computer_easy',
        guestName: 'Computer',
        stake: 30,
        pot: 60,
        status: 'in_progress',
        isGhostRival: true,
        ghostAccuracy: 0.65,
        challenges: [_build7Challenges()[1]],
        createdAt: DateTime.now(),
      );

      await tester.pumpWidget(buildHarness(freeSession));
      await tester.pump();
      for (final keyId in ['arena_key_w', 'arena_key_i', 'arena_key_n']) {
        final keyFinder = find.byKey(Key(keyId));
        await tester.ensureVisible(keyFinder);
        await tester.pump();
        await tester.tap(keyFinder);
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 1700));
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump(const Duration(seconds: 1));

      final adCta = find.text('Double Coins');
      expect(adCta, findsOneWidget);
      expect(find.text('+60 coins'), findsNWidgets(2));
      await tester.ensureVisible(adCta);
      await tester.pump();
      await tester.tap(adCta);
      await tester.pump();

      verify(
        () => mockUpdateCoins(
          const UpdateUserCoinsParams(
            amountChange: 60,
            title: 'coin_history.arena_duel_ad_bonus',
            isEarned: true,
          ),
        ),
      ).called(1);
      verify(
        () => mockAuthBloc.add(
          const AuthCoinsAwardedOptimistic(
            amount: 60,
            titleKey: 'coin_history.arena_duel_ad_bonus',
          ),
        ),
      ).called(1);
      expect(find.text('Bonus Claimed (+60 coins)'), findsOneWidget);

      final backToArena = find.text('Back to Arena');
      await tester.ensureVisible(backToArena);
      await tester.pump();
      await tester.tap(backToArena);
      await tester.pump();

      verify(() => mockAdService.recordLevelCompletion()).called(1);
      verifyNever(
        () => mockAdService.showInterstitialAd(
          isPremium: any(named: 'isPremium'),
          onDismissed: any(named: 'onDismissed'),
          force: any(named: 'force'),
        ),
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    },
  );

  testWidgets(
    'ArenaDuelScreen Rematch bypasses interstitial ad and recordLevelCompletion',
    (tester) async {
      final mockAdService = _MockAdService();
      di.sl.registerSingleton<AdService>(mockAdService);

      final aiSession = ArenaDuelSession(
        roomCode: 'VOWL-AI-REMATCH1',
        hostId: testUser.id,
        hostName: testUser.safeDisplayName,
        guestId: 'computer_easy',
        guestName: 'Computer',
        stake: 30,
        pot: 60,
        status: 'in_progress',
        isGhostRival: true,
        ghostAccuracy: 0.65,
        challenges: [_build7Challenges()[1]],
        createdAt: DateTime.now(),
      );

      await tester.pumpWidget(buildHarness(aiSession));
      await tester.pump();
      for (final keyId in ['arena_key_w', 'arena_key_i', 'arena_key_n']) {
        final keyFinder = find.byKey(Key(keyId));
        await tester.ensureVisible(keyFinder);
        await tester.pump();
        await tester.tap(keyFinder);
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 1700));
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump(const Duration(seconds: 1));

      final rematchBtn = find.text('Rematch (30 coins)');
      expect(rematchBtn, findsOneWidget);
      await tester.ensureVisible(rematchBtn);
      await tester.pump();
      await tester.tap(rematchBtn);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(fakeRepo.rematchGhostAiCalled, isTrue);
      verifyNever(() => mockAdService.recordLevelCompletion());
      verifyNever(
        () => mockAdService.showInterstitialAd(
          isPremium: any(named: 'isPremium'),
          onDismissed: any(named: 'onDismissed'),
          force: any(named: 'force'),
        ),
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    },
  );

  testWidgets(
    'ArenaDuelScreen defeat recovery ad credits +20 coins back and Back to Arena exits cleanly',
    (tester) async {
      registerFallbackValue(const UpdateUserCoinsParams(amountChange: 0));
      final mockAdService = _MockAdService();
      final mockUpdateCoins = _MockUpdateUserCoins();

      when(() => mockAdService.recordLevelCompletion()).thenReturn(true);
      when(
        () => mockAdService.showRewardedAd(
          context: any(named: 'context'),
          isPremium: any(named: 'isPremium'),
          onUserEarnedReward: any(named: 'onUserEarnedReward'),
          onDismissed: any(named: 'onDismissed'),
        ),
      ).thenAnswer((inv) async {
        final onEarned =
            inv.namedArguments[#onUserEarnedReward] as Function(RewardItem);
        final onDismissed = inv.namedArguments[#onDismissed] as VoidCallback;
        onEarned(RewardItem(1, 'coins'));
        onDismissed();
      });
      when(() => mockUpdateCoins(any()))
          .thenAnswer((_) async => const Right(null));

      di.sl.registerSingleton<AdService>(mockAdService);
      di.sl.registerSingleton<UpdateUserCoins>(mockUpdateCoins);

      final defeatSession = ArenaDuelSession(
        roomCode: 'VOWL-AI-LOSS20',
        hostId: testUser.id,
        hostName: testUser.safeDisplayName,
        guestId: 'computer_hard',
        guestName: 'Computer',
        stake: 30,
        pot: 60,
        status: 'in_progress',
        isGhostRival: true,
        ghostAccuracy: 1.0,
        challenges: [_build7Challenges()[5]],
        createdAt: DateTime.now(),
      );

      await tester.pumpWidget(buildHarness(defeatSession));
      await tester.pump();
      // Tap a wrong MCQ option ('Slow') so Ghost AI ('computer_hard') wins 1-0.
      final wrongOption = find.text('Slow');
      await tester.ensureVisible(wrongOption);
      await tester.pump();
      await tester.tap(wrongOption);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1700));
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump(const Duration(seconds: 2));

      expect(find.text('Defeat'), findsOneWidget);
      final recoveryCta = find.text('Get 20 Coins Back');
      expect(recoveryCta, findsOneWidget);
      expect(find.text('+20 coins'), findsOneWidget);

      await tester.ensureVisible(recoveryCta);
      await tester.pump();
      await tester.tap(recoveryCta);
      await tester.pump();

      verify(
        () => mockUpdateCoins(
          const UpdateUserCoinsParams(
            amountChange: 20,
            title: 'coin_history.arena_duel_ad_bonus',
            isEarned: true,
          ),
        ),
      ).called(1);
      expect(find.text('Bonus Claimed (+20 coins)'), findsOneWidget);

      final backToArena = find.text('Back to Arena');
      await tester.ensureVisible(backToArena);
      await tester.pump();
      await tester.tap(backToArena);
      await tester.pump();

      verify(() => mockAdService.recordLevelCompletion()).called(1);
      verifyNever(
        () => mockAdService.showInterstitialAd(
          isPremium: any(named: 'isPremium'),
          onDismissed: any(named: 'onDismissed'),
          force: any(named: 'force'),
        ),
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    },
  );

  testWidgets(
    'ArenaRefuelHelper credits +30 coins and fires onSuccess only after ad dismissal',
    (tester) async {
      registerFallbackValue(const UpdateUserCoinsParams(amountChange: 0));
      final mockAdService = _MockAdService();
      final mockUpdateCoins = _MockUpdateUserCoins();

      late Function(RewardItem) capturedOnEarned;
      late VoidCallback capturedOnDismissed;

      when(
        () => mockAdService.showRewardedAd(
          context: any(named: 'context'),
          isPremium: any(named: 'isPremium'),
          onUserEarnedReward: any(named: 'onUserEarnedReward'),
          onDismissed: any(named: 'onDismissed'),
        ),
      ).thenAnswer((inv) async {
        capturedOnEarned =
            inv.namedArguments[#onUserEarnedReward] as Function(RewardItem);
        capturedOnDismissed = inv.namedArguments[#onDismissed] as VoidCallback;
      });
      when(() => mockUpdateCoins(any()))
          .thenAnswer((_) async => const Right(null));

      di.sl.registerSingleton<AdService>(mockAdService);
      di.sl.registerSingleton<UpdateUserCoins>(mockUpdateCoins);

      late BuildContext capturedContext;
      await tester.pumpWidget(
        BlocProvider<AuthBloc>.value(
          value: mockAuthBloc,
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (ctx) {
                  capturedContext = ctx;
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        ),
      );

      var onSuccessCalled = false;
      final futureResult = ArenaRefuelHelper.refuelCoins(
        context: capturedContext,
        user: testUser.copyWith(coins: 10),
        onSuccess: () => onSuccessCalled = true,
      );
      await tester.pump();

      // Fire reward while fullscreen ad is still visible: must NOT credit or navigate yet.
      capturedOnEarned(RewardItem(1, 'coins'));
      await tester.pump();
      verifyNever(() => mockUpdateCoins(any()));
      expect(onSuccessCalled, isFalse);

      // Now dismiss the fullscreen ad -> credits +30 and triggers onSuccess.
      capturedOnDismissed();
      final result = await futureResult;
      await tester.pump();

      expect(result, isTrue);
      expect(onSuccessCalled, isTrue);
      verify(
        () => mockUpdateCoins(
          const UpdateUserCoinsParams(
            amountChange: 30,
            title: 'Arena Refuel',
            isEarned: true,
          ),
        ),
      ).called(1);
    },
  );

  testWidgets(
    'ArenaDuelScreen avoids duplicate clash/countdown when pre-matched and plays duel Go chime cleanly',
    (tester) async {
      final mockSound = _MockSoundService();
      final mockHaptic = _MockHapticService();
      when(() => mockSound.precacheArenaSounds()).thenAnswer((_) async {});
      when(() => mockSound.playArenaMatchFound()).thenAnswer((_) async {});
      when(() => mockSound.playArenaCountdown()).thenAnswer((_) async {});
      when(() => mockSound.playArenaStartGo()).thenAnswer((_) async {});
      when(() => mockSound.playArenaFirstBlood()).thenAnswer((_) async {});
      when(() => mockSound.playArenaTick()).thenAnswer((_) async {});
      when(() => mockSound.playCorrect(comboStep: any(named: 'comboStep')))
          .thenAnswer((_) async {});
      when(() => mockSound.playWrong()).thenAnswer((_) async {});
      when(() => mockSound.playArenaVictory()).thenAnswer((_) async {});
      when(() => mockHaptic.heavy()).thenAnswer((_) async {});
      when(() => mockHaptic.selection()).thenAnswer((_) async {});
      when(() => mockHaptic.light()).thenAnswer((_) async {});
      when(() => mockHaptic.success()).thenAnswer((_) async {});
      when(() => mockHaptic.warning()).thenAnswer((_) async {});

      di.sl.registerSingleton<SoundService>(mockSound);
      di.sl.registerSingleton<HapticService>(mockHaptic);

      final preMatchedSession = ArenaDuelSession(
        roomCode: 'VOWL-PREMATCH',
        hostId: testUser.id,
        hostName: testUser.safeDisplayName,
        guestId: 'computer_easy',
        guestName: 'Computer',
        stake: 30,
        pot: 60,
        status: 'in_progress',
        isGhostRival: true,
        ghostAccuracy: 0.6,
        challenges: [_build7Challenges().first],
        createdAt: DateTime.now(),
      );

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(393, 852),
          builder: (_, _) => BlocProvider<AuthBloc>.value(
            value: mockAuthBloc,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: ArenaDuelScreen(
                initialSession: preMatchedSession,
                hasPlayedPreMatchAudio: true,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      verify(() => mockSound.precacheArenaSounds()).called(1);
      verify(() => mockSound.playArenaStartGo()).called(1);
      verifyNever(() => mockSound.playArenaMatchFound());
      verifyNever(() => mockSound.playArenaCountdown());

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    },
  );

  test(
    'ArenaStatsScreen.calculateDailyDuelsPlayedToday counts draws and Day-1 multi-match counts accurately',
    () {
      final now = DateTime.now();
      final dayOneMultiUser = testUser.copyWith(
        duelWins: 2,
        duelLosses: 0,
        dailyDuelsPlayedToday: 2,
        lastDuelDate: now,
        coinHistory: const [],
      );
      expect(
        ArenaStatsScreen.calculateDailyDuelsPlayedToday(dayOneMultiUser),
        equals(2),
      );

      final drawHistoryUser = testUser.copyWith(
        coinHistory: [
          {
            'titleKey': 'coin_history.arena_duel_draw',
            'amount': 30,
            'isEarned': true,
            'date': now.toIso8601String(),
          },
          {
            'titleKey': 'coin_history.arena_duel_win',
            'amount': 50,
            'isEarned': true,
            'date': now.toIso8601String(),
          },
        ],
      );
      expect(
        ArenaStatsScreen.calculateDailyDuelsPlayedToday(drawHistoryUser),
        equals(2),
      );
    },
  );

  testWidgets(
    'ArenaStatsScreen renders clean coin economy, equal metric rows, zero ellipsis, and Midnight/320dp safety',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(393, 852),
          minTextAdapt: true,
          builder: (_, _) => BlocProvider<AuthBloc>.value(
            value: mockAuthBloc,
            child: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 568),
                textScaler: TextScaler.linear(1.3),
              ),
              child: MaterialApp(
                themeMode: ThemeMode.dark,
                darkTheme: AppTheme.darkTheme.copyWith(
                  scaffoldBackgroundColor: Colors.black,
                ),
                home: const ArenaStatsScreen(user: testUser),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Entry'), findsOneWidget);
      expect(find.text('Win / Perfect'), findsOneWidget);
      expect(find.text('Consolation'), findsOneWidget);
      expect(find.text('R1 Snap'), findsNothing);

      // Metric tiles & dock labels must never truncate with ellipsis
      for (final label in [
        'Wins',
        'Losses',
        'Win Rate',
        'Played Today',
        'Play Arena Duel',
        'Join',
        'Invite',
      ]) {
        final w = tester.widget<Text>(find.text(label));
        expect(w.overflow, isNot(TextOverflow.ellipsis));
      }

      // All 4 metric tile cards share exact identical width and height across both rows
      final tileKeys = [
        const ValueKey('arena_metric_tile_wins'),
        const ValueKey('arena_metric_tile_losses'),
        const ValueKey('arena_metric_tile_win_rate'),
        const ValueKey('arena_metric_tile_played_today'),
      ];
      final tileSizes = tileKeys.map((k) => tester.getSize(find.byKey(k))).toList();
      for (final size in tileSizes) {
        expect(size.width, closeTo(tileSizes.first.width, 0.5));
        expect(size.height, closeTo(tileSizes.first.height, 0.5));
      }

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets(
    'ArenaStatsScreen recent match renders all 7 round chips on 1 single row with uniform width & height',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      fakeRepo.savedRecords.add(
        ArenaMatchRecord(
          id: 'REC_7ROUNDS',
          roomCode: 'VOWL-7R',
          opponentName: 'Luna',
          opponentRank: ArenaRank.champion,
          result: 'win',
          myScore: 680,
          rivalScore: 520,
          myCorrectCount: 6,
          rivalCorrectCount: 5,
          rounds: const [
            ArenaRoundResult(
              mechanic: ArenaMechanicType.wordSnap,
              isCorrect: true,
              myTimeMs: 2100,
              myPoints: 90,
            ),
            ArenaRoundResult(
              mechanic: ArenaMechanicType.typeDuel,
              isCorrect: true,
              myTimeMs: 3200,
              myPoints: 95,
            ),
            ArenaRoundResult(
              mechanic: ArenaMechanicType.rapidJudge,
              isCorrect: true,
              myTimeMs: 4800,
              myPoints: 100,
              rapidCorrectItems: 5,
              rapidTotalItems: 6,
            ),
            ArenaRoundResult(
              mechanic: ArenaMechanicType.sentenceBuild,
              isCorrect: false,
              myTimeMs: 6500,
              myPoints: 0,
            ),
            ArenaRoundResult(
              mechanic: ArenaMechanicType.spotError,
              isCorrect: true,
              myTimeMs: 3900,
              myPoints: 85,
            ),
            ArenaRoundResult(
              mechanic: ArenaMechanicType.mcq,
              isCorrect: true,
              myTimeMs: 2400,
              myPoints: 95,
            ),
            ArenaRoundResult(
              mechanic: ArenaMechanicType.speedSpell,
              isCorrect: true,
              myTimeMs: 4100,
              myPoints: 100,
            ),
          ],
          timestamp: DateTime.now(),
        ),
      );

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(393, 852),
          minTextAdapt: true,
          builder: (_, _) => BlocProvider<AuthBloc>.value(
            value: mockAuthBloc,
            child: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 568),
                textScaler: TextScaler.linear(1.3),
              ),
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                home: const ArenaStatsScreen(user: testUser),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('arena_history_round_chip_0')),
        120.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      final chipKeys = List.generate(
        7,
        (i) => ValueKey('arena_history_round_chip_$i'),
      );
      final chipTopYs = chipKeys
          .map((k) => tester.getTopLeft(find.byKey(k)).dy)
          .toList();
      final chipSizes = chipKeys.map((k) => tester.getSize(find.byKey(k))).toList();

      for (int i = 0; i < 7; i++) {
        // Single row ("1 section"): all 7 chips share exact top Y coordinate
        expect(chipTopYs[i], closeTo(chipTopYs.first, 0.5));
        // Uniform size: all 7 chips have identical width and height
        expect(chipSizes[i].width, closeTo(chipSizes.first.width, 0.5));
        expect(chipSizes[i].height, closeTo(chipSizes.first.height, 0.5));
      }

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );
}
