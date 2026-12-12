import 'dart:math' as math;

import 'package:vowl/core/utils/text_similarity_helper.dart';

/// Real-time acoustic envelope summary extracted from mic amplitude samples.
class AcousticContourSummary {
  final int pauseCount;
  final double dynamicRange;
  final bool isFlatMonotone;
  final List<double> bins;

  const AcousticContourSummary({
    required this.pauseCount,
    required this.dynamicRange,
    required this.isFlatMonotone,
    required this.bins,
  });

  static const AcousticContourSummary empty = AcousticContourSummary(
    pauseCount: 0,
    dynamicRange: 0.0,
    isFlatMonotone: false,
    bins: <double>[],
  );
}

/// Captures bounded microphone amplitude samples (`[0..1]`) to detect choppy
/// mid-phrase silence gaps, monotone delivery, and render 20-bar voice contours.
class SpeechEnvelopeTracker {
  static const int maxSamples = 400;
  static const int contourBinCount = 20;

  final List<({int ms, double level})> _samples = [];
  DateTime? _start;

  void reset() {
    _samples.clear();
    _start = null;
  }

  void start() {
    _samples.clear();
    _start = DateTime.now();
  }

  void record(double normalizedLevel) {
    final start = _start ?? DateTime.now();
    _start ??= start;
    if (_samples.length >= maxSamples) return;
    final ms = math.max(0, DateTime.now().difference(start).inMilliseconds);
    _samples.add((ms: ms, level: normalizedLevel.clamp(0.0, 1.0)));
  }

  /// Exposed for unit testing with synthetic time-stamped samples.
  void recordAt(int ms, double normalizedLevel) {
    if (_samples.length >= maxSamples) return;
    _samples.add((ms: math.max(0, ms), level: normalizedLevel.clamp(0.0, 1.0)));
  }

  AcousticContourSummary summarize() => analyzeAcousticSamples(_samples);

  static AcousticContourSummary analyzeAcousticSamples(
    List<({int ms, double level})> samples,
  ) {
    if (samples.isEmpty) return AcousticContourSummary.empty;

    const activeFloor = 0.14;
    const silenceCeiling = 0.08;
    const minPauseMs = 350;

    final firstVoiced = samples.indexWhere((s) => s.level >= activeFloor);
    final lastVoiced = samples.lastIndexWhere((s) => s.level >= activeFloor);

    int pauses = 0;
    if (firstVoiced != -1 && lastVoiced > firstVoiced) {
      int? gapStartMs;
      for (int i = firstVoiced; i <= lastVoiced; i++) {
        final s = samples[i];
        if (s.level < silenceCeiling) {
          gapStartMs ??= s.ms;
        } else {
          if (gapStartMs != null && (s.ms - gapStartMs) >= minPauseMs) {
            pauses++;
          }
          gapStartMs = null;
        }
      }
    }

    final activeLevels =
        samples
            .where((s) => s.level >= silenceCeiling)
            .map((s) => s.level)
            .toList()
          ..sort();

    double dynamicRange = 0.0;
    if (activeLevels.length >= 4) {
      final lowIdx = ((activeLevels.length - 1) * 0.2).floor();
      final highIdx = ((activeLevels.length - 1) * 0.9).floor();
      dynamicRange = (activeLevels[highIdx] - activeLevels[lowIdx]).clamp(
        0.0,
        1.0,
      );
    }

    final isFlatMonotone = activeLevels.length >= 8 && dynamicRange < 0.14;

    final minMs = samples.first.ms;
    final spanMs = math.max(1, samples.last.ms - minMs);
    final bins = List<double>.filled(contourBinCount, 0.0);
    for (final s in samples) {
      final idx = (((s.ms - minMs) / spanMs) * (contourBinCount - 1))
          .round()
          .clamp(0, contourBinCount - 1);
      if (s.level > bins[idx]) bins[idx] = s.level;
    }

    return AcousticContourSummary(
      pauseCount: pauses,
      dynamicRange: dynamicRange,
      isFlatMonotone: isFlatMonotone,
      bins: bins,
    );
  }
}

/// On-device L1 phoneme & sound-ending confusion diagnostics using STT mismatches.
class PhoneticDiagnostics {
  const PhoneticDiagnostics._();

  static const Map<String, ({List<String> swapped, String tip})>
  _confusionPairs = {
    'three': (
      swapped: ['tree', 'free'],
      tip: 'Put your tongue tip lightly between your teeth for "th".',
    ),
    'thin': (
      swapped: ['tin', 'fin'],
      tip: 'Blow soft air over your tongue tip for "th", not a hard "t".',
    ),
    'think': (
      swapped: ['sink', 'tink'],
      tip:
          'Place your tongue tip between your teeth so "th" does not sound like "s".',
    ),
    'thank': (
      swapped: ['tank', 'sank'],
      tip: 'Start "thank" with soft breath between your teeth, not a hard "t".',
    ),
    'through': (
      swapped: ['true'],
      tip: 'Hold your tongue between your teeth before gliding into "r".',
    ),
    'they': (
      swapped: ['day'],
      tip: 'Vibrate your tongue between your teeth for voiced "th", not "d".',
    ),
    'there': (
      swapped: ['dare'],
      tip:
          'Rest your tongue lightly between your teeth instead of tapping the roof.',
    ),
    'then': (
      swapped: ['den'],
      tip: 'Breathe through voiced "th" rather than stopping with "d".',
    ),
    'very': (
      swapped: ['wary', 'berry'],
      tip:
          'Touch your top teeth gently to your bottom lip for "v", do not round your lips.',
    ),
    'vine': (
      swapped: ['wine'],
      tip: 'Press top teeth lightly on your bottom lip for "v".',
    ),
    'right': (
      swapped: ['light'],
      tip: 'Curl your tongue back slightly without touching the roof for "r".',
    ),
    'read': (
      swapped: ['lead'],
      tip: 'Keep your tongue tip off the ridge behind your teeth for "r".',
    ),
    'sheep': (
      swapped: ['ship'],
      tip: 'Hold the long "ee" vowel slightly longer than short "i".',
    ),
    'seat': (
      swapped: ['sit'],
      tip: 'Stretch the "ee" sound and smile gently so it does not clip short.',
    ),
    'leave': (
      swapped: ['live'],
      tip: 'Hold the long "ee" vowel cleanly before touching lip for "v".',
    ),
    'feel': (
      swapped: ['fill'],
      tip:
          'Keep the "ee" vowel high and steady before raising your tongue for "l".',
    ),
    'she': (
      swapped: ['see'],
      tip: 'Round your lips slightly and pull your tongue back for "sh".',
    ),
    'coffee': (
      swapped: ['copy'],
      tip:
          'Blow soft air between top teeth and bottom lip for "f", not a closed "p".',
    ),
    'bad': (
      swapped: ['bed'],
      tip: 'Drop your jaw wider for the open "a" in "bad".',
    ),
    'man': (swapped: ['men'], tip: 'Open your jaw more for "a" in "man".'),
  };

