import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// A testable word candidate inside a Learn-phase naturalness check.
@immutable
class CollocationNaturalnessTest {
  final String word;
  final bool isNatural;
  final int naturalnessScore;
  final String feedback;
  final List<String> alternativePairs;

  const CollocationNaturalnessTest({
    required this.word,
    required this.isNatural,
    required this.naturalnessScore,
    required this.feedback,
    this.alternativePairs = const [],
  });

  factory CollocationNaturalnessTest.fromJson(Map<String, dynamic> json) {
    final alts =
        (json['alternativePairs'] as List<dynamic>?)
            ?.map((e) => e.toString().trim())
            .where((s) => s.isNotEmpty)
            .toList() ??
        const <String>[];
    return CollocationNaturalnessTest(
      word: (json['word'] ?? '').toString(),
      isNatural: json['isNatural'] as bool? ?? false,
      naturalnessScore: (json['naturalnessScore'] as num?)?.toInt() ?? 0,
      feedback: (json['feedback'] ?? '').toString(),
      alternativePairs: alts,
    );
  }
}

/// A related collocation pair surfaced after locking the target phrase.
@immutable
class CollocationSiblingPair {
  final String pair;
  final String audioText;

  const CollocationSiblingPair({required this.pair, required this.audioText});

  factory CollocationSiblingPair.fromJson(Map<String, dynamic> json) {
    final pair = (json['pair'] ?? '').toString();
    return CollocationSiblingPair(
      pair: pair,
      audioText: (json['audioText'] ?? pair).toString(),
    );
  }
}

/// Curriculum item for the Learn phase ("Two-Word Glue Lab").
@immutable
class CollocationLearnItem {
  final String id;
  final int level;
  final String cefr;
  final String register;
  final String topicEmoji;
  final String sceneLabel;
  final String anchor;
  final String partner;
  final String pair;
  final String sentenceWithSlot;
  final List<CollocationNaturalnessTest> naturalnessTests;
  final String coreRule;
  final List<CollocationSiblingPair> siblingPairs;
  final String textToSpeak;

  const CollocationLearnItem({
    required this.id,
    required this.level,
    required this.cefr,
    this.register = 'Everyday',
    required this.topicEmoji,
    required this.sceneLabel,
    required this.anchor,
    required this.partner,
    required this.pair,
    required this.sentenceWithSlot,
    required this.naturalnessTests,
    required this.coreRule,
    required this.siblingPairs,
    required this.textToSpeak,
  });

  factory CollocationLearnItem.fromJson(Map<String, dynamic> json) {
    final tests =
        (json['naturalnessTests'] as List<dynamic>?)
            ?.map(
              (e) => CollocationNaturalnessTest.fromJson(
                Map<String, dynamic>.from(e as Map),
              ),
            )
            .toList() ??
        const <CollocationNaturalnessTest>[];
    final siblings =
        (json['siblingPairs'] as List<dynamic>?)
            ?.map(
              (e) => CollocationSiblingPair.fromJson(
                Map<String, dynamic>.from(e as Map),
              ),
            )
            .toList() ??
        const <CollocationSiblingPair>[];

    return CollocationLearnItem(
      id: (json['id'] ?? '').toString(),
      level: (json['level'] as num?)?.toInt() ?? 1,
      cefr: (json['cefr'] ?? 'A2').toString(),
      register: (json['register'] ?? 'Everyday').toString(),
      topicEmoji: (json['topicEmoji'] ?? '🔗').toString(),
      sceneLabel: (json['sceneLabel'] ?? 'Everyday English').toString(),
      anchor: (json['anchor'] ?? '').toString(),
      partner: (json['partner'] ?? '').toString(),
      pair: (json['pair'] ?? '').toString(),
      sentenceWithSlot: (json['sentenceWithSlot'] ?? '').toString(),
      naturalnessTests: tests,
      coreRule: (json['coreRule'] ?? '').toString(),
      siblingPairs: siblings,
      textToSpeak: (json['textToSpeak'] ?? json['pair'] ?? '').toString(),
    );
  }
}

/// One highlighted unnatural phrase inside a Practice chat/email message.
@immutable
class CollocationRepairTarget {
  final String flawedPhrase;
  final String prefixText;
  final String suffixText;
  final String polishedPhrase;
  final String correctAnchor;
  final List<String> anchorChoices;
  final Map<String, String> trapFeedback;
  final String ruleTip;
  final bool isRecallSlot;

  const CollocationRepairTarget({
    required this.flawedPhrase,
    required this.prefixText,
    required this.suffixText,
    required this.polishedPhrase,
    required this.correctAnchor,
    required this.anchorChoices,
    required this.trapFeedback,
    required this.ruleTip,
    this.isRecallSlot = false,
  });

