import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Top-level isolate parser for Learn phase curriculum JSON.
List<ContextualUsageLearnItem> parseLearnBatchIsolate(
  Map<String, dynamic> args,
) {
  final raw = args['json'] as String;
  final level = args['level'] as int;
  final decoded = jsonDecode(raw) as Map<String, dynamic>;
  final batchCefr = decoded['cefr'] as String? ?? 'A2';
  final rawQuests = (decoded['quests'] as List<dynamic>? ?? const [])
      .cast<Map<String, dynamic>>();

  return rawQuests
      .where((q) => (q['level'] as num?)?.toInt() == level)
      .map((q) => ContextualUsageLearnItem.fromJson(q, fallbackCefr: batchCefr))
      .toList();
}

/// Top-level isolate parser for Practice phase curriculum JSON.
List<ContextualUsagePracticeItem> parsePracticeBatchIsolate(
  Map<String, dynamic> args,
) {
  final raw = args['json'] as String;
  final level = args['level'] as int;
  final decoded = jsonDecode(raw) as Map<String, dynamic>;
  final batchCefr = decoded['cefr'] as String? ?? 'A2';
  final rawQuests = (decoded['quests'] as List<dynamic>? ?? const [])
      .cast<Map<String, dynamic>>();

  return rawQuests
      .where((q) => (q['level'] as num?)?.toInt() == level)
      .map(
        (q) => ContextualUsagePracticeItem.fromJson(q, fallbackCefr: batchCefr),
      )
      .toList();
}

/// A single stop along the Learn phase Context Scrubber.
@immutable
class ContextSceneStop {
  final String sceneLabel;
  final String contextTag;
  final String sentenceBefore;
  final String activeWord;
  final String sentenceAfter;
  final String meaningShift;
  final String whyItWorks;
  final bool isTrap;
  final String audioSentence;
  final String? audioAsset;
  final String? grammarCue;

  const ContextSceneStop({
    required this.sceneLabel,
    required this.contextTag,
    required this.sentenceBefore,
    required this.activeWord,
    required this.sentenceAfter,
    required this.meaningShift,
    required this.whyItWorks,
    required this.isTrap,
    required this.audioSentence,
    this.audioAsset,
    this.grammarCue,
  });

  factory ContextSceneStop.fromJson(Map<String, dynamic> json) {
    return ContextSceneStop(
      sceneLabel: json['sceneLabel'] as String? ?? '',
      contextTag: json['contextTag'] as String? ?? '',
      sentenceBefore: json['sentenceBefore'] as String? ?? '',
      activeWord: json['activeWord'] as String? ?? '',
      sentenceAfter: json['sentenceAfter'] as String? ?? '',
      meaningShift: json['meaningShift'] as String? ?? '',
      whyItWorks: json['whyItWorks'] as String? ?? '',
      isTrap: json['isTrap'] as bool? ?? false,
      audioSentence: json['audioSentence'] as String? ?? '',
      audioAsset: json['audioAsset'] as String?,
      grammarCue: json['grammarCue'] as String?,
    );
  }
}

/// Complete Learn-phase pair item containing 3 interactive context stops.
@immutable
class ContextualUsageLearnItem {
  final String id;
  final int level;
  final String cefr;
  final int difficulty;
  final String? register;
  final List<String> wordPair;
  final String headlineRule;
  final List<ContextSceneStop> scenes;
  final String quickMemoryHook;
  final List<String> collocations;

  const ContextualUsageLearnItem({
    required this.id,
    required this.level,
    required this.cefr,
    required this.difficulty,
    this.register,
    required this.wordPair,
    required this.headlineRule,
    required this.scenes,
    required this.quickMemoryHook,
    this.collocations = const [],
  });

