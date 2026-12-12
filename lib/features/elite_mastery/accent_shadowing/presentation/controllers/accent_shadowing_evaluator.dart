import 'dart:math' as math;

import 'package:vowl/core/utils/text_similarity_helper.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_diagnostics.dart';

/// Result of evaluating a spoken transcript against a target phrase.
class ShadowMatchEvaluation {
  final Set<int> matchedIndices;
  final double fluency;
  final bool isPass;
  final String paceLabel;
  final int wpm;
  final bool isChoppy;
  final bool missedAnchors;
  final String? phoneticTip;
  final String? rhythmTip;

  const ShadowMatchEvaluation({
    required this.matchedIndices,
    required this.fluency,
    required this.isPass,
    required this.paceLabel,
    this.wpm = 0,
    this.isChoppy = false,
    this.missedAnchors = false,
    this.phoneticTip,
    this.rhythmTip,
  });
}

/// Pure, zero-cost TTS calibration and transcript evaluation utilities for Accent Shadowing.
class AccentShadowingEvaluator {
  const AccentShadowingEvaluator._();

  static const double baseTtsRate = 0.50;
  static const double minTtsRate = 0.30;
  static const double maxTtsRate = 0.58;

  /// Converts a human speed multiplier (e.g. `0.75`, `0.90`, `1.0`, `1.05`)
  /// into a calibrated `flutter_tts` rate around `0.50`.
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

  /// Dynamic timer duration scaling with both level speed and phrase word count.
  static int resolveMasteryDurationSeconds(int level, int wordCount) {
    final base = level >= 8 ? 22 : (level >= 4 ? 26 : 30);
    return math.max(base, wordCount * 2 + 12).clamp(22, 46);
  }

  static const Map<String, String> _connectedExpansions = {
    'gonna': 'going to',
    'wanna': 'want to',
    'gotta': 'got to',
    'kinda': 'kind of',
    'sorta': 'sort of',
    'outta': 'out of',
    'gimme': 'give me',
    'lemme': 'let me',
    'dunno': 'do not know',
    'cuz': 'because',
    'ya': 'you',
    'im': 'i am',
    'its': 'it is',
    'youre': 'you are',
    'dont': 'do not',
    'cant': 'cannot',
    'wont': 'will not',
    'thats': 'that is',
    'theres': 'there is',
    'whats': 'what is',
    'lets': 'let us',
  };

  /// Expands casual spoken contractions/reductions symmetrically before matching.
  static String expandConnectedForms(String normalized) {
    if (normalized.isEmpty) return '';
    return normalized
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .map((token) => _connectedExpansions[token] ?? token)
        .join(' ');
  }

  /// Target natural speaking pace (WPM) scaling by CEFR level band.
  static int resolveTargetWpm({required int difficulty, required int level}) {
    if (level <= 40 && difficulty <= 1) return 90;
    if (level <= 80 && difficulty <= 2) return 105;
    if (level <= 120 && difficulty <= 3) return 115;
    if (level <= 160 && difficulty <= 4) return 125;
    return 135;
  }

  /// Extracts a compact 1–3 word missed span so learners can replay weak links.
  static String extractMissedChunk(List<String> words, Set<int> matched) {
    if (words.isEmpty) return '';
    final missedIndices = <int>[];
    for (int i = 0; i < words.length; i++) {
      if (!matched.contains(i)) missedIndices.add(i);
    }
    if (missedIndices.isEmpty) return '';
    final start = math.max(0, missedIndices.first);
    final end = math.min(words.length, start + 3);
    return words.sublist(start, end).join(' ');
  }

