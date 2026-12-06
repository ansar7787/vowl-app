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
    });
  });
}