  factory CollocationRepairTarget.fromJson(Map<String, dynamic> json) {
    final rawFeedback = json['trapFeedback'] as Map<String, dynamic>? ?? {};
    final feedbackMap = <String, String>{
      for (final entry in rawFeedback.entries)
        entry.key.toLowerCase(): entry.value.toString(),
    };
    return CollocationRepairTarget(
      flawedPhrase: (json['flawedPhrase'] ?? '').toString(),
      prefixText: (json['prefixText'] ?? '').toString(),
      suffixText: (json['suffixText'] ?? '').toString(),
      polishedPhrase: (json['polishedPhrase'] ?? '').toString(),
      correctAnchor: (json['correctAnchor'] ?? '').toString(),
      anchorChoices:
          (json['anchorChoices'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const <String>[],
      trapFeedback: feedbackMap,
      ruleTip: (json['ruleTip'] ?? '').toString(),
      isRecallSlot: json['isRecallSlot'] as bool? ?? false,
    );
  }

  /// Returns O(1) trap coaching for a wrong anchor choice.
  String feedbackForChoice(String choice) {
    return trapFeedback[choice.toLowerCase()] ??
        'Try another word that pairs naturally here.';
  }
}

/// Curriculum item for the Practice phase ("Native Message Polish").
@immutable
class CollocationPracticeItem {
  final String id;
  final int level;
  final String cefr;
  final String topicEmoji;
  final String senderRole;
  final String fullPolishedMessage;
  final String hint;
  final List<CollocationRepairTarget> repairs;
  final String textToSpeak;
  final bool spotFirst;

  const CollocationPracticeItem({
    required this.id,
    required this.level,
    required this.cefr,
    required this.topicEmoji,
    required this.senderRole,
    required this.fullPolishedMessage,
    required this.hint,
    required this.repairs,
    required this.textToSpeak,
    this.spotFirst = false,
  });

  factory CollocationPracticeItem.fromJson(Map<String, dynamic> json) {
    final repairs =
        (json['repairs'] as List<dynamic>?)
            ?.map(
              (e) => CollocationRepairTarget.fromJson(
                Map<String, dynamic>.from(e as Map),
              ),
            )
            .toList() ??
        const <CollocationRepairTarget>[];

    final parsedLevel = (json['level'] as num?)?.toInt() ?? 1;
    return CollocationPracticeItem(
      id: (json['id'] ?? '').toString(),
      level: parsedLevel,
      cefr: (json['cefr'] ?? 'A2').toString(),
      topicEmoji: (json['topicEmoji'] ?? '💬').toString(),
      senderRole: (json['senderRole'] ?? 'Colleague').toString(),
      fullPolishedMessage: (json['fullPolishedMessage'] ?? '').toString(),
      hint: (json['hint'] ?? '').toString(),
      repairs: repairs,
      textToSpeak: (json['textToSpeak'] ?? json['fullPolishedMessage'] ?? '')
          .toString(),
      spotFirst: json['spotFirst'] as bool? ?? (parsedLevel >= 4),
    );
  }
}

/// Asset-backed curriculum loader for Collocations Learn & Practice phases.
class CollocationsCurriculumLoader {
  const CollocationsCurriculumLoader._();

  static String batchAssetPath(String phase, int level) {
    final safeLevel = level < 1 ? 1 : level;
    final batchStart = ((safeLevel - 1) ~/ 10) * 10 + 1;
    final batchEnd = batchStart + 9;
    return 'assets/curriculum/vocabulary/collocations_${phase}_${batchStart}_$batchEnd.json';
  }

  static Future<List<CollocationLearnItem>> loadLearnItems(
    int level, {
    AssetBundle? bundle,
  }) async {
    final activeBundle = bundle ?? rootBundle;
    final path = batchAssetPath('learn', level);
    final raw = await activeBundle.loadString(path);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final quests = (decoded['quests'] as List<dynamic>? ?? const [])
        .map(
          (e) => CollocationLearnItem.fromJson(
            Map<String, dynamic>.from(e as Map),
          ),
        )
        .where((q) => q.level == level)
        .toList();
    if (quests.isEmpty) {
      throw StateError('No learn collocations found for level $level.');
    }
    return quests;
  }

  static Future<List<CollocationPracticeItem>> loadPracticeItems(
    int level, {
    AssetBundle? bundle,
  }) async {
    final activeBundle = bundle ?? rootBundle;
    final path = batchAssetPath('practice', level);
    final raw = await activeBundle.loadString(path);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final quests = (decoded['quests'] as List<dynamic>? ?? const [])
        .map(
          (e) => CollocationPracticeItem.fromJson(
            Map<String, dynamic>.from(e as Map),
          ),
        )
        .where((q) => q.level == level)
        .toList();
    if (quests.isEmpty) {
      throw StateError('No practice collocations found for level $level.');
    }
    return quests;
  }
}
