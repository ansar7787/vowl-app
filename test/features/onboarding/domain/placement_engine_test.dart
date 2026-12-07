import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/features/onboarding/domain/placement_engine.dart';

void main() {
  group('PlacementEngine', () {
    test('nextGlitchBranch selects challenge for fast clean Round 1', () {
      const fastClean = RoundPerformance(
        roundIndex: 0,
        mistakes: 0,
        hintUsed: false,
        elapsedMs: 6500,
      );
      expect(PlacementEngine.nextGlitchBranch(fastClean), 'challenge');
    });

    test('nextGlitchBranch selects guided when hints or mistakes occur', () {
      const withMistake = RoundPerformance(
        roundIndex: 0,
        mistakes: 1,
        hintUsed: false,
        elapsedMs: 5000,
      );
      const withHint = RoundPerformance(
        roundIndex: 0,
        mistakes: 0,
        hintUsed: true,
        elapsedMs: 5000,
      );
      expect(PlacementEngine.nextGlitchBranch(withMistake), 'guided');
      expect(PlacementEngine.nextGlitchBranch(withHint), 'guided');
    });

    test('nextRuneBranch promotes strong users to advanced', () {
      const r1 = RoundPerformance(
        roundIndex: 0,
        mistakes: 0,
        hintUsed: false,
        elapsedMs: 7000,
      );
      const r2 = RoundPerformance(
        roundIndex: 1,
        mistakes: 0,
        hintUsed: false,
        elapsedMs: 8000,
      );
      expect(PlacementEngine.nextRuneBranch(r1, r2), 'advanced');
    });

    test('evaluate maps flawless fast challenge path to Advanced + Sky', () {
      const rounds = [
        RoundPerformance(
          roundIndex: 0,
          mistakes: 0,
          hintUsed: false,
          elapsedMs: 6000,
        ),
        RoundPerformance(
          roundIndex: 1,
          mistakes: 0,
          hintUsed: false,
          elapsedMs: 7000,
        ),
        RoundPerformance(
          roundIndex: 2,
          mistakes: 0,
          hintUsed: false,
          elapsedMs: 8000,
        ),
      ];

      final result = PlacementEngine.evaluate(
        rounds: rounds,
        glitchBranch: 'challenge',
        runeBranch: 'advanced',
      );

      expect(result.tier, SkillTier.advanced);
      expect(result.matchedMascotId, 'neon_parrot');
      expect(result.starterCoins, 100);
      expect(result.score, greaterThanOrEqualTo(75));
      expect(result.wasSkipped, isFalse);
    });

    test('evaluate maps mixed intermediate performance to Intermediate + Luna', () {
      const rounds = [
        RoundPerformance(
          roundIndex: 0,
          mistakes: 1,
          hintUsed: false,
          elapsedMs: 11000,
        ),
        RoundPerformance(
          roundIndex: 1,
          mistakes: 0,
          hintUsed: false,
          elapsedMs: 12000,
        ),
        RoundPerformance(
          roundIndex: 2,
          mistakes: 1,
          hintUsed: false,
          elapsedMs: 13000,
        ),
      ];

      final result = PlacementEngine.evaluate(
        rounds: rounds,
        glitchBranch: 'guided',
        runeBranch: 'intermediate',
      );

      expect(result.tier, SkillTier.intermediate);
      expect(result.matchedMascotId, 'crystal_swan');
      expect(result.starterCoins, 75);
      expect(result.score, inInclusiveRange(45, 74));
    });

    test('evaluate maps heavy hints/mistakes to Beginner + Ollie', () {
      const rounds = [
        RoundPerformance(
          roundIndex: 0,
          mistakes: 2,
          hintUsed: true,
          elapsedMs: 25000,
        ),
        RoundPerformance(
          roundIndex: 1,
          mistakes: 2,
          hintUsed: true,
          elapsedMs: 26000,
        ),
        RoundPerformance(
          roundIndex: 2,
          mistakes: 1,
          hintUsed: true,
          elapsedMs: 24000,
        ),
      ];

      final result = PlacementEngine.evaluate(
        rounds: rounds,
        glitchBranch: 'guided',
        runeBranch: 'beginner',
      );

      expect(result.tier, SkillTier.beginner);
      expect(result.matchedMascotId, 'vowl_prime');
      expect(result.starterCoins, 50);
      expect(result.score, lessThan(45));
    });

    test('fromManualTier awards standard 50 starter coins and marks skipped', () {
      final result = PlacementEngine.fromManualTier(SkillTier.advanced);
      expect(result.tier, SkillTier.advanced);
      expect(result.matchedMascotId, 'neon_parrot');
      expect(result.starterCoins, 50);
      expect(result.wasSkipped, isTrue);
    });
  });
}
