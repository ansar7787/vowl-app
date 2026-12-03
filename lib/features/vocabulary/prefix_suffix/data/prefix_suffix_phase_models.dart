import 'package:meta/meta.dart';
import 'package:vowl/features/vocabulary/domain/utils/vocabulary_parse_utils.dart';

/// Typed Learn-phase combination entry for Prefix & Suffix ("Affix Tumbler").
@immutable
class PrefixSuffixDialCombination {
  final String prefix;
  final String suffix;
  final String combinedWord;
  final String affixMeaning;
  final String definition;
  final String contextSentence;

  const PrefixSuffixDialCombination({
    required this.prefix,
    required this.suffix,
    required this.combinedWord,
    required this.affixMeaning,
    required this.definition,
    required this.contextSentence,
  });

  String get affix => prefix.isNotEmpty ? prefix : suffix;
  String get affixType => prefix.isNotEmpty ? 'prefix' : 'suffix';

  factory PrefixSuffixDialCombination.fromJson(Map<String, dynamic> json) =>
      PrefixSuffixDialCombination(
        prefix: VocabularyParseUtils.asString(json['prefix']),
        suffix: VocabularyParseUtils.asString(json['suffix']),
        combinedWord: VocabularyParseUtils.asString(json['combinedWord']),
        affixMeaning: VocabularyParseUtils.asString(json['affixMeaning']),
        definition: VocabularyParseUtils.asString(json['definition']),
        contextSentence: VocabularyParseUtils.asString(json['context']),
      );
}

/// Typed Learn-phase quest model over `prefixSuffix_learn_*.json`.
@immutable
class PrefixSuffixLearnQuest {
  final String id;
  final int level;
  final String cefr;
  final String rootWord;
  final String rootMeaning;
  final String affix;
  final String affixType;
  final List<PrefixSuffixDialCombination> combinations;

  const PrefixSuffixLearnQuest({
    required this.id,
    required this.level,
    required this.cefr,
    required this.rootWord,
    required this.rootMeaning,
    required this.affix,
    required this.affixType,
    required this.combinations,
  });

  factory PrefixSuffixLearnQuest.fromJson(
    Map<String, dynamic> json, {
    int fallbackLevel = 1,
  }) {
    final level = VocabularyParseUtils.asInt(
      json['level'],
      fallback: fallbackLevel,
    );
    final rawCombs = json['dialCombinations'];
    final parsedCombs = rawCombs is List
        ? rawCombs
              .whereType<Map>()
              .map(
                (c) => PrefixSuffixDialCombination.fromJson(
                  Map<String, dynamic>.from(c),
                ),
              )
              .toList()
        : <PrefixSuffixDialCombination>[];
    if (parsedCombs.isEmpty) {
      parsedCombs.add(
        PrefixSuffixDialCombination(
          prefix: VocabularyParseUtils.asString(
            json['affix'],
            fallback: 'PRE-',
          ),
          suffix: '',
          combinedWord: VocabularyParseUtils.asString(
            json['combinedWord'],
            fallback: 'PREVIEW',
          ),
          affixMeaning: VocabularyParseUtils.asString(
            json['affixMeaning'],
            fallback: 'In advance',
          ),
          definition: VocabularyParseUtils.asString(json['definition']),
          contextSentence: VocabularyParseUtils.asString(json['context']),
        ),
      );
    }

    return PrefixSuffixLearnQuest(
      id: VocabularyParseUtils.asString(json['id']),
      level: level,
      cefr: VocabularyParseUtils.asString(
        json['cefr'],
        fallback: VocabularyParseUtils.cefrForLevel(level),
      ),
      rootWord: VocabularyParseUtils.asString(
        json['rootWord'],
        fallback: 'WORD',
      ),
      rootMeaning: VocabularyParseUtils.asString(json['rootMeaning']),
      affix: VocabularyParseUtils.asString(json['affix'], fallback: 'PRE-'),
      affixType: VocabularyParseUtils.asString(
        json['affixType'],
        fallback: 'prefix',
      ),
      combinations: parsedCombs,
    );
  }
}

/// Typed Practice-phase quest model over `prefixSuffix_practice_*.json`.
@immutable
class PrefixSuffixPracticeQuest {
  final String id;
  final int level;
  final String cefr;
  final String rootWord;
  final String rootMeaning;
  final String contextSentence;
  final String correctAnswer;
  final String? targetWord;
  final List<String> options;
  final String hint;
  final String explanation;

  const PrefixSuffixPracticeQuest({
    required this.id,
    required this.level,
    required this.cefr,
    required this.rootWord,
    required this.rootMeaning,
    required this.contextSentence,
    required this.correctAnswer,
    this.targetWord,
    required this.options,
    required this.hint,
    required this.explanation,
  });

  factory PrefixSuffixPracticeQuest.fromJson(
    Map<String, dynamic> json, {
    int fallbackLevel = 1,
  }) {
    final level = VocabularyParseUtils.asInt(
      json['level'],
      fallback: fallbackLevel,
    );
    final opts = VocabularyParseUtils.asStringList(
      json['options'] ?? json['tumblerWheelOptions'],
    );
    return PrefixSuffixPracticeQuest(
      id: VocabularyParseUtils.asString(json['id']),
      level: level,
      cefr: VocabularyParseUtils.asString(
        json['cefr'],
        fallback: VocabularyParseUtils.cefrForLevel(level),
      ),
      rootWord: VocabularyParseUtils.asString(
        json['rootWord'],
        fallback: 'WORD',
      ),
      rootMeaning: VocabularyParseUtils.asString(json['rootMeaning']),
      contextSentence: VocabularyParseUtils.asString(
        json['contextSentence'] ?? json['clueSentence'],
      ),
      correctAnswer: VocabularyParseUtils.asString(
        json['correctAnswer'] ?? json['targetAffix'],
      ),
      targetWord: json['targetWord'] as String?,
      options: opts,
      hint: VocabularyParseUtils.asString(json['hint']),
      explanation: VocabularyParseUtils.asString(
        json['explanation'] ?? json['jamExplanation'],
      ),
    );
  }
}
