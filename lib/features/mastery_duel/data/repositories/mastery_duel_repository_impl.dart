import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/data/constants/curriculum_manifest.dart';
import 'package:vowl/core/data/constants/quest_registry.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/mastery_duel/data/adapters/mastery_question_adapter.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_game_status.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_question.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_result.dart';
import 'package:vowl/features/mastery_duel/domain/repositories/mastery_duel_repository.dart';

/// Offline repository for Mastery Duel backed by bundled `*_mastery_*.json`
/// curriculum batches and per-UID `SharedPreferences` persistence.
class MasteryDuelRepositoryImpl implements MasteryDuelRepository {
  static const int _kMaxBatchesPerSingleGameLoad = 3;
  static const int _kMaxGamesPerMixLoad = 6;
  static const int _kMaxCachedBatches = 24;
  static const int _kMaxSavedMistakes = 30;
  static const int _kMaxBiasedMistakesPerDuel = 3;

  final AssetBundle _assetBundle;
  final MasteryQuestionAdapter _adapter;
  final SharedPreferences? _injectedPrefs;
  final DateTime Function() _nowProvider;

  // Bounded session cache keyed by asset path so rematches avoid re-decoding JSON.
  final Map<String, Map<String, dynamic>> _decodedBatchCache = {};

  MasteryDuelRepositoryImpl({
    AssetBundle? assetBundle,
    MasteryQuestionAdapter? adapter,
    SharedPreferences? preferences,
    DateTime Function()? nowProvider,
  }) : _assetBundle = assetBundle ?? rootBundle,
       _adapter = adapter ?? const MasteryQuestionAdapter(),
       _injectedPrefs = preferences,
       _nowProvider = nowProvider ?? DateTime.now;

  Future<SharedPreferences> _getPrefs() async {
    return _injectedPrefs ?? await SharedPreferences.getInstance();
  }

  String _effectiveUid(UserEntity user) =>
      user.id.trim().isNotEmpty ? user.id.trim() : 'guest';

  String _todayKeySegment() {
    final now = _nowProvider();
    final mm = now.month.toString().padLeft(2, '0');
    final dd = now.day.toString().padLeft(2, '0');
    return '${now.year}-$mm-$dd';
  }

  String _dailyWinsKey(String uid) =>
      'mastery_duel_daily_wins_${uid}_${_todayKeySegment()}';

  String _pendingCoinsKey(String uid) => 'mastery_duel_pending_coins_$uid';

  String _winStreakKey(String uid) => 'mastery_duel_win_streak_$uid';

  String _crownKey(String uid, String categoryId, String gameKey) =>
      'mastery_duel_crown_${uid}_${categoryId}_$gameKey';

  String _bestScoreKey(String uid, String categoryId, String gameKey) =>
      'mastery_duel_best_${uid}_${categoryId}_$gameKey';

  String _missedKey(String uid, String categoryId) =>
      'mastery_duel_missed_${uid}_$categoryId';

  List<int> _sanitizedCompletedLevels(UserEntity user, GameSubtype game) {
    final maxLevel = CurriculumManifest.getLevels(game.name);
    final raw = user.completedLevels[game.name] ?? const <int>[];
    final valid =
        raw.where((lvl) => lvl >= 1 && lvl <= maxLevel).toSet().toList()
          ..sort();
    return valid;
  }

  List<MasteryDuelTier> _buildTiers(List<int> sortedCompletedLevels) {
    if (sortedCompletedLevels.isEmpty) return const [];
    final grouped = <int, List<int>>{};
    for (final lvl in sortedCompletedLevels) {
      final batchStart = ((lvl - 1) ~/ 10) * 10 + 1;
      grouped.putIfAbsent(batchStart, () => <int>[]).add(lvl);
    }
    final starts = grouped.keys.toList()..sort();
    return [
      for (final start in starts)
        MasteryDuelTier(
          startLevel: start,
          endLevel: start + 9,
          completedLevels: grouped[start]!,
        ),
    ];
  }