  factory ContextualUsageLearnItem.fromJson(
    Map<String, dynamic> json, {
    String fallbackCefr = 'A2',
  }) {
    final scenesRaw = (json['scenes'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
    return ContextualUsageLearnItem(
      id: json['id'] as String? ?? '',
      level: (json['level'] as num?)?.toInt() ?? 1,
      cefr: json['cefr'] as String? ?? fallbackCefr,
      difficulty: (json['difficulty'] as num?)?.toInt() ?? 1,
      register: json['register'] as String?,
      wordPair: (json['wordPair'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      headlineRule: json['headlineRule'] as String? ?? '',
      scenes: scenesRaw.map(ContextSceneStop.fromJson).toList(),
      quickMemoryHook: json['quickMemoryHook'] as String? ?? '',
      collocations: (json['collocations'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .where((e) => e.trim().isNotEmpty)
          .toList(),
    );
  }
}

/// Rule bucket definition for the Practice phase pinboard.
@immutable
class ContextBucketRule {
  final String id;
  final String word;
  final String ruleLabel;

  const ContextBucketRule({
    required this.id,
    required this.word,
    required this.ruleLabel,
  });

  factory ContextBucketRule.fromJson(Map<String, dynamic> json) {
    return ContextBucketRule(
      id: json['id'] as String? ?? '',
      word: json['word'] as String? ?? '',
      ruleLabel: json['ruleLabel'] as String? ?? '',
    );
  }
}

/// Scenario card sorted into a Usage Rule Bucket in Practice Step 1.
@immutable
class ContextSortCard {
  final String id;
  final String sentence;
  final String correctBucket;
  final String clueWord;
  final String wrongBucketCoach;
  final bool isRematch;

  const ContextSortCard({
    required this.id,
    required this.sentence,
    required this.correctBucket,
    required this.clueWord,
    required this.wrongBucketCoach,
    this.isRematch = false,
  });

  ContextSortCard copyWith({bool? isRematch}) {
    return ContextSortCard(
      id: id,
      sentence: sentence,
      correctBucket: correctBucket,
      clueWord: clueWord,
      wrongBucketCoach: wrongBucketCoach,
      isRematch: isRematch ?? this.isRematch,
    );
  }

  factory ContextSortCard.fromJson(Map<String, dynamic> json) {
    return ContextSortCard(
      id: json['id'] as String? ?? '',
      sentence: json['sentence'] as String? ?? '',
      correctBucket: json['correctBucket'] as String? ?? 'A',
      clueWord: json['clueWord'] as String? ?? '',
      wrongBucketCoach: json['wrongBucketCoach'] as String? ?? '',
    );
  }
}

/// Split-sentence magnetic seam completion for Practice Step 2.
@immutable
class ContextSeamChallenge {
  final String beforeBlank;
  final String afterBlank;
  final List<String> options;
  final String correctWord;
  final String hint;
  final String explanation;
  final bool requireRecall;

  const ContextSeamChallenge({
    required this.beforeBlank,
    required this.afterBlank,
    required this.options,
    required this.correctWord,
    required this.hint,
    required this.explanation,
    this.requireRecall = false,
  });

  factory ContextSeamChallenge.fromJson(Map<String, dynamic> json) {
    return ContextSeamChallenge(
      beforeBlank: json['beforeBlank'] as String? ?? '',
      afterBlank: json['afterBlank'] as String? ?? '',
      options: (json['options'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      correctWord: json['correctWord'] as String? ?? '',
      hint: json['hint'] as String? ?? '',
      explanation: json['explanation'] as String? ?? '',
      requireRecall: json['requireRecall'] as bool? ?? false,
    );
  }
}

/// Complete Practice-phase exercise with O(1) bucket lookup.
@immutable
class ContextualUsagePracticeItem {
  final String id;
  final int level;
  final String cefr;
  final int difficulty;
  final String? register;
  final List<String> wordPair;
  final List<ContextBucketRule> buckets;
  final Map<String, ContextBucketRule> bucketById;
  final List<ContextSortCard> sortCards;
  final ContextSeamChallenge seamChallenge;
  final String audioSentence;
  final String? audioAsset;

  ContextualUsagePracticeItem({
    required this.id,
    required this.level,
    required this.cefr,
    required this.difficulty,
    this.register,
    required this.wordPair,
    required this.buckets,
    required this.sortCards,
    required this.seamChallenge,
    required this.audioSentence,
    this.audioAsset,
  }) : bucketById = {for (final b in buckets) b.id: b};

  factory ContextualUsagePracticeItem.fromJson(
    Map<String, dynamic> json, {
    String fallbackCefr = 'A2',
  }) {
    final bucketsRaw = (json['buckets'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
    final cardsRaw = (json['sortCards'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
    final seamRaw = Map<String, dynamic>.from(
      json['seamChallenge'] as Map? ?? const {},
    );

    return ContextualUsagePracticeItem(
      id: json['id'] as String? ?? '',
      level: (json['level'] as num?)?.toInt() ?? 1,
      cefr: json['cefr'] as String? ?? fallbackCefr,
      difficulty: (json['difficulty'] as num?)?.toInt() ?? 1,
      register: json['register'] as String?,
      wordPair: (json['wordPair'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      buckets: bucketsRaw.map(ContextBucketRule.fromJson).toList(),
      sortCards: cardsRaw.map(ContextSortCard.fromJson).toList(),
      seamChallenge: ContextSeamChallenge.fromJson(seamRaw),
      audioSentence: json['audioSentence'] as String? ?? '',
      audioAsset: json['audioAsset'] as String?,
    );
  }
}
