import 'dart:math' as math;

import 'package:vowl/core/data/models/phased_quest_model.dart';
import 'package:vowl/features/elite_mastery/domain/entities/elite_mastery_quest.dart';

/// Link descriptor connecting two adjacent story sentences in the Learn Lab.
class LearnStoryLink {
  final String fromPhrase;
  final String toPhrase;
  final String ruleTag;
  final String whyItWorks;
  final String ifSwappedWarning;

  const LearnStoryLink({
    required this.fromPhrase,
    required this.toPhrase,
    required this.ruleTag,
    required this.whyItWorks,
    required this.ifSwappedWarning,
  });

  factory LearnStoryLink.fromJson(Map<String, dynamic> json) {
    return LearnStoryLink(
      fromPhrase: json['fromPhrase']?.toString() ?? '',
      toPhrase: json['toPhrase']?.toString() ?? '',
      ruleTag: json['ruleTag']?.toString() ?? 'Story Link',
      whyItWorks: json['whyItWorks']?.toString() ?? '',
      ifSwappedWarning:
          json['ifSwappedWarning']?.toString() ??
          'Swapping these two lines breaks the timeline.',
    );
  }
}

/// Parsed Learn Phase item for Break & Link Lab.
class LearnStoryItem {
  final String id;
  final String cefr;
  final String storyTitle;
  final String realWorldUse;
  final List<String> lines;
  final List<LearnStoryLink> links;
  final String takeaway;

  const LearnStoryItem({
    required this.id,
    required this.cefr,
    required this.storyTitle,
    required this.realWorldUse,
    required this.lines,
    required this.links,
    required this.takeaway,
  });

  factory LearnStoryItem.fromJson(Map<String, dynamic> json, int level) {
    final rawLines =
        (json['lines'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
        const <String>[];
    final rawLinks =
        (json['links'] as List<dynamic>?)
            ?.whereType<Map>()
            .map((e) => LearnStoryLink.fromJson(Map<String, dynamic>.from(e)))
            .toList() ??
        const <LearnStoryLink>[];
    return LearnStoryItem(
      id: json['id']?.toString() ?? '',
      cefr: json['cefr']?.toString().trim().isNotEmpty == true
          ? json['cefr'].toString().toUpperCase()
          : PhasedQuest.getCefrForLevel(level),
      storyTitle: json['storyTitle']?.toString() ?? 'Story Flow',
      realWorldUse: json['realWorldUse']?.toString() ?? 'Clear storytelling',
      lines: rawLines,
      links: rawLinks,
      takeaway: json['takeaway']?.toString() ?? '',
    );
  }

  String get fullStoryText => lines.join(' ');
}

/// Parsed Practice Phase item for Story Doctor (Spot & Heal).
class PracticeStoryItem {
  final String id;
  final String cefr;
  final String storyTitle;
  final String realWorldUse;
  final List<String> brokenStory;
  final int glitchedIndex;
  final int targetGapIndex;
  final List<String> lineFeedback;
  final String healExplanation;
  final String hint;

  const PracticeStoryItem({
    required this.id,
    required this.cefr,
    required this.storyTitle,
    required this.realWorldUse,
    required this.brokenStory,
    required this.glitchedIndex,
    required this.targetGapIndex,
    required this.lineFeedback,
    required this.healExplanation,
    required this.hint,
  });

  factory PracticeStoryItem.fromJson(Map<String, dynamic> json, int level) {
    final rawStory =
        (json['brokenStory'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const <String>[];
    final maxIdx = math.max(0, rawStory.length - 1);
    final rawGlitch = (json['glitchedIndex'] as num?)?.toInt() ?? 0;
    final rawGap = (json['targetGapIndex'] as num?)?.toInt() ?? 0;

    return PracticeStoryItem(
      id: json['id']?.toString() ?? '',
      cefr: json['cefr']?.toString().trim().isNotEmpty == true
          ? json['cefr'].toString().toUpperCase()
          : PhasedQuest.getCefrForLevel(level),
      storyTitle: json['storyTitle']?.toString() ?? 'Story Repair',
      realWorldUse: json['realWorldUse']?.toString() ?? 'Everyday narrative',
      brokenStory: rawStory,
      glitchedIndex: rawStory.isEmpty ? 0 : rawGlitch.clamp(0, maxIdx),
      targetGapIndex: rawStory.isEmpty ? 0 : rawGap.clamp(0, maxIdx),
      lineFeedback:
          (json['lineFeedback'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const <String>[],
      healExplanation: json['healExplanation']?.toString() ?? '',
      hint: json['hint']?.toString() ?? '',
    );
  }
}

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
}
