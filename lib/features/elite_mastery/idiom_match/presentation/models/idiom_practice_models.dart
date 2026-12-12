import 'package:flutter/foundation.dart';
import 'package:vowl/core/data/models/phased_quest_model.dart';

/// One situation-to-idiom match pair inside a Practice board.
@immutable
class IdiomPracticePair {
  final String situation;
  final String idiom;
  final String completedSentence;
  final String trapNote;

  const IdiomPracticePair({
    required this.situation,
    required this.idiom,
    required this.completedSentence,
    required this.trapNote,
  });

  factory IdiomPracticePair.fromJson(Map<String, dynamic> json) {
    return IdiomPracticePair(
      situation: json['situation']?.toString() ?? '',
      idiom: json['idiom']?.toString() ?? '',
      completedSentence: json['completedSentence']?.toString() ?? '',
      trapNote: json['trapNote']?.toString() ?? '',
    );
  }
}

/// Idiom chip entry in the Practice board bank (`pairIndex == -1` denotes decoy).
@immutable
class IdiomChoiceItem {
  final String idiom;
  final int pairIndex;

  const IdiomChoiceItem({required this.idiom, required this.pairIndex});
}

/// Domain model for one Practice board ("Connections Clear + Word Repair").
@immutable
class IdiomPracticeBoard {
  final String id;
  final int level;
  final String cefr;
  final String boardTitle;
  final List<IdiomPracticePair> pairs;
  final String decoyIdiom;
  final String decoyTrapNote;
  final List<String> repairSentenceWords;
  final int brokenWordIndex;
  final String fixedWord;
  final String repairExplanation;
  final String hint;

  const IdiomPracticeBoard({
    required this.id,
    required this.level,
    required this.cefr,
    required this.boardTitle,
    required this.pairs,
    required this.decoyIdiom,
    required this.decoyTrapNote,
    required this.repairSentenceWords,
    required this.brokenWordIndex,
    required this.fixedWord,
    required this.repairExplanation,
    required this.hint,
  });

  /// Returns the corrected sentence after replacing the broken word.
  String get repairedSentence {
    if (repairSentenceWords.isEmpty) return fixedWord;
    final copy = List<String>.from(repairSentenceWords);
    final safeIdx = brokenWordIndex.clamp(0, copy.length - 1);
    copy[safeIdx] = fixedWord;
    return copy.join(' ');
  }

  factory IdiomPracticeBoard.fromJson(
    Map<String, dynamic> json, {
    required int fallbackLevel,
  }) {
    final lv = (json['level'] as num?)?.toInt() ?? fallbackLevel;
    final rawPairs = json['pairs'] as List<dynamic>? ?? const [];
    final pairs = rawPairs
        .whereType<Map>()
        .map((m) => IdiomPracticePair.fromJson(Map<String, dynamic>.from(m)))
        .where((p) => p.situation.isNotEmpty && p.idiom.isNotEmpty)
        .toList();

    final rawWords = json['repairSentenceWords'] as List<dynamic>? ?? const [];
    final words = rawWords
        .map((w) => w.toString())
        .where((w) => w.isNotEmpty)
        .toList();
    final safeWords = words.isNotEmpty ? words : const ['Idiom', 'phrase'];
    final rawIdx = (json['brokenWordIndex'] as num?)?.toInt() ?? 0;

    return IdiomPracticeBoard(
      id: json['id']?.toString() ?? 'ELT_IDIOMMATCH_L${lv}_PRACTICE',
      level: lv,
      cefr: (json['cefr']?.toString().trim().isNotEmpty ?? false)
          ? json['cefr'].toString().trim().toUpperCase()
          : PhasedQuest.getCefrForLevel(lv),
      boardTitle: json['boardTitle']?.toString() ?? 'Context Match Board',
      pairs: pairs,
      decoyIdiom: json['decoyIdiom']?.toString() ?? '',
      decoyTrapNote: json['decoyTrapNote']?.toString() ?? '',
      repairSentenceWords: safeWords,
      brokenWordIndex: rawIdx.clamp(0, safeWords.length - 1),
      fixedWord: json['fixedWord']?.toString() ?? '',
      repairExplanation: json['repairExplanation']?.toString() ?? '',
      hint: json['hint']?.toString() ?? '',
    );
  }
}
