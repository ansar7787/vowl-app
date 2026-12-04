import 'package:equatable/equatable.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';

/// Represents a 10-level completed section available for targeted Mastery Duels.
class MasteryDuelTier extends Equatable {
  /// First level in the 10-level batch (e.g., 1, 11, 21).
  final int startLevel;

  /// Last level in the 10-level batch (e.g., 10, 20, 30).
  final int endLevel;

  /// Completed levels held by the user within `[startLevel, endLevel]`.
  final List<int> completedLevels;

  const MasteryDuelTier({
    required this.startLevel,
    required this.endLevel,
    required this.completedLevels,
  });

  /// Human-readable range label (e.g., `Levels 1–10`).
  String get label => 'Levels $startLevel–$endLevel';

  @override
  List<Object?> get props => [startLevel, endLevel, completedLevels];
}

/// Unlock and personal-best state for a single game inside a category's Mastery Duel Hub.
class MasteryDuelGameStatus extends Equatable {
  /// Underlying curriculum game subtype.
  final GameSubtype gameType;

  /// Sorted list of valid completed levels for this game.
  final List<int> completedLevels;

  /// Available 10-level sections containing at least one completed level.
  final List<MasteryDuelTier> tiers;

  /// Whether the user has earned a Mastery Crown by beating the computer in this game.
  final bool hasCrown;

  /// Highest duel score achieved in this game.
  final int bestScore;

  const MasteryDuelGameStatus({
    required this.gameType,
    required this.completedLevels,
    required this.tiers,
    required this.hasCrown,
    required this.bestScore,
  });

  /// Whether at least 1 level is completed (minimum 3 questions available).
  bool get isUnlocked => completedLevels.isNotEmpty;

  @override
  List<Object?> get props => [
    gameType,
    completedLevels,
    tiers,
    hasCrown,
    bestScore,
  ];
}

/// Aggregate hub snapshot for one category's Mastery Duel screen.
class MasteryDuelHubSnapshot extends Equatable {
  /// Canonical category identifier (e.g., `'vocabulary'`).
  final String categoryId;

  /// Per-game unlock and crown state ordered by curriculum journey.
  final List<MasteryDuelGameStatus> games;

  /// Total completed levels across all games in [categoryId].
  final int totalCompletedLevels;

  /// Whether the Category Mix duel is unlocked (`>= 3` total completed levels).
  final bool mixUnlocked;

  /// Whether the user has earned a Mastery Crown in Category Mix mode.
  final bool mixHasCrown;

  /// Highest score recorded in Category Mix mode.
  final int mixBestScore;

  /// Number of rewarded `+5` coin wins claimed today (capped at [dailyRewardCap]).
  final int dailyRewardedWins;

  /// Maximum rewarded wins permitted per calendar day.
  final int dailyRewardCap;

  /// Offline win coins queued locally awaiting online EconomyBloc sync.
  final int pendingCoins;

  const MasteryDuelHubSnapshot({
    required this.categoryId,
    required this.games,
    required this.totalCompletedLevels,
    required this.mixUnlocked,
    required this.mixHasCrown,
    required this.mixBestScore,
    required this.dailyRewardedWins,
    required this.dailyRewardCap,
    required this.pendingCoins,
  });

  /// Remaining `+5` coin wins available today.
  int get remainingDailyWins =>
      (dailyRewardCap - dailyRewardedWins).clamp(0, dailyRewardCap);

  @override
  List<Object?> get props => [
    categoryId,
    games,
    totalCompletedLevels,
    mixUnlocked,
    mixHasCrown,
    mixBestScore,
    dailyRewardedWins,
    dailyRewardCap,
    pendingCoins,
  ];
}
