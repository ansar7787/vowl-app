import 'dart:math';

import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_game_status.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_question.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_result.dart';

/// Contract for loading offline completed-level Mastery Duel pools and persisting local stats.
abstract class MasteryDuelRepository {
  /// Categories currently enabled for Mastery Duel.
  /// Future categories can be unlocked here without refactoring routes or keys.
  static const Set<String> kEnabledCategories = {'vocabulary', 'elitemastery'};

  /// Shared identifier used for cross-game Category Mix duels.
  static const String mixGameKey = 'mix';

  /// Coin reward per winning match (free entry, 0 on loss).
  static const int winCoinReward = 5;

  /// Maximum rewarded wins permitted per day.
  static const int dailyRewardedWinCap = 5;

  /// Maximum questions per duel match.
  static const int maxQuestionsPerDuel = 10;

  /// Minimum questions required to start a duel.
  static const int minQuestionsPerDuel = 3;

  /// Coin-ledger localization key recorded on winning matches and offline syncs.
  static const String winCoinHistoryKey = 'coin_history.mastery_duel_win';

  /// Coin-ledger localization key recorded for post-match rewarded ad bonuses.
  static const String adBonusCoinHistoryKey =
      'coin_history.mastery_duel_ad_bonus';

  /// Returns `true` when [categoryId] is currently enabled for Mastery Duel.
  static bool isCategorySupported(String categoryId) {
    final normalized = CategoryGamesLogic.normalizeCategoryKey(categoryId);
    return kEnabledCategories.contains(normalized);
  }

  /// Builds the hub snapshot strictly from in-memory [user] progress and local prefs (0 JSON reads).
  Future<MasteryDuelHubSnapshot> getHubSnapshot({
    required UserEntity user,
    required String categoryId,
  });

  /// Loads up to [MasteryDuelRepository.maxQuestionsPerDuel] validated questions
  /// from completed levels only, using bounded lazy batch loading.
  Future<List<MasteryDuelQuestion>> loadDuelQuestions({
    required UserEntity user,
    required String categoryId,
    GameSubtype? gameType,
    MasteryDuelTier? tier,
    Random? random,
  });

  /// Persists crown/best score locally and evaluates the daily `+5` coin reward.
  Future<MasteryDuelResult> recordMatchResult({
    required UserEntity user,
    required MasteryDuelResult rawResult,
    required bool canCreditCoinsOnlineNow,
  });

  /// Returns and clears locally queued offline coin rewards when ready to credit online.
  Future<int> consumePendingCoins(String userId);

  /// Re-queues [amount] coins if an online credit attempt fails.
  Future<void> restorePendingCoins(String userId, int amount);

  /// Returns the player's current consecutive Mastery Duel win streak for adaptive Computer difficulty.
  Future<int> getWinStreak(String userId);
}
