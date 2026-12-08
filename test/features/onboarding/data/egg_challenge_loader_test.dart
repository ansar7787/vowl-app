import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/features/onboarding/data/egg_challenge_loader.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('EggChallengeLoader', () {
    test('loads valid JSON bundle from assets with all adaptive branches', () async {
      final bundle = await EggChallengeLoader.load();

      expect(bundle.entryEcho.bubbles.length, greaterThanOrEqualTo(4));
      expect(bundle.entryEcho.requiredCount, 2);
      expect(bundle.glitchBranches.keys, containsAll(['guided', 'challenge']));
      expect(
        bundle.runeBranches.keys,
        containsAll(['beginner', 'intermediate', 'advanced']),
      );

      for (final round in bundle.glitchBranches.values) {
        expect(round.glitchIndex, inInclusiveRange(0, round.tokens.length - 1));
        expect(round.replacementOrbs.any((o) => o.isCorrect), isTrue);
      }

      for (final round in bundle.runeBranches.values) {
        expect(round.orderedChunks.length, greaterThanOrEqualTo(3));
      }

      // Expanded pools & unique content integrity checks
      expect(bundle.echoPool.length, greaterThanOrEqualTo(6));
      for (final echo in bundle.echoPool) {
        expect(echo.id, isNotEmpty);
        expect(echo.bubbles.length, greaterThanOrEqualTo(4));
        expect(echo.requiredCount, 2);
      }

      for (final branch in ['guided', 'challenge']) {
        final pool = bundle.glitchPoolForBranch(branch);
        expect(pool.length, greaterThanOrEqualTo(5));
        final correctIndices = <int>{};
        for (final round in pool) {
          expect(round.id, isNotEmpty);
          expect(round.glitchIndex, inInclusiveRange(0, round.tokens.length - 1));
          final correctIdx = round.replacementOrbs.indexWhere((o) => o.isCorrect);
          expect(correctIdx, greaterThanOrEqualTo(0));
          expect(round.replacementOrbs.where((o) => o.isCorrect).length, 1);
          correctIndices.add(correctIdx);
        }
        // Correct answer positions vary in JSON instead of all sitting at index 0
        expect(correctIndices.length, greaterThan(1));
      }

      for (final branch in ['beginner', 'intermediate', 'advanced']) {
        final pool = bundle.runePoolForBranch(branch);
        expect(pool.length, greaterThanOrEqualTo(4));
        for (final round in pool) {
          expect(round.id, isNotEmpty);
          expect(
            round.orderedChunks.length,
            greaterThanOrEqualTo(branch == 'beginner' ? 3 : 4),
          );
          // Chunks must be distinct because tapped chunks are tracked by string value
          expect(round.orderedChunks.toSet().length, round.orderedChunks.length);
        }
      }
    });
  });
}