  @override
  Future<MasteryDuelHubSnapshot> getHubSnapshot({
    required UserEntity user,
    required String categoryId,
  }) async {
    final normalizedCat = CategoryGamesLogic.normalizeCategoryKey(categoryId);
    if (!MasteryDuelRepository.isCategorySupported(normalizedCat)) {
      return MasteryDuelHubSnapshot(
        categoryId: normalizedCat,
        games: const [],
        totalCompletedLevels: 0,
        mixUnlocked: false,
        mixHasCrown: false,
        mixBestScore: 0,
        dailyRewardedWins: 0,
        dailyRewardCap: MasteryDuelRepository.dailyRewardedWinCap,
        pendingCoins: 0,
      );
    }

    final prefs = await _getPrefs();
    final uid = _effectiveUid(user);
    final games = CategoryGamesLogic.getGamesForCategory(normalizedCat);
    final statuses = <MasteryDuelGameStatus>[];
    int totalCompleted = 0;

    for (final game in games) {
      final completed = _sanitizedCompletedLevels(user, game);
      totalCompleted += completed.length;
      statuses.add(
        MasteryDuelGameStatus(
          gameType: game,
          completedLevels: completed,
          tiers: _buildTiers(completed),
          hasCrown:
              prefs.getBool(_crownKey(uid, normalizedCat, game.name)) ?? false,
          bestScore:
              prefs.getInt(_bestScoreKey(uid, normalizedCat, game.name)) ?? 0,
        ),
      );
    }

    return MasteryDuelHubSnapshot(
      categoryId: normalizedCat,
      games: statuses,
      totalCompletedLevels: totalCompleted,
      mixUnlocked:
          totalCompleted >= MasteryDuelRepository.minQuestionsPerDuel,
      mixHasCrown:
          prefs.getBool(
            _crownKey(uid, normalizedCat, MasteryDuelRepository.mixGameKey),
          ) ??
          false,
      mixBestScore:
          prefs.getInt(
            _bestScoreKey(uid, normalizedCat, MasteryDuelRepository.mixGameKey),
          ) ??
          0,
      dailyRewardedWins: prefs.getInt(_dailyWinsKey(uid)) ?? 0,
      dailyRewardCap: MasteryDuelRepository.dailyRewardedWinCap,
      pendingCoins: prefs.getInt(_pendingCoinsKey(uid)) ?? 0,
    );
  }

