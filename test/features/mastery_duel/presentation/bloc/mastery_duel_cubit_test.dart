import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/mastery_duel/data/adapters/mastery_question_adapter.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_bot_profile.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_game_status.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_question.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_result.dart';
import 'package:vowl/features/mastery_duel/domain/repositories/mastery_duel_repository.dart';
import 'package:vowl/features/mastery_duel/presentation/bloc/mastery_duel_cubit.dart';
import 'package:vowl/features/mastery_duel/presentation/bloc/mastery_duel_state.dart';

class _MockRepo extends Mock implements MasteryDuelRepository {}

class _MockNetworkInfo extends Mock implements NetworkInfo {}

class _FakeRandom implements Random {
  final double fixedDouble;
  final int fixedInt;
  _FakeRandom({required this.fixedDouble, this.fixedInt = 0});

  @override
  bool nextBool() => fixedDouble < 0.5;

  @override
  double nextDouble() => fixedDouble;

  @override
  int nextInt(int max) => fixedInt % max;
}

List<MasteryDuelQuestion> _sampleQuestions(int count) {
  return List.generate(
    count,
    (i) => MasteryDuelQuestion(
      id: 'q_$i',
      gameTypeName: 'idioms',
      level: 1,
      prompt: 'Question $i?',
      options: const ['Correct', 'Wrong1', 'Wrong2', 'Wrong3'],
      correctIndex: 0,
      explanation: 'Explanation $i',
    ),
  );
}

