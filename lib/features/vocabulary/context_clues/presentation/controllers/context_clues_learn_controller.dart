import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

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
  });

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
    );
  }
}

/// Manages loading, clue highlighting, and conversational reply state for Learn.
class ContextCluesLearnController {
  final ValueNotifier<bool> isLoading = ValueNotifier<bool>(true);
  final ValueNotifier<List<ContextCluesLearnItem>> items =
      ValueNotifier<List<ContextCluesLearnItem>>(const []);
  final ValueNotifier<int> currentIndex = ValueNotifier<int>(0);
  final ValueNotifier<Set<int>> paintedIndices = ValueNotifier<Set<int>>({});
  final ValueNotifier<bool> isClueUnlocked = ValueNotifier<bool>(false);
  final ValueNotifier<String?> nudgeMessage = ValueNotifier<String?>(null);
  final ValueNotifier<int?> selectedReplyIndex = ValueNotifier<int?>(null);
  final ValueNotifier<bool> isReplyCorrect = ValueNotifier<bool>(false);
  final ValueNotifier<int> shakeTick = ValueNotifier<int>(0);

  bool _disposed = false;

  ContextCluesLearnItem? get currentItem {
    final list = items.value;
    if (list.isEmpty || currentIndex.value >= list.length) return null;
    return list[currentIndex.value];
  }

  int get totalCluesForCurrent {
    final item = currentItem;
    if (item == null) return 0;
    return item.tokens.where((t) => t.isClueWord).length;
  }

  int get paintedCluesCount {
    final item = currentItem;
    if (item == null) return 0;
    return paintedIndices.value
        .where((idx) => idx < item.tokens.length && item.tokens[idx].isClueWord)
        .length;
  }

  Future<void> loadLevel(int level, {AssetBundle? bundle}) async {
    isLoading.value = true;
    try {
      final batchIndex = ((level - 1) ~/ 10) + 1;
      final start = (batchIndex - 1) * 10 + 1;
      final end = batchIndex * 10;
      final path =
          'assets/curriculum/vocabulary/contextClues_learn_${start}_$end.json';
      final loader = bundle ?? rootBundle;
      final raw = await loader.loadString(path);
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final rawQuests = map['quests'] as List<dynamic>? ?? const [];
      final parsed = rawQuests
          .map(
            (e) => ContextCluesLearnItem.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .where((item) => item.level == level)
          .toList();

      if (_disposed) return;
      items.value = parsed.isNotEmpty ? parsed : [_fallbackItem(level)];
      _resetItemState();
    } catch (_) {
      if (_disposed) return;
      items.value = [_fallbackItem(level)];
      _resetItemState();
    } finally {
      if (!_disposed) {
        isLoading.value = false;
      }
    }
  }

  void paintToken(int index) {
    final item = currentItem;
    if (item == null || index < 0 || index >= item.tokens.length) return;
    if (isClueUnlocked.value) return;

    final token = item.tokens[index];
    if (token.isClueWord) {
      if (paintedIndices.value.contains(index)) return;
      final updated = Set<int>.from(paintedIndices.value)..add(index);
      paintedIndices.value = updated;
      nudgeMessage.value = null;

      final totalClues = totalCluesForCurrent;
      final requiredClues = totalClues <= 1
          ? totalClues
          : (totalClues >= 3 ? 2 : 1);
      if (paintedCluesCount >= requiredClues) {
        // Highlight all clue tokens smoothly once threshold reached
        paintedIndices.value = item.tokens
            .where((t) => t.isClueWord)
            .map((t) => t.index)
            .toSet();
        isClueUnlocked.value = true;
      }
    } else if (!token.isTargetWord) {
      nudgeMessage.value =
          'Look closely around "${item.word}" for words that explain or contrast it.';
      shakeTick.value++;
    }
  }

  void revealAllCluesAssist() {
    final item = currentItem;
    if (item == null) return;
    paintedIndices.value = item.tokens
        .where((t) => t.isClueWord)
        .map((t) => t.index)
        .toSet();
    nudgeMessage.value = null;
    isClueUnlocked.value = true;
  }

  void selectReply(int index) {
    final item = currentItem;
    if (item == null || index < 0 || index >= item.replyOptions.length) return;
    selectedReplyIndex.value = index;
    final chosen = item.replyOptions[index];
    isReplyCorrect.value = chosen.isNatural;
    if (!chosen.isNatural) {
      shakeTick.value++;
    }
  }

  bool nextItem() {
    if (currentIndex.value < items.value.length - 1) {
      currentIndex.value++;
      _resetItemState();
      return true;
    }
    return false;
  }

  bool previousItem() {
    if (currentIndex.value > 0) {
      currentIndex.value--;
      _resetItemState();
      return true;
    }
    return false;
  }

  void _resetItemState() {
    paintedIndices.value = {};
    isClueUnlocked.value = totalCluesForCurrent == 0;
    nudgeMessage.value = null;
    selectedReplyIndex.value = null;
    isReplyCorrect.value = false;
  }

  ContextCluesLearnItem _fallbackItem(int level) {
    return ContextCluesLearnItem.fromJson({
      'id': 'FALLBACK_CC_LEARN_L$level',
      'level': level,
      'cefr': 'A2',
      'word': 'refund',
      'partOfSpeech': 'noun',
      'registerTag': 'Shopping',
      'topicEmoji': '🛍️',
      'contextSentence':
          'The jacket had a broken zipper, so the store gave Leo a full refund, returning all his money to his card.',
      'clueWords': ['returning', 'all', 'his', 'money', 'to', 'his', 'card'],
      'clueType': 'restatement',
      'marginRule':
          "'returning all his money to his card' explains 'refund' right after the comma.",
      'plainMeaning': 'money paid back',
      'collocations': ['full refund', 'ask for a refund'],
      'replyPrompt':
          "A customer says: 'These headphones do not work. Can I get a refund?' Best reply?",
      'replyOptions': [
        {
          'text':
              'Of course — with your receipt, we can return the money to your card today.',
          'isNatural': true,
          'why': "Returning the customer's money matches 'refund'.",
        },
        {
          'text': 'Yes, please pay the full price one more time.',
          'isNatural': false,
          'why': 'A refund gives money back, not charging again.',
        },
      ],
    });
  }

  void dispose() {
    _disposed = true;
    isLoading.dispose();
    items.dispose();
    currentIndex.dispose();
    paintedIndices.dispose();
    isClueUnlocked.dispose();
    nudgeMessage.dispose();
    selectedReplyIndex.dispose();
    isReplyCorrect.dispose();
    shakeTick.dispose();
  }
}
