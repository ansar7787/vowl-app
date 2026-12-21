import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/mastery_duel/data/repositories/mastery_duel_repository_impl.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_question.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_result.dart';
import 'package:vowl/features/mastery_duel/domain/repositories/mastery_duel_repository.dart';

class _FakeAssetBundle extends CachingAssetBundle {
  final Map<String, String> files;
  final List<String> requestedPaths = [];

  _FakeAssetBundle(this.files);

  @override
  Future<ByteData> load(String key) async {
    final content = await loadString(key);
    final bytes = Uint8List.fromList(utf8.encode(content));
    return ByteData.sublistView(bytes);
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    requestedPaths.add(key);
    final val = files[key];
    if (val == null) {
      throw Exception('Asset not found: $key');
    }
    return val;
  }
}

String _sampleBatchJson(String gameType, int startLevel) {
  final quests = <Map<String, dynamic>>[];
  for (int lvl = startLevel; lvl < startLevel + 10; lvl++) {
    for (int q = 1; q <= 3; q++) {
      quests.add({
        'id': '${gameType}_L${lvl}_Q$q',
        'level': lvl,
        'word': 'WORD_${lvl}_$q',
        'passage': 'Pick the best match for [TARGET] in sentence $q.',
        'options': ['Alpha_${lvl}_$q', 'Beta', 'Gamma', 'Delta'],
        'correctAnswer': 'Alpha_${lvl}_$q',
        'correctAnswerIndex': 0,
        'explanation': 'Alpha is correct.',
      });
    }
  }
  return jsonEncode({
    'gameType': gameType,
    'phase': 'mastery',
    'quests': quests,
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const userA = UserEntity(
    id: 'uid_alpha',
    email: 'a@vowl.app',
    displayName: 'Alpha',
    completedLevels: {
      'idioms': [1],
      'synonymSearch': [1, 2, 11, 25],
      'grammarQuest': [1, 2, 3, 4],
    },
  );

  const userB = UserEntity(
    id: 'uid_beta',
    email: 'b@vowl.app',
    displayName: 'Beta',
    completedLevels: {'idioms': [1, 2]},
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('isCategorySupported enables vocabulary and elite_mastery', () {
    expect(MasteryDuelRepository.isCategorySupported('vocabulary'), isTrue);
    expect(MasteryDuelRepository.isCategorySupported('Vocabulary'), isTrue);
    expect(MasteryDuelRepository.isCategorySupported('elite_mastery'), isTrue);
    expect(MasteryDuelRepository.isCategorySupported('eliteMastery'), isTrue);
    expect(MasteryDuelRepository.isCategorySupported('elitemastery'), isTrue);
    expect(MasteryDuelRepository.isCategorySupported('grammar'), isFalse);
    expect(MasteryDuelRepository.isCategorySupported('reading'), isFalse);
    expect(MasteryDuelRepository.isCategorySupported('listening'), isFalse);
  });

  test('loadDuelQuestions loads elite_mastery batches from elite_mastery asset folder', () async {
    const eliteUser = UserEntity(
      id: 'uid_elite',
      email: 'elite@vowl.app',
      displayName: 'Elite',
      completedLevels: {
        'idiomMatch': [1],
        'storyBuilder': [1],
        'speedSpelling': [1],
        'accentShadowing': [1],
      },
    );

    final bundle = _FakeAssetBundle({
      'assets/curriculum/elite_mastery/idiomMatch_mastery_1_10.json': jsonEncode({
        'gameType': 'idiomMatch',
        'phase': 'mastery',
        'quests': [
          {
            'id': 'IM_1',
            'level': 1,
            'question': 'Feeling sick?',
            'idiom': 'under the weather',
            'correctAnswer': 'under the weather',
            'explanation': 'Means mildly ill.',
          },
          {
            'id': 'IM_2',
            'level': 2,
            'question': 'Very easy?',
            'idiom': 'a piece of cake',
            'correctAnswer': 'a piece of cake',
            'explanation': 'Means easy.',
          },
        ],
      }),
    });
    final repo = MasteryDuelRepositoryImpl(assetBundle: bundle);

    final snap = await repo.getHubSnapshot(
      user: eliteUser,
      categoryId: 'elite_mastery',
    );
    expect(snap.games.length, 4);
    expect(snap.mixUnlocked, isTrue);

    final questions = await repo.loadDuelQuestions(
      user: eliteUser,
      categoryId: 'elite_mastery',
      gameType: GameSubtype.idiomMatch,
      random: Random(1),
    );
    expect(questions.length, 1);
    expect(questions.first.correctOption, 'under the weather');
    expect(questions.first.options.length, 2);
  });

  test('getHubSnapshot reads 0 JSONs and computes tiers & unlock status', () async {
    final bundle = _FakeAssetBundle({});
    final repo = MasteryDuelRepositoryImpl(assetBundle: bundle);

    final snap = await repo.getHubSnapshot(
      user: userA,
      categoryId: 'vocabulary',
    );

    expect(bundle.requestedPaths, isEmpty);
    expect(snap.games.length, 12);
    expect(snap.totalCompletedLevels, 5); // idioms(1) + synonymSearch(4)
    expect(snap.mixUnlocked, isTrue);

    final idioms = snap.games.firstWhere(
      (g) => g.gameType == GameSubtype.idioms,
    );
    expect(idioms.isUnlocked, isTrue);
    expect(idioms.tiers.length, 1);
    expect(idioms.tiers.first.label, 'Levels 1–10');

    final synonyms = snap.games.firstWhere(
      (g) => g.gameType == GameSubtype.synonymSearch,
    );
    expect(synonyms.tiers.length, 3); // 1-10, 11-20, 21-30
  });

  test('loadDuelQuestions filters strictly to completed levels', () async {
    final bundle = _FakeAssetBundle({
      'assets/curriculum/vocabulary/idioms_mastery_1_10.json':
          _sampleBatchJson('idioms', 1),
    });
    final repo = MasteryDuelRepositoryImpl(assetBundle: bundle);

    final questions = await repo.loadDuelQuestions(
      user: userA,
      categoryId: 'vocabulary',
      gameType: GameSubtype.idioms,
      random: Random(1),
    );

    // User A only completed Level 1 of idioms -> 3 questions only.
    expect(questions.length, 3);
    expect(questions.every((q) => q.level == 1), isTrue);
  });

  test('recordMatchResult enforces 5/day cap, offline queue, and per-UID isolation', () async {
    final repo = MasteryDuelRepositoryImpl(
      assetBundle: _FakeAssetBundle({}),
      nowProvider: () => DateTime(2026, 12, 4, 10, 0),
    );

    const winTemplate = MasteryDuelResult(
      categoryId: 'vocabulary',
      gameKey: 'idioms',
      outcome: MasteryDuelOutcome.win,
      isKnockout: true,
      playerScore: 42,
      botScore: 20,
      playerLives: 3,
      botLives: 0,
      playerTotalTimeMs: 4000,
      botTotalTimeMs: 9000,
      coinsAwarded: 0,
      coinsQueued: 0,
      dailyCapReached: false,
      isNewBest: false,
      earnedCrown: false,
      reviews: [],
    );

    // Wins 1..4 online -> +5 each, first grants crown.
    for (int i = 1; i <= 4; i++) {
      final res = await repo.recordMatchResult(
        user: userA,
        rawResult: winTemplate,
        canCreditCoinsOnlineNow: true,
      );
      expect(res.coinsAwarded, 5);
      expect(res.coinsQueued, 0);
      expect(res.dailyCapReached, isFalse);
      expect(res.earnedCrown, i == 1);
    }

    // Win 5 offline -> queued +5.
    final offlineWin = await repo.recordMatchResult(
      user: userA,
      rawResult: winTemplate,
      canCreditCoinsOnlineNow: false,
    );
    expect(offlineWin.coinsAwarded, 0);
    expect(offlineWin.coinsQueued, 5);

    // Win 6 online -> daily cap reached (0 coins).
    final cappedWin = await repo.recordMatchResult(
      user: userA,
      rawResult: winTemplate,
      canCreditCoinsOnlineNow: true,
    );
    expect(cappedWin.coinsAwarded, 0);
    expect(cappedWin.dailyCapReached, isTrue);

    // User B is isolated -> still gets +5 coins and own crown.
    final userBWin = await repo.recordMatchResult(
      user: userB,
      rawResult: winTemplate,
      canCreditCoinsOnlineNow: true,
    );
    expect(userBWin.coinsAwarded, 5);
    expect(userBWin.earnedCrown, isTrue);

    // Pending coins flush for User A.
    expect(await repo.consumePendingCoins(userA.id), 5);
    expect(await repo.consumePendingCoins(userA.id), 0);
    await repo.restorePendingCoins(userA.id, 5);
    expect(await repo.consumePendingCoins(userA.id), 5);
  });

  test('spaced repetition persists missed IDs, prioritizes up to 3 in next duel, and drops mastered ones', () async {
    const vocabUser = UserEntity(
      id: 'uid_sr',
      email: 'sr@vowl.app',
      displayName: 'SRUser',
      completedLevels: {
        'synonymSearch': [1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
      },
    );

    final bundle = _FakeAssetBundle({
      'assets/curriculum/vocabulary/synonymSearch_mastery_1_10.json':
          _sampleBatchJson('synonymSearch', 1),
    });
    final repo = MasteryDuelRepositoryImpl(assetBundle: bundle);

    const missedQ1 = MasteryDuelQuestion(
      id: 'synonymSearch_L1_Q1',
      gameTypeName: 'synonymSearch',
      level: 1,
      prompt: 'Q1',
      options: ['A', 'B'],
      correctIndex: 0,
      explanation: 'E1',
    );
    const missedQ2 = MasteryDuelQuestion(
      id: 'synonymSearch_L10_Q3',
      gameTypeName: 'synonymSearch',
      level: 10,
      prompt: 'Q2',
      options: ['A', 'B'],
      correctIndex: 0,
      explanation: 'E2',
    );

    await repo.recordMatchResult(
      user: vocabUser,
      canCreditCoinsOnlineNow: true,
      rawResult: const MasteryDuelResult(
        categoryId: 'vocabulary',
        gameKey: 'synonymSearch',
        outcome: MasteryDuelOutcome.loss,
        isKnockout: true,
        playerScore: 10,
        botScore: 30,
        playerLives: 0,
        botLives: 3,
        playerTotalTimeMs: 5000,
        botTotalTimeMs: 5000,
        coinsAwarded: 0,
        coinsQueued: 0,
        dailyCapReached: false,
        isNewBest: false,
        earnedCrown: false,
        reviews: [
          MasteryDuelAnswerReview(
            question: missedQ1,
            selectedIndex: 1,
            didTimeout: false,
            isCorrect: false,
          ),
          MasteryDuelAnswerReview(
            question: missedQ2,
            selectedIndex: 1,
            didTimeout: false,
            isCorrect: false,
          ),
        ],
      ),
    );

    // Next duel across all 30 questions must include both missed IDs!
    final nextPool = await repo.loadDuelQuestions(
      user: vocabUser,
      categoryId: 'vocabulary',
      gameType: GameSubtype.synonymSearch,
      random: Random(99),
    );
    final nextIds = nextPool.map((q) => q.id).toSet();
    expect(nextIds.contains('synonymSearch_L1_Q1'), isTrue);
    expect(nextIds.contains('synonymSearch_L10_Q3'), isTrue);

    // Answering missedQ1 correctly removes it from missed storage.
    await repo.recordMatchResult(
      user: vocabUser,
      canCreditCoinsOnlineNow: true,
      rawResult: const MasteryDuelResult(
        categoryId: 'vocabulary',
        gameKey: 'synonymSearch',
        outcome: MasteryDuelOutcome.win,
        isKnockout: false,
        playerScore: 30,
        botScore: 10,
        playerLives: 3,
        botLives: 1,
        playerTotalTimeMs: 4000,
        botTotalTimeMs: 6000,
        coinsAwarded: 0,
        coinsQueued: 0,
        dailyCapReached: false,
        isNewBest: false,
        earnedCrown: false,
        reviews: [
          MasteryDuelAnswerReview(
            question: missedQ1,
            selectedIndex: 0,
            didTimeout: false,
            isCorrect: true,
          ),
        ],
      ),
    );

    final prefs = await SharedPreferences.getInstance();
    final savedMissed =
        prefs.getStringList('mastery_duel_missed_uid_sr_vocabulary') ?? [];
    expect(savedMissed.contains('synonymSearch_L1_Q1'), isFalse);
    expect(savedMissed.contains('synonymSearch_L10_Q3'), isTrue);
  });

  test('winStreak persists across separate sessions and resets on loss', () async {
    SharedPreferences.setMockInitialValues({});
    const user = UserEntity(
      id: 'uid_streak',
      email: 'streak@vowl.app',
      displayName: 'StreakUser',
    );
    final repo = MasteryDuelRepositoryImpl(
      assetBundle: _FakeAssetBundle({}),
    );

    const baseResult = MasteryDuelResult(
      categoryId: 'vocabulary',
      gameKey: 'idioms',
      outcome: MasteryDuelOutcome.win,
      isKnockout: true,
      playerScore: 40,
      botScore: 10,
      playerLives: 3,
      botLives: 0,
      playerTotalTimeMs: 3000,
      botTotalTimeMs: 6000,
      coinsAwarded: 0,
      coinsQueued: 0,
      dailyCapReached: false,
      isNewBest: false,
      earnedCrown: false,
      reviews: [],
    );

    expect(await repo.getWinStreak(user.id), 0);
    for (int i = 1; i <= 3; i++) {
      await repo.recordMatchResult(
        user: user,
        rawResult: baseResult,
        canCreditCoinsOnlineNow: true,
      );
      expect(await repo.getWinStreak(user.id), i);
    }

    // Draw keeps streak intact.
    await repo.recordMatchResult(
      user: user,
      rawResult: const MasteryDuelResult(
        categoryId: 'vocabulary',
        gameKey: 'idioms',
        outcome: MasteryDuelOutcome.draw,
        isKnockout: false,
        playerScore: 20,
        botScore: 20,
        playerLives: 2,
        botLives: 2,
        playerTotalTimeMs: 4000,
        botTotalTimeMs: 4000,
        coinsAwarded: 0,
        coinsQueued: 0,
        dailyCapReached: false,
        isNewBest: false,
        earnedCrown: false,
        reviews: [],
      ),
      canCreditCoinsOnlineNow: true,
    );
    expect(await repo.getWinStreak(user.id), 3);

    // Loss resets streak to 0.
    await repo.recordMatchResult(
      user: user,
      rawResult: const MasteryDuelResult(
        categoryId: 'vocabulary',
        gameKey: 'idioms',
        outcome: MasteryDuelOutcome.loss,
        isKnockout: true,
        playerScore: 10,
        botScore: 40,
        playerLives: 0,
        botLives: 3,
        playerTotalTimeMs: 6000,
        botTotalTimeMs: 3000,
        coinsAwarded: 0,
        coinsQueued: 0,
        dailyCapReached: false,
        isNewBest: false,
        earnedCrown: false,
        reviews: [],
      ),
      canCreditCoinsOnlineNow: true,
    );
    expect(await repo.getWinStreak(user.id), 0);
  });
}
