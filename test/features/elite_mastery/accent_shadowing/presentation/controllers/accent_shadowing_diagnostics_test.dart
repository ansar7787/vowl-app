import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_diagnostics.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_evaluator.dart';

void main() {
  group('Sequential alignment, anchor weighting & acoustic diagnostics', () {
    test('blocks scrambled bag-of-words cheats via monotone LCS alignment', () {
      final scrambled = AccentShadowingEvaluator.evaluateTranscript(
        transcript: 'tomorrow you see',
        targetWords: const ['See', 'you', 'tomorrow.'],
      );
      expect(scrambled.matchedIndices.length, 1);
      expect(scrambled.isPass, isFalse);
      expect(scrambled.fluency, lessThan(0.5));
    });

    test(
      'requireAnchors blocks Mastery pass when bold key words are skipped',
      () {
        final missedKeyWord = AccentShadowingEvaluator.evaluateTranscript(
          transcript: 'I like to have a quick',
          targetWords: const ['I', 'would', 'like', 'to', 'have', 'a', 'chat.'],
          anchorIndices: const {1, 6},
          requireAnchors: true,
          passThreshold: 0.70,
        );
        expect(missedKeyWord.missedAnchors, isTrue);
        expect(missedKeyWord.isPass, isFalse);
      },
    );

    test(
      'SpeechEnvelopeTracker detects mid-phrase pauses, monotone, and 20 contour bins',
      () {
        final choppyTracker = SpeechEnvelopeTracker();
        choppyTracker.recordAt(0, 0.65);
        choppyTracker.recordAt(150, 0.72);
        choppyTracker.recordAt(250, 0.02);
        choppyTracker.recordAt(720, 0.03); // 470ms mid-phrase silence gap
        choppyTracker.recordAt(820, 0.80);

        final contour = choppyTracker.summarize();
        expect(contour.pauseCount, 1);
        expect(contour.bins.length, SpeechEnvelopeTracker.contourBinCount);

        final evalChoppy = AccentShadowingEvaluator.evaluateTranscript(
          transcript: 'See you tomorrow',
          targetWords: const ['See', 'you', 'tomorrow.'],
          enforcePace: true,
          contour: contour,
        );
        expect(evalChoppy.isChoppy, isTrue);
        expect(evalChoppy.isPass, isFalse);
        expect(evalChoppy.rhythmTip, contains('breath moving'));

        final flatTracker = SpeechEnvelopeTracker();
        for (int i = 0; i < 10; i++) {
          flatTracker.recordAt(i * 100, 0.42);
        }
        final flatContour = flatTracker.summarize();
        expect(flatContour.isFlatMonotone, isTrue);
      },
    );

    test(
      'PhoneticDiagnostics catches known L1 sound swaps and dropped endings',
      () {
        final thTip = PhoneticDiagnostics.detectTip(
          targetWords: const ['Please', 'send', 'three', 'copies.'],
          matchedIndices: const {0, 1, 3},
          spokenTokens: const ['please', 'send', 'tree', 'copies'],
        );
        expect(thTip, contains('Heard "tree" instead of "three"'));

        final endTip = PhoneticDiagnostics.detectTip(
          targetWords: const ['I', 'worked', 'late.'],
          matchedIndices: const {0, 2},
          spokenTokens: const ['i', 'work', 'late'],
        );
        expect(endTip, contains('Finish the final "-ed" ending'));
      },
    );
  });
}
