import 'dart:math' as math;

import 'package:vowl/core/data/models/phased_quest_model.dart';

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

  /// Joins [lines] in natural order into a complete spoken paragraph.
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