  @override
  Future<List<MasteryDuelQuestion>> loadDuelQuestions({
    required UserEntity user,
    required String categoryId,
    GameSubtype? gameType,
    MasteryDuelTier? tier,
    Random? random,
  }) async {
    final normalizedCat = CategoryGamesLogic.normalizeCategoryKey(categoryId);
    if (!MasteryDuelRepository.isCategorySupported(normalizedCat)) {
      return const [];
    }

    final rng = random ?? Random();
    final pool = <MasteryDuelQuestion>[];

    if (gameType != null) {
      final completed = _sanitizedCompletedLevels(user, gameType);
      if (completed.isEmpty) return const [];

      final tiers = tier != null ? [tier] : _buildTiers(completed);
      final selectedTiers = List<MasteryDuelTier>.from(tiers)..shuffle(rng);
      final limitedTiers = selectedTiers
          .take(_kMaxBatchesPerSingleGameLoad)
          .toList();

      for (final t in limitedTiers) {
        final batchQuestions = await _loadBatchForTier(
          categoryId: normalizedCat,
          gameType: gameType,
          tier: t,
          random: rng,
        );
        pool.addAll(batchQuestions);
      }
    } else {
      // Category Mix: pick up to 6 unlocked games and 1 random completed batch each.
      final games = CategoryGamesLogic.getGamesForCategory(normalizedCat);
      final unlockedEntries =
          <({GameSubtype game, List<MasteryDuelTier> tiers})>[];
      for (final g in games) {
        final completed = _sanitizedCompletedLevels(user, g);
        if (completed.isNotEmpty) {
          unlockedEntries.add((game: g, tiers: _buildTiers(completed)));
        }
      }
      if (unlockedEntries.isEmpty) return const [];

      unlockedEntries.shuffle(rng);
      final chosenGames = unlockedEntries.take(_kMaxGamesPerMixLoad);
      for (final entry in chosenGames) {
        final chosenTier = entry.tiers[rng.nextInt(entry.tiers.length)];
        final batchQuestions = await _loadBatchForTier(
          categoryId: normalizedCat,
          gameType: entry.game,
          tier: chosenTier,
          random: rng,
        );
        if (batchQuestions.isNotEmpty) {
          batchQuestions.shuffle(rng);
          pool.addAll(batchQuestions.take(3));
        }
      }
    }

    // Deduplicate by question ID and prioritize up to 3 previously missed IDs.
    final prefs = await _getPrefs();
    final uid = _effectiveUid(user);
    final missedIds =
        (prefs.getStringList(_missedKey(uid, normalizedCat)) ?? const <String>[])
            .toSet();

    final seenIds = <String>{};
    final weakMatches = <MasteryDuelQuestion>[];
    final freshPool = <MasteryDuelQuestion>[];
    for (final q in pool) {
      if (!seenIds.add(q.id)) continue;
      if (missedIds.contains(q.id)) {
        weakMatches.add(q);
      } else {
        freshPool.add(q);
      }
    }

    weakMatches.shuffle(rng);
    freshPool.shuffle(rng);

    final selected = <MasteryDuelQuestion>[
      ...weakMatches.take(_kMaxBiasedMistakesPerDuel),
    ];
    final remainingSlots =
        MasteryDuelRepository.maxQuestionsPerDuel - selected.length;
    if (remainingSlots > 0) {
      selected.addAll(freshPool.take(remainingSlots));
    }
    if (selected.length < MasteryDuelRepository.maxQuestionsPerDuel &&
        weakMatches.length > _kMaxBiasedMistakesPerDuel) {
      selected.addAll(
        weakMatches
            .skip(_kMaxBiasedMistakesPerDuel)
            .take(MasteryDuelRepository.maxQuestionsPerDuel - selected.length),
      );
    }

    selected.shuffle(rng);
    return [
      for (final q in selected) MasteryQuestionAdapter.shuffleOptions(q, rng),
    ];
  }

  Future<List<MasteryDuelQuestion>> _loadBatchForTier({
    required String categoryId,
    required GameSubtype gameType,
    required MasteryDuelTier tier,
    required Random random,
  }) async {
    final folder = QuestRegistry.gameToCategory[gameType.name] ?? categoryId;
    final path =
        'assets/curriculum/$folder/${gameType.name}_mastery_${tier.startLevel}_${tier.endLevel}.json';
    try {
      final cached = _decodedBatchCache[path];
      final Map<String, dynamic> decoded;
      if (cached != null) {
        decoded = cached;
      } else {
        final rawString = await _assetBundle.loadString(path);
        final parsed = jsonDecode(rawString);
        if (parsed is! Map<String, dynamic>) return const [];
        decoded = parsed;
        if (_decodedBatchCache.length >= _kMaxCachedBatches) {
          _decodedBatchCache.remove(_decodedBatchCache.keys.first);
        }
        _decodedBatchCache[path] = decoded;
      }

      return _adapter.parseBatchJson(
        categoryId: categoryId,
        jsonMap: decoded,
        allowedLevels: tier.completedLevels.toSet(),
        random: random,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[MasteryDuelRepository] Failed loading $path: $e');
      }
      return const [];
    }
  }

