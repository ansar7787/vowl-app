import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';

/// Difficulty and timing profile for the offline computer opponent in Mastery Duel.
class MasteryDuelBotProfile extends Equatable {
  /// Stable identifier for the simulated opponent.
  final String id;

  /// Display name shown in the duel HUD and result dialog.
  final String displayName;

  /// Short subtitle describing the opponent tier.
  final String title;

  /// Probability (0.0 to 1.0) that the opponent answers a round correctly.
  final double accuracy;

  /// Minimum simulated thinking delay in milliseconds.
  final int minDelayMs;

  /// Maximum simulated thinking delay in milliseconds.
  final int maxDelayMs;

  const MasteryDuelBotProfile({
    required this.id,
    required this.displayName,
    required this.title,
    required this.accuracy,
    required this.minDelayMs,
    required this.maxDelayMs,
  });

  /// Builds a balanced Computer opponent scaled to [maxLevel] and recent [winStreak].
  ///
  /// Uses adaptive difficulty so newer learners aren't overwhelmed and
  /// experienced players on a streak face a fair challenge.
  factory MasteryDuelBotProfile.forLevel(
    int maxLevel, {
    int winStreak = 0,
    bool lostPreviousMatch = false,
    Random? random,
  }) {
    final rng = random ?? Random();
    final jitter = (rng.nextDouble() * 0.04) - 0.02;

    if (lostPreviousMatch && maxLevel <= 80) {
      return MasteryDuelBotProfile(
        id: 'computer_easy',
        displayName: VowlAssets.opponentDefaultName,
        title: 'Easy',
        accuracy: (0.62 + jitter).clamp(0.58, 0.66),
        minDelayMs: 3400,
        maxDelayMs: 6500,
      );
    }

    if (winStreak >= 3 || maxLevel > 80) {
      return MasteryDuelBotProfile(
        id: 'computer_hard',
        displayName: VowlAssets.opponentDefaultName,
        title: 'Hard',
        accuracy: (0.82 + jitter).clamp(0.78, 0.85),
        minDelayMs: 2000,
        maxDelayMs: 4400,
      );
    }

    if (maxLevel > 20 || winStreak >= 1) {
      return MasteryDuelBotProfile(
        id: 'computer_medium',
        displayName: VowlAssets.opponentDefaultName,
        title: 'Medium',
        accuracy: (0.73 + jitter).clamp(0.69, 0.77),
        minDelayMs: 2600,
        maxDelayMs: 5500,
      );
    }

    return MasteryDuelBotProfile(
      id: 'computer_easy',
      displayName: VowlAssets.opponentDefaultName,
      title: 'Easy',
      accuracy: (0.64 + jitter).clamp(0.60, 0.68),
      minDelayMs: 3200,
      maxDelayMs: 6400,
    );
  }

  /// Generates a randomized answer outcome and delay in milliseconds for one round.
  ({bool isCorrect, int delayMs}) rollRoundDecision(Random random) {
    final isCorrect = random.nextDouble() < accuracy;
    final span = (maxDelayMs - minDelayMs).clamp(1, 10000);
    final delayMs = minDelayMs + random.nextInt(span);
    return (isCorrect: isCorrect, delayMs: delayMs);
  }

  @override
  List<Object?> get props => [
    id,
    displayName,
    title,
    accuracy,
    minDelayMs,
    maxDelayMs,
  ];
}