  /// Evaluates spoken [transcript] sequentially against [targetWords].
  static ShadowMatchEvaluation evaluateTranscript({
    required String transcript,
    required List<String> targetWords,
    List<String> acceptedVariants = const [],
    Set<int> anchorIndices = const {},
    bool requireAnchors = false,
    double passThreshold = 0.72,
    Duration? elapsed,
    int? targetWpm,
    bool enforcePace = false,
    AcousticContourSummary? contour,
  }) {
    if (targetWords.isEmpty) {
      return const ShadowMatchEvaluation(
        matchedIndices: {},
        fluency: 0.0,
        isPass: false,
        paceLabel: 'Ready',
      );
    }

    final cleanTranscript = expandConnectedForms(
      TextSimilarityHelper.normalize(transcript),
    );
    if (cleanTranscript.isEmpty) {
      return const ShadowMatchEvaluation(
        matchedIndices: {},
        fluency: 0.0,
        isPass: false,
        paceLabel: 'Listening',
      );
    }

    final pauseLimit = targetWords.length >= 6 ? 2 : 1;
    final hasTooManyPauses =
        contour != null && contour.pauseCount >= pauseLimit;

    for (final variant in acceptedVariants) {
      final cleanVariant = expandConnectedForms(
        TextSimilarityHelper.normalize(variant),
      );
      if (cleanVariant.isNotEmpty &&
          TextSimilarityHelper.isMatch(
            cleanTranscript,
            cleanVariant,
            threshold: 0.78,
          )) {
        final wpm = computeWpm(targetWords.length, elapsed);
        final choppy =
            hasTooManyPauses ||
            _isChoppyPace(
              wordCount: targetWords.length,
              wordsMatched: true,
              elapsed: elapsed,
              wpm: wpm,
              targetWpm: targetWpm,
            );
        return ShadowMatchEvaluation(
          matchedIndices: Set<int>.from(
            List<int>.generate(targetWords.length, (i) => i),
          ),
          fluency: 1.0,
          isPass: !(enforcePace && choppy),
          paceLabel: (enforcePace && choppy)
              ? 'A bit slow ($wpm wpm)'
              : resolvePaceLabel(targetWords.length, elapsed),
          wpm: wpm,
          isChoppy: choppy,
          rhythmTip: _buildRhythmTip(choppy, contour),
        );
      }
    }

    final spokenTokens = cleanTranscript
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();

    final matched = PhoneticDiagnostics.alignSequentialWords(
      targetWords,
      spokenTokens,
      expandConnectedForms,
    );
    final wordRatio = matched.length / targetWords.length;

    final targetJoined = expandConnectedForms(
      TextSimilarityHelper.normalize(targetWords.join(' ')),
    );
    final seqSafePhraseMatch =
        wordRatio >= 0.60 &&
        TextSimilarityHelper.isMatch(
          cleanTranscript,
          targetJoined,
          threshold: 0.74,
        );
    final fluency = seqSafePhraseMatch ? math.max(wordRatio, 0.92) : wordRatio;
    final wordsMatched = seqSafePhraseMatch || fluency >= passThreshold;

    final anchorTotal = anchorIndices.length;
    final anchorHits = anchorIndices.where(matched.contains).length;
    final minAnchors = anchorTotal <= 1
        ? anchorTotal
        : (anchorTotal * 0.6).ceil();
    final anchorsOk =
        !requireAnchors || anchorTotal == 0 || anchorHits >= minAnchors;

    final wpm = computeWpm(matched.length, elapsed);
    final choppy =
        (wordsMatched && hasTooManyPauses) ||
        _isChoppyPace(
          wordCount: targetWords.length,
          wordsMatched: wordsMatched,
          elapsed: elapsed,
          wpm: wpm,
          targetWpm: targetWpm,
        );
    final isPass = wordsMatched && anchorsOk && !(enforcePace && choppy);

    return ShadowMatchEvaluation(
      matchedIndices: matched,
      fluency: fluency.clamp(0.0, 1.0),
      isPass: isPass,
      paceLabel: (enforcePace && choppy)
          ? 'A bit slow ($wpm wpm)'
          : resolvePaceLabel(matched.length, elapsed),
      wpm: wpm,
      isChoppy: choppy,
      missedAnchors: wordsMatched && !anchorsOk,
      phoneticTip: matched.length < targetWords.length
          ? PhoneticDiagnostics.detectTip(
              targetWords: targetWords,
              matchedIndices: matched,
              spokenTokens: spokenTokens,
            )
          : null,
      rhythmTip: _buildRhythmTip(wordsMatched && choppy, contour),
    );
  }

  static String? _buildRhythmTip(bool choppy, AcousticContourSummary? contour) {
    if (choppy && (contour?.pauseCount ?? 0) > 0) {
      return 'Keep your breath moving without stopping mid-phrase.';
    }
    if (contour?.isFlatMonotone == true) {
      return 'Lift your voice a bit louder on the bold key words.';
    }
    return null;
  }

  static int computeWpm(int matchedWords, Duration? elapsed) {
    if (elapsed == null || matchedWords == 0) return 0;
    final seconds = math.max(0.6, elapsed.inMilliseconds / 1000.0);
    return ((matchedWords / seconds) * 60.0).round();
  }

  static bool _isChoppyPace({
    required int wordCount,
    required bool wordsMatched,
    required Duration? elapsed,
    required int wpm,
    required int? targetWpm,
  }) {
    if (!wordsMatched || targetWpm == null || elapsed == null) return false;
    if (wordCount < 4 || elapsed.inMilliseconds < 900) return false;
    return wpm < (targetWpm * 0.68).round();
  }

  static String resolvePaceLabel(int matchedWords, Duration? elapsed) {
    if (elapsed == null || matchedWords == 0) return 'Listening';
    final wpm = computeWpm(matchedWords, elapsed);
    if (wpm >= 135) return 'Quick';
    if (wpm >= 90) return 'Natural';
    return 'Steady';
  }

  /// Picks the highest-fluency STT recognition hypothesis across candidates.
  static ({String text, ShadowMatchEvaluation eval}) evaluateCandidates({
    required List<String> candidates,
    required List<String> targetWords,
    List<String> acceptedVariants = const [],
    Set<int> anchorIndices = const {},
    bool requireAnchors = false,
    double passThreshold = 0.72,
    Duration? elapsed,
    int? targetWpm,
    bool enforcePace = false,
    AcousticContourSummary? contour,
  }) {
    var bestText = candidates.first;
    var bestEval = evaluateTranscript(
      transcript: bestText,
      targetWords: targetWords,
      acceptedVariants: acceptedVariants,
      anchorIndices: anchorIndices,
      requireAnchors: requireAnchors,
      passThreshold: passThreshold,
      elapsed: elapsed,
      targetWpm: targetWpm,
      enforcePace: enforcePace,
      contour: contour,
    );
    for (int i = 1; i < candidates.length; i++) {
      final candidateEval = evaluateTranscript(
        transcript: candidates[i],
        targetWords: targetWords,
        acceptedVariants: acceptedVariants,
        anchorIndices: anchorIndices,
        requireAnchors: requireAnchors,
        passThreshold: passThreshold,
        elapsed: elapsed,
        targetWpm: targetWpm,
        enforcePace: enforcePace,
        contour: contour,
      );
      if (candidateEval.fluency > bestEval.fluency) {
        bestEval = candidateEval;
        bestText = candidates[i];
      }
    }
    return (text: bestText, eval: bestEval);
  }
}
