import 'dart:math' as math;

import 'package:vowl/features/elite_mastery/domain/entities/elite_mastery_quest.dart';
import '../../domain/models/story_builder_phase_models.dart';

export '../../domain/models/story_builder_phase_models.dart';

/// Pure, side-effect-free logic helpers for all three Story Builder phases.
class StoryBuilderController {
  const StoryBuilderController._();

  static const int baseMasterySeconds = 40;
  static const int minMasterySeconds = 22;
  static const int maxMasterySeconds = 45;

  /// Swaps items at [index] and [index + 1] in a copy of [order].
  static List<int> swapAdjacent(List<int> order, int index) {
    if (index < 0 || index + 1 >= order.length) return order;
    final updated = List<int>.from(order);
    final tmp = updated[index];
    updated[index] = updated[index + 1];
    updated[index + 1] = tmp;
    return updated;
  }

  /// Returns `true` when [order] matches `[0, 1, ..., length - 1]`.
  static bool isNaturalOrder(List<int> order) {
    for (var i = 0; i < order.length; i++) {
      if (order[i] != i) return false;
    }
    return true;
  }

  /// Returns a specific warning explaining why a scrambled Learn order breaks logic.
  static String? swapWarningFor(LearnStoryItem item, List<int> order) {
    if (isNaturalOrder(order) || item.links.isEmpty) return null;
    for (var i = 0; i < order.length - 1; i++) {
      if (order[i] > order[i + 1] || order[i] != i) {
        final linkIndex = math.min(i, item.links.length - 1);
        final warning = item.links[linkIndex].ifSwappedWarning.trim();
        if (warning.isNotEmpty) return warning;
      }
    }
    return item.links.first.ifSwappedWarning;
  }

  /// Splits [sentence] around the first match of [phrase] into `(before, match, after)`.
  static ({String before, String match, String after}) splitHighlightSpan(
    String sentence,
    String? phrase,
  ) {
    final target = phrase?.trim() ?? '';
    if (target.isEmpty) {
      return (before: sentence, match: '', after: '');
    }
    final idx = sentence.toLowerCase().indexOf(target.toLowerCase());
    if (idx < 0) {
      return (before: sentence, match: '', after: '');
    }
    return (
      before: sentence.substring(0, idx),
      match: sentence.substring(idx, idx + target.length),
      after: sentence.substring(idx + target.length),
    );
  }

  /// Returns the Practice lines remaining after lifting [PracticeStoryItem.glitchedIndex].
  static List<String> remainingLinesForDoctor(PracticeStoryItem item) {
    final lines = <String>[];
    for (var i = 0; i < item.brokenStory.length; i++) {
      if (i != item.glitchedIndex) lines.add(item.brokenStory[i]);
    }
    return lines;
  }

  /// Inserts the lifted line at [gapIndex] and checks whether the story is healed.
  static ({bool isHealed, List<String> resultLines}) applyDoctorGap(
    PracticeStoryItem item,
    int gapIndex,
  ) {
    if (item.brokenStory.isEmpty) {
      return (isHealed: false, resultLines: const <String>[]);
    }
    final remaining = remainingLinesForDoctor(item);
    final safeGap = gapIndex.clamp(0, remaining.length);
    final lifted = item.brokenStory[item.glitchedIndex];
    final result = List<String>.from(remaining)..insert(safeGap, lifted);
    return (isHealed: safeGap == item.targetGapIndex, resultLines: result);
  }

  /// Computes scaled Mastery timer duration in seconds from [speedMultiplier].
  static int timerDurationSeconds(double? speedMultiplier) {
    final factor = (speedMultiplier != null && speedMultiplier > 0)
        ? speedMultiplier
        : 1.0;
    return (baseMasterySeconds / factor).round().clamp(
      minMasterySeconds,
      maxMasterySeconds,
    );
  }

  /// Parses comma-separated role tags from [plotStructure], padded to [count].
  static List<String> parsePlotRoles(String? plotStructure, int count) {
    final parsed =
        plotStructure
            ?.split(RegExp(r',\s*'))
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const <String>[];
    return List<String>.generate(
      count,
      (i) => i < parsed.length ? parsed[i] : 'Step ${i + 1}',
    );
  }

