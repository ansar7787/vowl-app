import 'package:flutter/foundation.dart';

/// A single conversational reply option inside a Learn phase item.
@immutable
class LearnReplyOption {
  final String text;
  final bool isNatural;
  final String why;

  const LearnReplyOption({
    required this.text,
    required this.isNatural,
    required this.why,
  });

  factory LearnReplyOption.fromJson(Map<String, dynamic> json) =>
      LearnReplyOption(
        text: json['text']?.toString() ?? '',
        isNatural: json['isNatural'] as bool? ?? false,
        why: json['why']?.toString() ?? '',
      );
}

/// Tokenized word inside the Learn context passage.
@immutable
class LearnSentenceToken {
  final int index;
  final String display;
  final String normalized;
  final bool isTargetWord;
  final bool isClueWord;

  const LearnSentenceToken({
    required this.index,
    required this.display,
    required this.normalized,
    required this.isTargetWord,
    required this.isClueWord,
  });
}

/// Parsed Learn item supporting the Swipe Highlighter & Live Reply Check.
@immutable
class ContextCluesLearnItem {
  final String id;
  final int level;
  final String cefr;
  final String word;
  final String partOfSpeech;
  final String registerTag;
  final String topicEmoji;
  final String contextSentence;
  final List<String> clueWords;
  final String clueType;
  final String marginRule;
  final String plainMeaning;
  final List<String> collocations;
  final String replyPrompt;
  final List<LearnReplyOption> replyOptions;
  final List<LearnSentenceToken> tokens;
  final Map<String, String> helperGlosses;
  final String? contextFormat;

  const ContextCluesLearnItem({
    required this.id,
    required this.level,
    required this.cefr,
    required this.word,
    required this.partOfSpeech,
    required this.registerTag,
    required this.topicEmoji,
    required this.contextSentence,
    required this.clueWords,
    required this.clueType,
    required this.marginRule,
    required this.plainMeaning,
    required this.collocations,
    required this.replyPrompt,
    required this.replyOptions,
    required this.tokens,
    this.helperGlosses = const {},
    this.contextFormat,
  });

  String get contextLabel {
    if (contextFormat != null && contextFormat!.trim().isNotEmpty) {
      return contextFormat!.trim();
    }
    switch (registerTag.trim().toLowerCase()) {
      case 'shopping':
        return 'Shop chat';
      case 'travel':
        return 'Travel notice';
      case 'work':
      case 'office':
      case 'workplace':
        return 'Work message';
      case 'daily life':
        return 'Everyday chat';
      default:
        return registerTag;
    }
  }

  static String normalizeToken(String raw) => raw
      .toLowerCase()
      .replaceAll(RegExp(r'^[^a-z0-9-]+|[^a-z0-9-]+$'), '')
      .trim();

  factory ContextCluesLearnItem.fromJson(Map<String, dynamic> json) {
    final sentence = json['contextSentence']?.toString() ?? '';
    final targetWord = json['word']?.toString() ?? '';
    final clueWords =
        (json['clueWords'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const <String>[];

    final normalizedTarget = normalizeToken(targetWord);
    final normalizedClues = clueWords
        .map(normalizeToken)
        .where((w) => w.isNotEmpty)
        .toSet();

    final rawWords = sentence
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final tokens = <LearnSentenceToken>[];
    for (int i = 0; i < rawWords.length; i++) {
      final norm = normalizeToken(rawWords[i]);
      final isTarget = norm.isNotEmpty && norm == normalizedTarget;
      final isClue =
          !isTarget && norm.isNotEmpty && normalizedClues.contains(norm);
      tokens.add(
        LearnSentenceToken(
          index: i,
          display: rawWords[i],
          normalized: norm,
          isTargetWord: isTarget,
          isClueWord: isClue,
        ),
      );
    }

    final rawGlosses =
        json['helperGlosses'] as Map<String, dynamic>? ?? const {};
    final parsedGlosses = <String, String>{};
    rawGlosses.forEach((k, v) {
      final norm = normalizeToken(k);
      final val = v.toString().trim();
      if (norm.isNotEmpty && val.isNotEmpty) {
        parsedGlosses[norm] = val;
      }
    });

    return ContextCluesLearnItem(
      id: json['id']?.toString() ?? '',
      level: (json['level'] as num?)?.toInt() ?? 1,
      cefr: json['cefr']?.toString() ?? 'A2',
      word: targetWord,
      partOfSpeech: json['partOfSpeech']?.toString() ?? 'word',
      registerTag: json['registerTag']?.toString() ?? 'Everyday',
      topicEmoji: json['topicEmoji']?.toString() ?? '💬',
      contextSentence: sentence,
      clueWords: clueWords,
      clueType: json['clueType']?.toString() ?? 'restatement',
      marginRule: json['marginRule']?.toString() ?? '',
      plainMeaning: json['plainMeaning']?.toString() ?? '',
      collocations:
          (json['collocations'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const <String>[],
      replyPrompt: json['replyPrompt']?.toString() ?? '',
      replyOptions:
          (json['replyOptions'] as List<dynamic>?)
              ?.map(
                (e) => LearnReplyOption.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList() ??
          const <LearnReplyOption>[],
      tokens: tokens,
      helperGlosses: parsedGlosses,
      contextFormat: json['contextFormat']?.toString(),
    );
  }
}