void main() {
  late _MockRepo repo;
  late _MockNetworkInfo networkInfo;

  const user = UserEntity(
    id: 'u1',
    email: 'u1@vowl.app',
    displayName: 'Player',
    completedLevels: {'idioms': [1, 2]},
  );

  setUpAll(() {
    registerFallbackValue(user);
    registerFallbackValue(
      const MasteryDuelResult(
        categoryId: 'vocabulary',
        gameKey: 'idioms',
        outcome: MasteryDuelOutcome.win,
        isKnockout: false,
        playerScore: 0,
        botScore: 0,
        playerLives: 3,
        botLives: 3,
        playerTotalTimeMs: 0,
        botTotalTimeMs: 0,
        coinsAwarded: 0,
        coinsQueued: 0,
        dailyCapReached: false,
        isNewBest: false,
        earnedCrown: false,
        reviews: [],
      ),
    );
  });

  setUp(() {
    repo = _MockRepo();
    networkInfo = _MockNetworkInfo();
    when(() => networkInfo.isConnected).thenAnswer((_) async => true);
    when(() => repo.getWinStreak(any())).thenAnswer((_) async => 0);
    when(
      () => repo.recordMatchResult(
        user: any(named: 'user'),
        rawResult: any(named: 'rawResult'),
        canCreditCoinsOnlineNow: any(named: 'canCreditCoinsOnlineNow'),
      ),
    ).thenAnswer(
      (inv) async =>
          (inv.namedArguments[#rawResult] as MasteryDuelResult).copyWith(
            coinsAwarded: 5,
            earnedCrown: true,
          ),
    );
  });

  test('player triggers 3-Lives KO win when bot misses 3 rounds', () async {
    when(
      () => repo.loadDuelQuestions(
        user: any(named: 'user'),
        categoryId: any(named: 'categoryId'),
        gameType: any(named: 'gameType'),
        tier: any(named: 'tier'),
        random: any(named: 'random'),
      ),
    ).thenAnswer((_) async => _sampleQuestions(5));

    // fixedDouble = 0.99 > bot accuracy (0.65) -> bot always answers wrong!
    final cubit = MasteryDuelCubit(
      repository: repo,
      networkInfo: networkInfo,
      random: _FakeRandom(fixedDouble: 0.99, fixedInt: 1),
      roundDuration: const Duration(seconds: 10),
      revealDuration: const Duration(milliseconds: 20),
      introDuration: Duration.zero,
    );

    await cubit.startDuel(
      user: user,
      categoryId: 'vocabulary',
      gameTitle: 'Idioms',
      gameType: GameSubtype.idioms,
    );

    expect(cubit.state, isA<MasteryDuelPlaying>());

    final finishedFuture = cubit.stream.firstWhere(
      (s) => s is MasteryDuelFinished,
    );
    for (int round = 0; round < 3; round++) {
      await cubit.submitAnswer(0); // Player answers right
      if (round < 2) {
        await cubit.stream.firstWhere(
          (s) =>
              s is MasteryDuelPlaying &&
              !s.roundRevealing &&
              s.currentIndex == round + 1,
        );
      }
    }
    await finishedFuture;

    expect(cubit.state, isA<MasteryDuelFinished>());
    final finished = cubit.state as MasteryDuelFinished;
    expect(finished.result.outcome, MasteryDuelOutcome.win);
    expect(finished.result.isKnockout, isTrue);
    expect(finished.result.botLives, 0);
    expect(finished.result.playerLives, 3);
    expect(finished.result.coinsAwarded, 5);

    await cubit.close();
  });

  test('player loses by KO after 3 wrong answers and emits clean state', () async {
    when(
      () => repo.loadDuelQuestions(
        user: any(named: 'user'),
        categoryId: any(named: 'categoryId'),
        gameType: any(named: 'gameType'),
        tier: any(named: 'tier'),
        random: any(named: 'random'),
      ),
    ).thenAnswer((_) async => _sampleQuestions(5));

    // fixedDouble = 0.0 -> bot always answers right!
    final cubit = MasteryDuelCubit(
      repository: repo,
      networkInfo: networkInfo,
      random: _FakeRandom(fixedDouble: 0.0, fixedInt: 0),
      roundDuration: const Duration(seconds: 10),
      revealDuration: const Duration(milliseconds: 20),
      introDuration: Duration.zero,
    );

    await cubit.startDuel(
      user: user,
      categoryId: 'vocabulary',
      gameTitle: 'Idioms',
      gameType: GameSubtype.idioms,
    );

    final finishedFuture = cubit.stream.firstWhere(
      (s) => s is MasteryDuelFinished,
    );
    for (int round = 0; round < 3; round++) {
      await cubit.submitAnswer(1); // Player answers wrong
      if (round < 2) {
        await cubit.stream.firstWhere(
          (s) => s is MasteryDuelPlaying && !s.roundRevealing && s.currentIndex == round + 1,
        );
      }
    }
    await finishedFuture;

    expect(cubit.state, isA<MasteryDuelFinished>());
    final finished = cubit.state as MasteryDuelFinished;
    expect(finished.result.outcome, MasteryDuelOutcome.loss);
    expect(finished.result.isKnockout, isTrue);
    expect(finished.result.playerLives, 0);
    expect(finished.result.reviews.length, 3);

    await cubit.close();
  });

  test('emits MasteryDuelError when fewer than 3 questions exist', () async {
    when(
      () => repo.loadDuelQuestions(
        user: any(named: 'user'),
        categoryId: any(named: 'categoryId'),
        gameType: any(named: 'gameType'),
        tier: any(named: 'tier'),
        random: any(named: 'random'),
      ),
    ).thenAnswer((_) async => _sampleQuestions(2));

    final cubit = MasteryDuelCubit(
      repository: repo,
      networkInfo: networkInfo,
    );

    await cubit.startDuel(
      user: user,
      categoryId: 'vocabulary',
      gameTitle: 'Idioms',
      gameType: GameSubtype.idioms,
      tier: const MasteryDuelTier(
        startLevel: 1,
        endLevel: 10,
        completedLevels: [1],
      ),
    );

    expect(cubit.state, isA<MasteryDuelError>());
    await cubit.close();
  });

  test('emits MasteryDuelFaceOff then enters MasteryDuelPlaying on skipIntro', () async {
    when(
      () => repo.loadDuelQuestions(
        user: any(named: 'user'),
        categoryId: any(named: 'categoryId'),
        gameType: any(named: 'gameType'),
        tier: any(named: 'tier'),
        random: any(named: 'random'),
      ),
    ).thenAnswer((_) async => _sampleQuestions(4));

    final cubit = MasteryDuelCubit(
      repository: repo,
      networkInfo: networkInfo,
      introDuration: const Duration(milliseconds: 800),
    );

    await cubit.startDuel(
      user: user,
      categoryId: 'vocabulary',
      gameTitle: 'Idioms',
      gameType: GameSubtype.idioms,
    );

    expect(cubit.state, isA<MasteryDuelFaceOff>());
    cubit.skipIntro();
    expect(cubit.state, isA<MasteryDuelPlaying>());

    await cubit.close();
  });

  test('MasteryDuelBotProfile adapts Revo tier by level and streak', () {
    final easy = MasteryDuelBotProfile.forLevel(5, random: Random(1));
    expect(easy.displayName, 'Revo');
    expect(easy.title, 'Easy');

    final streakMedium = MasteryDuelBotProfile.forLevel(
      5,
      winStreak: 1,
      random: Random(1),
    );
    expect(streakMedium.title, 'Medium');

    final streakHard = MasteryDuelBotProfile.forLevel(
      5,
      winStreak: 3,
      random: Random(1),
    );
    expect(streakHard.title, 'Hard');

    final recoveryEasy = MasteryDuelBotProfile.forLevel(
      40,
      lostPreviousMatch: true,
      random: Random(1),
    );
    expect(recoveryEasy.title, 'Easy');
  });

  test('duel never ends in draw when score and lives tie', () async {
    when(
      () => repo.loadDuelQuestions(
        user: any(named: 'user'),
        categoryId: any(named: 'categoryId'),
        gameType: any(named: 'gameType'),
        tier: any(named: 'tier'),
        random: any(named: 'random'),
      ),
    ).thenAnswer((_) async => _sampleQuestions(3));

    // fixedDouble = 0.0 -> bot answers every round right.
    final cubit = MasteryDuelCubit(
      repository: repo,
      networkInfo: networkInfo,
      random: _FakeRandom(fixedDouble: 0.0, fixedInt: 0),
      roundDuration: const Duration(seconds: 10),
      revealDuration: const Duration(milliseconds: 20),
      introDuration: Duration.zero,
    );

    await cubit.startDuel(
      user: user,
      categoryId: 'vocabulary',
      gameTitle: 'Idioms',
      gameType: GameSubtype.idioms,
    );

    final finishedFuture = cubit.stream.firstWhere(
      (s) => s is MasteryDuelFinished,
    );
    for (int round = 0; round < 3; round++) {
      await cubit.submitAnswer(0);
      if (round < 2) {
        await cubit.stream.firstWhere(
          (s) =>
              s is MasteryDuelPlaying &&
              !s.roundRevealing &&
              s.currentIndex == round + 1,
        );
      }
    }
    final finished = (await finishedFuture) as MasteryDuelFinished;
    expect(finished.result.outcome, isNot(MasteryDuelOutcome.draw));

    await cubit.close();
  });

  test('MasteryQuestionAdapter.shuffleOptions changes option index and keeps correctOption identical', () {
    const original = MasteryDuelQuestion(
      id: 'q_shuf',
      gameTypeName: 'idioms',
      level: 1,
      prompt: 'Test prompt',
      options: ['Alpha', 'Beta', 'Gamma', 'Delta'],
      correctIndex: 0,
      explanation: 'Alpha is right',
    );

    final seenIndices = <int>{};
    for (int seed = 0; seed < 20; seed++) {
      final shuffled = MasteryQuestionAdapter.shuffleOptions(
        original,
        Random(seed),
      );
      expect(shuffled.correctOption, 'Alpha');
      expect(shuffled.options.toSet(), original.options.toSet());
      seenIndices.add(shuffled.correctIndex);
    }
    expect(seenIndices.length, greaterThan(1));
  });
}