  /// Returns a concise mouth-action tip if STT captured a known sound swap or
  /// clipped word ending, or `null` when nothing diagnostic applies.
  static String? detectTip({
    required List<String> targetWords,
    required Set<int> matchedIndices,
    required List<String> spokenTokens,
  }) {
    if (targetWords.isEmpty || spokenTokens.isEmpty) return null;
    final spokenSet = spokenTokens.toSet();

    for (int i = 0; i < targetWords.length; i++) {
      if (matchedIndices.contains(i)) continue;
      final cleanTarget = TextSimilarityHelper.normalize(targetWords[i]);
      if (cleanTarget.isEmpty) continue;

      final pair = _confusionPairs[cleanTarget];
      if (pair != null) {
        final hit = pair.swapped.firstWhere(
          spokenSet.contains,
          orElse: () => '',
        );
        if (hit.isNotEmpty) {
          return 'Heard "$hit" instead of "${targetWords[i]}" — ${pair.tip}';
        }
      }

      if (cleanTarget.length >= 5 &&
          (cleanTarget.endsWith('ed') || cleanTarget.endsWith('es'))) {
        final stem2 = cleanTarget.substring(0, cleanTarget.length - 2);
        final suffix = cleanTarget.substring(cleanTarget.length - 2);
        if (spokenSet.contains(stem2)) {
          return 'Finish the final "-$suffix" ending on "${targetWords[i]}".';
        }
      }
      if (cleanTarget.length >= 4) {
        final stem = cleanTarget.substring(0, cleanTarget.length - 1);
        final lastChar = cleanTarget[cleanTarget.length - 1];
        if ('dtszpk'.contains(lastChar) && spokenSet.contains(stem)) {
          return 'Finish the final "$lastChar" sound on "${targetWords[i]}".';
        }
      }
    }
    return null;
  }

  static bool _tokensMatch(String spoken, String target) {
    return spoken == target ||
        TextSimilarityHelper.isSpokenWordMatch(spoken, target) ||
        (target.length >= 4 &&
            TextSimilarityHelper.levenshteinSimilarity(spoken, target) >= 0.78);
  }

  /// Monotone ordered LCS alignment blocking scrambled bag-of-words cheats.
  static Set<int> alignSequentialWords(
    List<String> targetWords,
    List<String> spokenTokens,
    String Function(String) expandForms,
  ) {
    final n = targetWords.length;
    final m = spokenTokens.length;
    if (n == 0 || m == 0) return {};

    final targets = targetWords
        .map(
          (w) => expandForms(
            TextSimilarityHelper.normalize(w),
          ).split(' ').where((p) => p.isNotEmpty).toList(),
        )
        .toList();

    final dp = List.generate(n + 1, (_) => List<int>.filled(m + 1, 0));
    for (int i = n - 1; i >= 0; i--) {
      final parts = targets[i];
      for (int j = m - 1; j >= 0; j--) {
        int best = math.max(dp[i + 1][j], dp[i][j + 1]);
        if (parts.length == 1 && _tokensMatch(spokenTokens[j], parts[0])) {
          best = math.max(best, 1 + dp[i + 1][j + 1]);
        } else if (parts.length > 1 &&
            j + parts.length <= m &&
            List<int>.generate(
              parts.length,
              (p) => p,
            ).every((p) => _tokensMatch(spokenTokens[j + p], parts[p]))) {
          best = math.max(best, 1 + dp[i + 1][j + parts.length]);
        }
        dp[i][j] = best;
      }
    }

    final matched = <int>{};
    int i = 0, j = 0;
    while (i < n && j < m) {
      final parts = targets[i];
      if (parts.length == 1 &&
          _tokensMatch(spokenTokens[j], parts[0]) &&
          dp[i][j] == 1 + dp[i + 1][j + 1]) {
        matched.add(i++);
        j++;
      } else if (parts.length > 1 &&
          j + parts.length <= m &&
          List<int>.generate(
            parts.length,
            (p) => p,
          ).every((p) => _tokensMatch(spokenTokens[j + p], parts[p])) &&
          dp[i][j] == 1 + dp[i + 1][j + parts.length]) {
        matched.add(i++);
        j += parts.length;
      } else if (dp[i + 1][j] >= dp[i][j + 1]) {
        i++;
      } else {
        j++;
      }
    }
    return matched;
  }
}
