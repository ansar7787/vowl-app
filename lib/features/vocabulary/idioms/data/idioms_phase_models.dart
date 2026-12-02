import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:vowl/core/data/models/phased_quest_model.dart';

/// Strongly-typed Learn Phase item for Idioms (Schema JL-1).
@immutable
class IdiomLearnItem {
  final String id;
  final int level;
  final String cefr;
  final int difficulty;
  final String word;
  final String topicTag;
  final List<String> formulaParts;
  final String literalImage;
  final String figurativeMeaning;
  final String plainEnglish;
  final String register;
  final String origin;
  final String commonMistake;
  final String avoidWhen;
  final String contextSentence;
  final String reactionPrompt;
  final List<String> reactionChoices;
  final String reactionAnswer;

  const IdiomLearnItem({
    required this.id,
    required this.level,
    required this.cefr,
    required this.difficulty,
    required this.word,
    required this.topicTag,
    required this.formulaParts,
    required this.literalImage,
    required this.figurativeMeaning,
    required this.plainEnglish,
    required this.register,
    required this.origin,
    this.commonMistake = '',
    required this.avoidWhen,
    required this.contextSentence,
    required this.reactionPrompt,
    required this.reactionChoices,
    required this.reactionAnswer,
  });

  factory IdiomLearnItem.fromJson(Map<String, dynamic> json) {
    final level = (json['level'] as num?)?.toInt() ?? 1;
    final word = (json['word'] as String? ?? '').trim();
    final rawParts =
        (json['formulaParts'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const [];
    final rawChoices =
        (json['reactionChoices'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const [];

    return IdiomLearnItem(
      id: json['id'] as String? ?? '',
      level: level,
      cefr:
          (json['cefr'] as String?)?.toUpperCase() ??
          PhasedQuest.getCefrForLevel(level),
      difficulty: (json['difficulty'] as num?)?.toInt() ?? 1,
      word: word,
      topicTag: json['topicTag'] as String? ?? 'Daily Life',
      formulaParts: rawParts.isNotEmpty
          ? rawParts
          : (word.isNotEmpty ? word.split(' ') : const ['IDIOM']),
      literalImage: json['literalImage'] as String? ?? '',
      figurativeMeaning:
          json['figurativeMeaning'] as String? ??
          json['definition'] as String? ??
          '',
      plainEnglish: json['plainEnglish'] as String? ?? '',
      register: json['register'] as String? ?? 'Everyday',
      origin: json['origin'] as String? ?? '',
      commonMistake: json['commonMistake'] as String? ?? '',
      avoidWhen: json['avoidWhen'] as String? ?? '',
      contextSentence: json['contextSentence'] as String? ?? '',
      reactionPrompt: json['reactionPrompt'] as String? ?? '',
      reactionChoices: rawChoices,
      reactionAnswer:
          json['reactionAnswer'] as String? ??
          (rawChoices.isNotEmpty ? rawChoices.first : ''),
    );
  }
}

/// Single cyclable word reel inside a `phraseTumbler` Practice drill.
@immutable
class IdiomReelSlot {
  final List<String> choices;
  final int correctIndex;

  const IdiomReelSlot({required this.choices, required this.correctIndex});

  factory IdiomReelSlot.fromJson(Map<String, dynamic> json) {
    final choices =
        (json['choices'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const [];
    final rawIdx = (json['correctIndex'] as num?)?.toInt() ?? 0;
    final safeIdx = choices.isEmpty ? 0 : rawIdx.clamp(0, choices.length - 1);
    return IdiomReelSlot(choices: choices, correctIndex: safeIdx);
  }
}

/// Strongly-typed Practice Phase drill for Idioms (Schema JP-1).
@immutable
class IdiomPracticeDrill {
  final String questId;
  final String cefr;
  final int difficulty;
  final String word;
  final String exerciseType;
  final String interactionType;
  final String question;
  final String sentencePrefix;
  final String sentenceSuffix;
  final List<String> connectorWords;
  final List<IdiomReelSlot> reels;
  final List<String> options;
  final int correctAnswerIndex;
  final String correctAnswer;
  final String hint;
  final String feedbackIfWrong;
  final List<String> feedbackPerOption;

  const IdiomPracticeDrill({
    required this.questId,
    required this.cefr,
    required this.difficulty,
    required this.word,
    required this.exerciseType,
    required this.interactionType,
    required this.question,
    this.sentencePrefix = '',
    this.sentenceSuffix = '',
    this.connectorWords = const [],
    this.reels = const [],
    this.options = const [],
    this.correctAnswerIndex = 0,
    this.correctAnswer = '',
    this.hint = '',
    this.feedbackIfWrong = '',
    this.feedbackPerOption = const [],
  });

  bool get isPhraseTumbler => exerciseType == 'phraseTumbler';

  factory IdiomPracticeDrill.fromJson(
    Map<String, dynamic> json, {
    required String questId,
    required String cefr,
    required int difficulty,
    required String fallbackWord,
  }) {
    final options =
        (json['options'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const [];
    final rawCorrectIdx = (json['correctAnswerIndex'] as num?)?.toInt() ?? 0;
    final safeIdx = options.isEmpty
        ? 0
        : rawCorrectIdx.clamp(0, options.length - 1);

    return IdiomPracticeDrill(
      questId: questId,
      cefr: cefr,
      difficulty: difficulty,
      word: (json['word'] as String?) ?? fallbackWord,
      exerciseType: json['exerciseType'] as String? ?? 'sceneFit',
      interactionType: json['interactionType'] as String? ?? 'sceneSelect',
      question: json['question'] as String? ?? '',
      sentencePrefix: json['sentencePrefix'] as String? ?? '',
      sentenceSuffix: json['sentenceSuffix'] as String? ?? '',
      connectorWords:
          (json['connectorWords'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      reels:
          (json['reels'] as List<dynamic>?)
              ?.map((e) => IdiomReelSlot.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      options: options,
      correctAnswerIndex: safeIdx,
      correctAnswer: json['correctAnswer'] as String? ?? '',
      hint: json['hint'] as String? ?? '',
      feedbackIfWrong: json['feedbackIfWrong'] as String? ?? '',
      feedbackPerOption:
          (json['feedbackPerOption'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }
}

/// Parses Learn Phase items for [level] from batch JSON string.
List<IdiomLearnItem> parseIdiomsLearnBatch(String jsonString, int level) {
  final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
  final rawQuests = (decoded['quests'] as List<dynamic>? ?? const []);
  final items = rawQuests
      .map((e) => IdiomLearnItem.fromJson(e as Map<String, dynamic>))
      .where((q) => q.level == level && q.word.isNotEmpty)
      .toList();
  return items;
}

/// Parses Practice Phase drills for [level] and interleaves round-robin across idioms.
List<IdiomPracticeDrill> parseIdiomsPracticeBatch(
  String jsonString,
  int level,
) {
  final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
  final rawQuests = (decoded['quests'] as List<dynamic>? ?? const []);
  final levelQuests = rawQuests
      .whereType<Map<String, dynamic>>()
      .where((q) => (q['level'] as num?)?.toInt() == level)
      .toList();

  final perIdiomQueues = <List<IdiomPracticeDrill>>[];
  var maxLen = 0;

  for (final q in levelQuests) {
    final questId = q['id'] as String? ?? '';
    final cefr =
        (q['cefr'] as String?)?.toUpperCase() ??
        PhasedQuest.getCefrForLevel(level);
    final diff = (q['difficulty'] as num?)?.toInt() ?? 1;
    final word = q['word'] as String? ?? '';
    final rawExercises = (q['exercises'] as List<dynamic>? ?? const []);
    final queue = rawExercises
        .whereType<Map<String, dynamic>>()
        .map(
          (ex) => IdiomPracticeDrill.fromJson(
            ex,
            questId: questId,
            cefr: cefr,
            difficulty: diff,
            fallbackWord: word,
          ),
        )
        .toList();
    if (queue.isNotEmpty) {
      perIdiomQueues.add(queue);
      if (queue.length > maxLen) maxLen = queue.length;
    }
  }

  // Round-robin interleave so consecutive drills never repeat the same idiom.
  final interleaved = <IdiomPracticeDrill>[];
  for (var round = 0; round < maxLen; round++) {
    for (final queue in perIdiomQueues) {
      if (round < queue.length) {
        interleaved.add(queue[round]);
      }
    }
  }
  return interleaved;
}
