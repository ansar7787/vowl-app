import 'package:flutter/foundation.dart';

/// A target-word + clue-span + meaning tuple in Practice Clue Wire mode.
@immutable
class ClueWirePair {
  final String word;
  final String clueSpan;
  final String meaning;
  final String clueType;

  const ClueWirePair({
    required this.word,
    required this.clueSpan,
    required this.meaning,
    required this.clueType,
  });

  factory ClueWirePair.fromJson(Map<String, dynamic> json) => ClueWirePair(
    word: json['word']?.toString() ?? '',
    clueSpan: json['clueSpan']?.toString() ?? '',
    meaning: json['meaning']?.toString() ?? '',
    clueType: json['clueType']?.toString() ?? 'Context',
  );
}

/// Union item model for Practice exercises (`clueWire` or `clashFixer`).
@immutable
class ContextCluesPracticeItem {
  final String id;
  final int level;
  final String cefr;
  final String mode; // 'clueWire' or 'clashFixer'
  final String passage;
  final String hint;
  final String explanation;

  // clueWire fields
  final List<ClueWirePair> pairs;
  final String decoyMeaning;

  // clashFixer fields
  final String wrongWord;
  final String clashingClue;
  final List<String> repairWords;
  final String correctRepair;
  final Map<String, String> trapReasons;
  final bool isReviewFlashback;

  const ContextCluesPracticeItem({
    required this.id,
    required this.level,
    required this.cefr,
    required this.mode,
    required this.passage,
    required this.hint,
    required this.explanation,
    this.pairs = const [],
    this.decoyMeaning = '',
    this.wrongWord = '',
    this.clashingClue = '',
    this.repairWords = const [],
    this.correctRepair = '',
    this.trapReasons = const {},
    this.isReviewFlashback = false,
  });

  ContextCluesPracticeItem asReviewFlashback() => ContextCluesPracticeItem(
    id: id,
    level: level,
    cefr: cefr,
    mode: mode,
    passage: passage,
    hint: hint,
    explanation: explanation,
    pairs: pairs,
    decoyMeaning: decoyMeaning,
    wrongWord: wrongWord,
    clashingClue: clashingClue,
    repairWords: repairWords,
    correctRepair: correctRepair,
    trapReasons: trapReasons,
    isReviewFlashback: true,
  );

  bool get isClueWire => mode == 'clueWire';

  factory ContextCluesPracticeItem.fromJson(Map<String, dynamic> json) {
    final rawTrap = json['trapReasons'] as Map<String, dynamic>? ?? const {};
    return ContextCluesPracticeItem(
      id: json['id']?.toString() ?? '',
      level: (json['level'] as num?)?.toInt() ?? 1,
      cefr: json['cefr']?.toString() ?? 'A2',
      mode: json['mode']?.toString() ?? 'clueWire',
      passage: json['passage']?.toString() ?? '',
      hint: json['hint']?.toString() ?? '',
      explanation: json['explanation']?.toString() ?? '',
      pairs:
          (json['pairs'] as List<dynamic>?)
              ?.map(
                (e) =>
                    ClueWirePair.fromJson(Map<String, dynamic>.from(e as Map)),
              )
              .toList() ??
          const [],
      decoyMeaning: json['decoyMeaning']?.toString() ?? '',
      wrongWord: json['wrongWord']?.toString() ?? '',
      clashingClue: json['clashingClue']?.toString() ?? '',
      repairWords:
          (json['repairWords'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      correctRepair: json['correctRepair']?.toString() ?? '',
      trapReasons: rawTrap.map((k, v) => MapEntry(k, v.toString())),
    );
  }
}
