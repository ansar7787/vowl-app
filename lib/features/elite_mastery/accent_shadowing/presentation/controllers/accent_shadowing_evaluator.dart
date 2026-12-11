import 'dart:math' as math;

import 'package:vowl/core/utils/text_similarity_helper.dart';

/// Result of evaluating a spoken transcript against a target phrase.
class ShadowMatchEvaluation {
  final Set<int> matchedIndices;
  final double fluency;
  final bool isPass;
  final String paceLabel;

  const ShadowMatchEvaluation({
    required this.matchedIndices,
    required this.fluency,
    required this.isPass,
    required this.paceLabel,
  });
}

/// Pure, zero-cost TTS calibration and transcript evaluation utilities for Accent Shadowing.
class AccentShadowingEvaluator {
  const AccentShadowingEvaluator._();

  static const double baseTtsRate = 0.44;
  static const double minTtsRate = 0.28;
  static const double maxTtsRate = 0.54;

  /// Converts a human speed multiplier (e.g. `0.75`, `0.90`, `1.0`, `1.05`)
  /// into a calibrated `flutter_tts` rate around `0.44`.
  static double toCalibratedTtsRate(double multiplier) {
    return (baseTtsRate * multiplier).clamp(minTtsRate, maxTtsRate);
  }

  /// Formats a flat word-by-word string so device TTS inserts crisp pauses.
  static String toSpacedFlatText(String targetPhrase) {
    final words = targetPhrase
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    return words.join(', ');
  }

  /// Evaluates spoken [transcript] against [targetWords] using [TextSimilarityHelper].
  static ShadowMatchEvaluation evaluateTranscript({
    required String transcript,
    required List<String> targetWords,
    List<String> acceptedVariants = const [],
    double passThreshold = 0.72,
    Duration? elapsed,
  }) {
    if (targetWords.isEmpty) {
      return const ShadowMatchEvaluation(
        matchedIndices: {},
        fluency: 0.0,
        isPass: false,
        paceLabel: 'Ready',
      );
    }

    final cleanTranscript = TextSimilarityHelper.normalize(transcript);
    if (cleanTranscript.isEmpty) {
      return const ShadowMatchEvaluation(
        matchedIndices: {},
        fluency: 0.0,
        isPass: false,
        paceLabel: 'Listening...',
      );
    }

    final targetJoined = TextSimilarityHelper.normalize(targetWords.join(' '));

    for (final variant in acceptedVariants) {
      if (variant.isNotEmpty &&
          TextSimilarityHelper.isMatch(
            cleanTranscript,
            variant,
            threshold: 0.78,
          )) {
        return ShadowMatchEvaluation(
          matchedIndices: Set<int>.from(
            List<int>.generate(targetWords.length, (i) => i),
          ),
          fluency: 1.0,
          isPass: true,
          paceLabel: resolvePaceLabel(targetWords.length, elapsed),
        );
      }
    }

    final spokenTokens = cleanTranscript
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();

    final matched = <int>{};
    for (int i = 0; i < targetWords.length; i++) {
      final targetNorm = TextSimilarityHelper.normalize(targetWords[i]);
      if (targetNorm.isEmpty) continue;
      for (final spokenToken in spokenTokens) {
        if (spokenToken == targetNorm ||
            TextSimilarityHelper.isSpokenWordMatch(spokenToken, targetNorm) ||
            (targetNorm.length >= 4 &&
                TextSimilarityHelper.levenshteinSimilarity(
                      spokenToken,
                      targetNorm,
                    ) >=
                    0.78)) {
          matched.add(i);
          break;
        }
      }
    }

    final wordRatio = matched.length / targetWords.length;
    final phraseMatch = TextSimilarityHelper.isMatch(
      cleanTranscript,
      targetJoined,
      threshold: 0.74,
    );
    final fluency = phraseMatch ? math.max(wordRatio, 0.92) : wordRatio;
    final isPass = phraseMatch || fluency >= passThreshold;

    return ShadowMatchEvaluation(
      matchedIndices: matched,
      fluency: fluency.clamp(0.0, 1.0),
      isPass: isPass,
      paceLabel: resolvePaceLabel(matched.length, elapsed),
    );
  }

  static String resolvePaceLabel(int matchedWords, Duration? elapsed) {
    if (elapsed == null || matchedWords == 0) return 'Listening';
    final seconds = math.max(0.6, elapsed.inMilliseconds / 1000.0);
    final wpm = (matchedWords / seconds) * 60.0;
    if (wpm >= 135) return 'Fast Native';
    if (wpm >= 90) return 'Natural';
    return 'Steady';
  }
}
