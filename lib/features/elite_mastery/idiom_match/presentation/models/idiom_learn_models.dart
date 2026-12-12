import 'package:flutter/foundation.dart';
import 'package:vowl/core/data/models/phased_quest_model.dart';

/// Immutable word-level breakdown inside an Idiom Match Learn item.
@immutable
class IdiomWordToken {
  final String word;
  final String role;
  final String note;

  const IdiomWordToken({
    required this.word,
    required this.role,
    required this.note,
  });

  factory IdiomWordToken.fromJson(Map<String, dynamic> json) {
    return IdiomWordToken(
      word: json['word']?.toString() ?? '',
      role: json['role']?.toString() ?? 'Phrase Note',
      note: json['note']?.toString() ?? '',
    );
  }
}

/// Domain model for one Idiom Match Learn card ("Idiom X-Ray & Misuse Buster").
@immutable
class IdiomLearnItem {
  final String id;
  final int level;
  final String cefr;
  final String idiom;
  final String registerTag;
  final String naturalQuote;
  final List<IdiomWordToken> wordBreakdown;
  final String realMeaning;
  final String literalTrap;
  final String wrongVariant;
  final String whyWrong;
  final String sayItTip;
  final String naturalReply;
  final String avoidWhen;

  const IdiomLearnItem({
    required this.id,
    required this.level,
    required this.cefr,
    required this.idiom,
    required this.registerTag,
    required this.naturalQuote,
    required this.wordBreakdown,
    required this.realMeaning,
    required this.literalTrap,
    required this.wrongVariant,
    required this.whyWrong,
    required this.sayItTip,
    this.naturalReply = '',
    this.avoidWhen = '',
  });

  factory IdiomLearnItem.fromJson(
    Map<String, dynamic> json, {
    required int fallbackLevel,
  }) {
    final lv = (json['level'] as num?)?.toInt() ?? fallbackLevel;
    final idiom = json['idiom']?.toString().trim() ?? '';
    final rawTokens = json['wordBreakdown'] as List<dynamic>? ?? const [];
    final tokens = rawTokens
        .whereType<Map>()
        .map((m) => IdiomWordToken.fromJson(Map<String, dynamic>.from(m)))
        .where((t) => t.word.isNotEmpty)
        .toList();

    final fallbackTokens = tokens.isNotEmpty
        ? tokens
        : idiom
              .split(RegExp(r'\s+'))
              .where((w) => w.isNotEmpty)
              .map(
                (w) => IdiomWordToken(
                  word: w,
                  role: 'Phrase Word',
                  note: json['realMeaning']?.toString() ?? '',
                ),
              )
              .toList();

    return IdiomLearnItem(
      id: json['id']?.toString() ?? 'ELT_IDIOMMATCH_L${lv}_LEARN',
      level: lv,
      cefr: (json['cefr']?.toString().trim().isNotEmpty ?? false)
          ? json['cefr'].toString().trim().toUpperCase()
          : PhasedQuest.getCefrForLevel(lv),
      idiom: idiom,
      registerTag: json['registerTag']?.toString() ?? 'Everyday English',
      naturalQuote: json['naturalQuote']?.toString() ?? idiom,
      wordBreakdown: fallbackTokens,
      realMeaning: json['realMeaning']?.toString() ?? '',
      literalTrap: json['literalTrap']?.toString() ?? '',
      wrongVariant: json['wrongVariant']?.toString() ?? '',
      whyWrong: json['whyWrong']?.toString() ?? '',
      sayItTip: json['sayItTip']?.toString() ?? '',
      naturalReply: json['naturalReply']?.toString() ?? '',
      avoidWhen: json['avoidWhen']?.toString() ?? '',
    );
  }
}