  @override
  Future<MasteryDuelResult> recordMatchResult({
    required UserEntity user,
    required MasteryDuelResult rawResult,
    required bool canCreditCoinsOnlineNow,
  }) async {
    final prefs = await _getPrefs();
    final uid = _effectiveUid(user);
    final normalizedCat = CategoryGamesLogic.normalizeCategoryKey(
      rawResult.categoryId,
    );

    final bestKey = _bestScoreKey(uid, normalizedCat, rawResult.gameKey);
    final prevBest = prefs.getInt(bestKey) ?? 0;
    final isNewBest = rawResult.playerScore > prevBest;
    if (isNewBest) {
      await prefs.setInt(bestKey, rawResult.playerScore);
    }

    await _updateMissedPool(
      prefs: prefs,
      uid: uid,
      categoryId: normalizedCat,
      reviews: rawResult.reviews,
    );

    bool earnedCrown = false;
    int coinsAwarded = 0;
    int coinsQueued = 0;
    bool dailyCapReached = false;

    if (rawResult.outcome == MasteryDuelOutcome.win) {
      final streakKey = _winStreakKey(uid);
      await prefs.setInt(streakKey, (prefs.getInt(streakKey) ?? 0) + 1);

      final crownKey = _crownKey(uid, normalizedCat, rawResult.gameKey);
      final hadCrown = prefs.getBool(crownKey) ?? false;
      if (!hadCrown) {
        await prefs.setBool(crownKey, true);
        earnedCrown = true;
      }

      final winsKey = _dailyWinsKey(uid);
      final currentWins = prefs.getInt(winsKey) ?? 0;
      if (currentWins < MasteryDuelRepository.dailyRewardedWinCap) {
        await prefs.setInt(winsKey, currentWins + 1);
        if (canCreditCoinsOnlineNow) {
          coinsAwarded = MasteryDuelRepository.winCoinReward;
        } else {
          final pendingKey = _pendingCoinsKey(uid);
          final existingPending = prefs.getInt(pendingKey) ?? 0;
          await prefs.setInt(
            pendingKey,
            existingPending + MasteryDuelRepository.winCoinReward,
          );
          coinsQueued = MasteryDuelRepository.winCoinReward;
        }
      } else {
        dailyCapReached = true;
      }
    } else if (rawResult.outcome == MasteryDuelOutcome.loss) {
      await prefs.setInt(_winStreakKey(uid), 0);
    }

    return rawResult.copyWith(
      coinsAwarded: coinsAwarded,
      coinsQueued: coinsQueued,
      dailyCapReached: dailyCapReached,
      isNewBest: isNewBest,
      earnedCrown: earnedCrown,
    );
  }

  Future<void> _updateMissedPool({
    required SharedPreferences prefs,
    required String uid,
    required String categoryId,
    required List<MasteryDuelAnswerReview> reviews,
  }) async {
    if (reviews.isEmpty) return;
    final key = _missedKey(uid, categoryId);
    final missed = List<String>.from(prefs.getStringList(key) ?? const []);

    for (final review in reviews) {
      final qId = review.question.id;
      missed.remove(qId);
      if (!review.isCorrect) {
        missed.add(qId);
      }
    }

    if (missed.length > _kMaxSavedMistakes) {
      missed.removeRange(0, missed.length - _kMaxSavedMistakes);
    }
    await prefs.setStringList(key, missed);
  }

  @override
  Future<int> consumePendingCoins(String userId) async {
    final uid = userId.trim().isNotEmpty ? userId.trim() : 'guest';
    final prefs = await _getPrefs();
    final key = _pendingCoinsKey(uid);
    final pending = prefs.getInt(key) ?? 0;
    if (pending > 0) {
      await prefs.remove(key);
    }
    return pending;
  }

  @override
  Future<void> restorePendingCoins(String userId, int amount) async {
    if (amount <= 0) return;
    final uid = userId.trim().isNotEmpty ? userId.trim() : 'guest';
    final prefs = await _getPrefs();
    final key = _pendingCoinsKey(uid);
    final existing = prefs.getInt(key) ?? 0;
    await prefs.setInt(key, existing + amount);
  }

  @override
  Future<int> getWinStreak(String userId) async {
    final uid = userId.trim().isNotEmpty ? userId.trim() : 'guest';
    final prefs = await _getPrefs();
    return prefs.getInt(_winStreakKey(uid)) ?? 0;
  }
}