  /// Parses `'•'`-delimited link phrases from [shadowingFocus].
  static List<String> parseLinkCues(String? shadowingFocus) {
    if (shadowingFocus == null || shadowingFocus.trim().isEmpty) {
      return const <String>[];
    }
    return shadowingFocus
        .split('•')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  /// Returns whether [quest] has valid non-empty sentences and matching order indices.
  static bool isValidMasteryQuest(EliteMasteryQuest quest) {
    final sentences = quest.sentences;
    final correct = quest.correctOrder;
    if (sentences == null ||
        sentences.isEmpty ||
        correct == null ||
        correct.length != sentences.length) {
      return false;
    }
    for (final idx in correct) {
      if (idx < 0 || idx >= sentences.length) return false;
    }
    return true;
  }

  /// Checks whether [stitched] matches [correctOrder] exactly.
  static bool isStitchCorrect(List<int> stitched, List<int>? correctOrder) {
    if (correctOrder == null || stitched.length != correctOrder.length) {
      return false;
    }
    for (var i = 0; i < stitched.length; i++) {
      if (stitched[i] != correctOrder[i]) return false;
    }
    return true;
  }

  /// Returns the 0-based index of the first position in [stitched] that diverges
  /// from [correctOrder], or `-1` if all stitched cards match so far.
  static int findFirstBrokenSeam(List<int> stitched, List<int>? correctOrder) {
    if (correctOrder == null || stitched.isEmpty) return -1;
    final limit = math.min(stitched.length, correctOrder.length);
    for (var i = 0; i < limit; i++) {
      if (stitched[i] != correctOrder[i]) return i;
    }
    return -1;
  }

  /// Joins [stitched] indices into a flowing English story paragraph.
  static String buildStitchedParagraph(
    List<int> stitched,
    List<String> sentences,
  ) {
    return stitched
        .where((i) => i >= 0 && i < sentences.length)
        .map((i) => sentences[i].trim())
        .where((s) => s.isNotEmpty)
        .join(' ');
  }

  /// Extracts an ordered chain of linking anchor phrases across [item.links].
  static List<String> extractLinkChain(LearnStoryItem item) {
    if (item.links.isEmpty) return const <String>[];
    final chain = <String>[];
    void addUnique(String raw) {
      final clean = raw.trim();
      if (clean.isEmpty) return;
      if (chain.isNotEmpty && chain.last.toLowerCase() == clean.toLowerCase()) {
        return;
      }
      chain.add(clean);
    }

    for (final link in item.links) {
      addUnique(link.fromPhrase);
      addUnique(link.toPhrase);
    }
    return chain;
  }

  /// Removes only the card at [pos] from [stitched], keeping other cards intact.
  static List<int> removeAtPosition(List<int> stitched, int pos) {
    if (pos < 0 || pos >= stitched.length) return stitched;
    return List<int>.from(stitched)..removeAt(pos);
  }

  /// Shows explicit plot-role scaffolding (`Setup`, `Shift`, etc.) for A2
  /// (`level <= 40`) or whenever the user activates a hint on B1–C2 levels.
  static bool shouldShowRoleHints(int level, bool isHintVisible) =>
      level <= 40 || isHintVisible;

  /// Splits [paragraph] into ordered spans highlighting all non-overlapping
  /// matches from [phrases] (longest match wins on ties).
  static List<({String text, bool isHighlight})> splitMultiHighlightSpans(
    String paragraph,
    List<String> phrases,
  ) {
    if (paragraph.isEmpty) return const [];
    final targets = phrases
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    if (targets.isEmpty) {
      return [(text: paragraph, isHighlight: false)];
    }

    final lower = paragraph.toLowerCase();
    final spans = <({String text, bool isHighlight})>[];
    var cursor = 0;

    while (cursor < paragraph.length) {
      var bestIdx = -1;
      var bestLen = 0;

      for (final target in targets) {
        final idx = lower.indexOf(target.toLowerCase(), cursor);
        if (idx >= 0 &&
            (bestIdx < 0 ||
                idx < bestIdx ||
                (idx == bestIdx && target.length > bestLen))) {
          bestIdx = idx;
          bestLen = target.length;
        }
      }

      if (bestIdx < 0 || bestLen <= 0) {
        spans.add((text: paragraph.substring(cursor), isHighlight: false));
        break;
      }

      if (bestIdx > cursor) {
        spans.add((
          text: paragraph.substring(cursor, bestIdx),
          isHighlight: false,
        ));
      }
      spans.add((
        text: paragraph.substring(bestIdx, bestIdx + bestLen),
        isHighlight: true,
      ));
      cursor = bestIdx + bestLen;
    }

    return spans;
  }
}
