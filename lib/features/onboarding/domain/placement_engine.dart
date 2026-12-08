import 'package:flutter/foundation.dart';

/// User's discovered English starting tier from the Egg-Crack prologue.
enum SkillTier {
  beginner,
  intermediate,
  advanced;

  /// Canonical storage key persisted in SharedPreferences and Firestore.
  String get id => name;

  /// Human-readable fallback label.
  String get displayLabel => switch (this) {
    SkillTier.beginner => 'Beginner',
    SkillTier.intermediate => 'Intermediate',
    SkillTier.advanced => 'Advanced',
  };

  /// Matched free starter mascot key from `VowlAssets.mascotMap`.
  String get matchedMascotId => switch (this) {
    SkillTier.beginner => 'vowl_prime',
    SkillTier.intermediate => 'crystal_swan',
    SkillTier.advanced => 'neon_parrot',
  };

  /// Starter coin gift granted on first-time account provisioning (<= 250 cap).
  int get starterCoins => switch (this) {
    SkillTier.beginner => 50,
    SkillTier.intermediate => 75,
    SkillTier.advanced => 100,
  };

  /// Localization key for the matched buddy's hatching motivation speech.
  String get motivationL10nKey => switch (this) {
    SkillTier.beginner => 'hatching.intro_beginner',
    SkillTier.intermediate => 'hatching.intro_intermediate',
    SkillTier.advanced => 'hatching.intro_advanced',
  };

  /// Parses a stored tier identifier safely, returning `null` when unknown.
  static SkillTier? tryParse(String? raw) {
    if (raw == null) return null;
    final normalized = raw.trim().toLowerCase();
    for (final tier in SkillTier.values) {
      if (tier.name == normalized) return tier;
    }
    return null;
  }
}

/// Telemetry for one completed micro-round in the Egg-Crack challenge.
@immutable
class RoundPerformance {
  /// Zero-based round index (`0`, `1`, `2`).
  final int roundIndex;

  /// Number of incorrect taps made before completing the round.
  final int mistakes;

  /// Whether the user requested or triggered a hint during this round.
  final bool hintUsed;

  /// Active time spent solving this round in milliseconds.
  final int elapsedMs;

  /// Creates a [RoundPerformance] snapshot.
  const RoundPerformance({
    required this.roundIndex,
    required this.mistakes,
    required this.hintUsed,
    required this.elapsedMs,
  });
}

/// Final outcome computed by [PlacementEngine] after the prologue.
@immutable
class PlacementResult {
  /// Classified starting tier.
  final SkillTier tier;

  /// Silent internal fluency score (`0..100`).
  final int score;

  /// Matched starter mascot key from `VowlAssets`.
  final String matchedMascotId;

  /// Starter coin bonus awarded once on new-account provisioning.
  final int starterCoins;

  /// Whether the user skipped the 3-round game via the manual level picker.
  final bool wasSkipped;

  /// Creates a [PlacementResult].
  const PlacementResult({
    required this.tier,
    required this.score,
    required this.matchedMascotId,
    required this.starterCoins,
    this.wasSkipped = false,
  });
}

/// Pure-Dart adaptive placement & silent scoring engine for the Egg-Crack prologue.
abstract final class PlacementEngine {
  /// Standard starter coin gift when the user skips the 3-round game.
  static const int kSkippedStarterCoins = 50;

  /// Determines which Round 2 (`glitchZap`) branch to present based on Round 1.
  static String nextGlitchBranch(RoundPerformance round1) {
    final isStrong =
        round1.mistakes == 0 && !round1.hintUsed && round1.elapsedMs <= 22000;
    return isStrong ? 'challenge' : 'guided';
  }

  /// Determines which Round 3 (`runeLock`) branch to present based on Rounds 1–2.
  static String nextRuneBranch(
    RoundPerformance round1,
    RoundPerformance round2,
  ) {
    final totalMistakes = round1.mistakes + round2.mistakes;
    final usedHint = round1.hintUsed || round2.hintUsed;
    final totalMs = round1.elapsedMs + round2.elapsedMs;

    if (totalMistakes == 0 && !usedHint && totalMs <= 42000) {
      return 'advanced';
    }
    if (totalMistakes <= 2) {
      return 'intermediate';
    }
    return 'beginner';
  }

  /// Evaluates all completed rounds into a deterministic [PlacementResult].
  static PlacementResult evaluate({
    required List<RoundPerformance> rounds,
    String glitchBranch = 'guided',
    String runeBranch = 'beginner',
  }) {
    if (rounds.isEmpty) {
      return fromManualTier(SkillTier.beginner);
    }

    var score = 40;

    if (glitchBranch == 'challenge') score += 12;
    if (runeBranch == 'intermediate') {
      score += 12;
    } else if (runeBranch == 'advanced') {
      score += 24;
    }

    for (final r in rounds) {
      if (r.mistakes == 0) {
        score += 10;
      } else if (r.mistakes == 1) {
        score -= 4;
      } else {
        score -= (r.mistakes * 6).clamp(0, 16);
      }
      if (r.hintUsed) {
        score -= 6;
      }
      if (r.elapsedMs <= 9000) {
        score += 3;
      } else if (r.elapsedMs > 22000) {
        score -= 3;
      }
    }

    final allCleanNoHints = rounds.every((r) => r.mistakes == 0 && !r.hintUsed);
    final clampedScore = (allCleanNoHints ? score.clamp(55, 100) : score).clamp(
      0,
      100,
    );
    final SkillTier tier;
    if (clampedScore >= 75) {
      tier = SkillTier.advanced;
    } else if (clampedScore >= 45) {
      tier = SkillTier.intermediate;
    } else {
      tier = SkillTier.beginner;
    }

    return PlacementResult(
      tier: tier,
      score: clampedScore,
      matchedMascotId: tier.matchedMascotId,
      starterCoins: tier.starterCoins,
      wasSkipped: false,
    );
  }

  /// Builds a [PlacementResult] when the user skips the mini-game and picks a tier.
  static PlacementResult fromManualTier(SkillTier tier) {
    final defaultScore = switch (tier) {
      SkillTier.beginner => 30,
      SkillTier.intermediate => 60,
      SkillTier.advanced => 85,
    };
    return PlacementResult(
      tier: tier,
      score: defaultScore,
      matchedMascotId: tier.matchedMascotId,
      starterCoins: kSkippedStarterCoins,
      wasSkipped: true,
    );
  }
}
