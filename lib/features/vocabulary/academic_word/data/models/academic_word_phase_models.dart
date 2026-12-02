import 'package:meta/meta.dart';
import 'package:vowl/core/data/models/phased_quest_model.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

/// Three-part semantic breakdown (`Subject -> Academic Word -> Target`) for Learn.
@immutable
class AcademicLogicStrip {
  final String subject;
  final String action;
  final String target;
  final String subjectRole;
  final String actionRole;
  final String targetRole;

  const AcademicLogicStrip({
    required this.subject,
    required this.action,
    required this.target,
    required this.subjectRole,
    required this.actionRole,
    required this.targetRole,
  });

  factory AcademicLogicStrip.fromMap(
    Map<String, dynamic>? map, {
    required String fallbackWord,
  }) {
    if (map == null) {
      return AcademicLogicStrip(
        subject: 'Researchers',
        action: fallbackWord,
        target: 'the collected evidence',
        subjectRole: 'Actor / Writer',
        actionRole: 'Core academic term',
        targetRole: 'Object / Context',
      );
    }
    return AcademicLogicStrip(
      subject: (map['subject'] ?? 'Researchers').toString(),
      action: (map['action'] ?? fallbackWord).toString(),
      target: (map['target'] ?? 'the findings').toString(),
      subjectRole: (map['subjectRole'] ?? 'Actor / Subject').toString(),
      actionRole: (map['actionRole'] ?? 'Academic anchor').toString(),
      targetRole: (map['targetRole'] ?? 'Target / Outcome').toString(),
    );
  }
}

/// Side-by-side contrast between the target word and a confusable lookalike.
@immutable
class AcademicLookalikeContrast {
  final String confusableWord;
  final String differenceSummary;
  final String quickCheckQuestion;
  final List<String> quickCheckOptions;
  final int quickCheckAnswerIndex;
  final String quickCheckExplanation;

  const AcademicLookalikeContrast({
    required this.confusableWord,
    required this.differenceSummary,
    required this.quickCheckQuestion,
    required this.quickCheckOptions,
    required this.quickCheckAnswerIndex,
    required this.quickCheckExplanation,
  });

  factory AcademicLookalikeContrast.fromMap(
    Map<String, dynamic>? map, {
    required String targetWord,
  }) {
    if (map == null) {
      return AcademicLookalikeContrast(
        confusableWord: 'OPINION',
        differenceSummary: '$targetWord carries precise academic meaning.',
        quickCheckQuestion: 'Which term fits formal academic writing?',
        quickCheckOptions: [targetWord, 'OPINION'],
        quickCheckAnswerIndex: 0,
        quickCheckExplanation: '$targetWord fits objective formal writing.',
      );
    }
    final rawOpts =
        (map['quickCheckOptions'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList() ??
        [targetWord, (map['confusableWord'] ?? 'ALTERNATIVE').toString()];
    final rawIdx = (map['quickCheckAnswerIndex'] as num?)?.toInt() ?? 0;
    final safeIdx = rawOpts.isEmpty ? 0 : rawIdx.clamp(0, rawOpts.length - 1);

    return AcademicLookalikeContrast(
      confusableWord: (map['confusableWord'] ?? 'ALTERNATIVE').toString(),
      differenceSummary: (map['differenceSummary'] ?? '').toString(),
      quickCheckQuestion: (map['quickCheckQuestion'] ?? '').toString(),
      quickCheckOptions: rawOpts,
      quickCheckAnswerIndex: safeIdx,
      quickCheckExplanation: (map['quickCheckExplanation'] ?? '').toString(),
    );
  }
}

/// Typed Learn item parsed cleanly from [PhasedQuest].
@immutable
class AcademicLearnItem {
  final String id;
  final int level;
  final String cefr;
  final String word;
  final String phonetic;
  final String partOfSpeech;
  final List<String> syllables;
  final int stressIndex;
  final String academicField;
  final String definition;
  final AcademicLogicStrip logicStrip;
  final String grammarFrame;
  final String exampleSentence;
  final List<String> familyWords;
  final List<String> collocations;
  final AcademicLookalikeContrast lookalikeContrast;
  final String commonMistake;
  final String nativeTip;
  final bool isReviewTarget;

  const AcademicLearnItem({
    required this.id,
    required this.level,
    required this.cefr,
    required this.word,
    required this.phonetic,
    required this.partOfSpeech,
    required this.syllables,
    required this.stressIndex,
    required this.academicField,
    required this.definition,
    required this.logicStrip,
    required this.grammarFrame,
    required this.exampleSentence,
    required this.familyWords,
    this.collocations = const [],
    required this.lookalikeContrast,
    required this.commonMistake,
    required this.nativeTip,
    this.isReviewTarget = false,
  });

  AcademicLearnItem asReviewTarget() => AcademicLearnItem(
    id: id,
    level: level,
    cefr: cefr,
    word: word,
    phonetic: phonetic,
    partOfSpeech: partOfSpeech,
    syllables: syllables,
    stressIndex: stressIndex,
    academicField: academicField,
    definition: definition,
    logicStrip: logicStrip,
    grammarFrame: grammarFrame,
    exampleSentence: exampleSentence,
    familyWords: familyWords,
    collocations: collocations,
    lookalikeContrast: lookalikeContrast,
    commonMistake: commonMistake,
    nativeTip: nativeTip,
    isReviewTarget: true,
  );

  factory AcademicLearnItem.fromPhasedQuest(PhasedQuest quest) {
    final extra = quest.rawExtra;
    final word = (quest.word ?? extra['word'] ?? 'TERM').toString();
    final rawSyllables =
        (extra['syllables'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList() ??
        [word];
    final rawStress = (extra['stressIndex'] as num?)?.toInt() ?? 0;
    final safeStress = rawSyllables.isEmpty
        ? 0
        : rawStress.clamp(0, rawSyllables.length - 1);

    final rawFamily =
        (extra['familyWords'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        quest.familyWords;

    final rawCollocations =
        (extra['collocations'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const <String>[];

    return AcademicLearnItem(
      id: quest.id,
      level: quest.level,
      cefr: quest.cefrLevel,
      word: word,
      phonetic: (quest.pronunciation ?? extra['phonetic'] ?? '').toString(),
      partOfSpeech: (extra['partOfSpeech'] ?? 'term').toString(),
      syllables: rawSyllables,
      stressIndex: safeStress,
      academicField: (extra['academicField'] ?? 'General').toString(),
      definition: (quest.definition ?? extra['definition'] ?? '').toString(),
      logicStrip: AcademicLogicStrip.fromMap(
        extra['logicStrip'] is Map<String, dynamic>
            ? extra['logicStrip'] as Map<String, dynamic>
            : null,
        fallbackWord: word,
      ),
      grammarFrame: (extra['grammarFrame'] ?? '').toString(),
      exampleSentence: (extra['exampleSentence'] ?? quest.example ?? '')
          .toString(),
      familyWords: rawFamily,
      collocations: rawCollocations,
      lookalikeContrast: AcademicLookalikeContrast.fromMap(
        extra['lookalikeContrast'] is Map<String, dynamic>
            ? extra['lookalikeContrast'] as Map<String, dynamic>
            : null,
        targetWord: word,
      ),
      commonMistake: (quest.commonMistake ?? extra['commonMistake'] ?? '')
          .toString(),
      nativeTip: (quest.nativeTip ?? extra['nativeTip'] ?? '').toString(),
    );
  }
}

/// Base class for the 3 distinct Practice exercise types.
@immutable
sealed class AcademicPracticeExercise {
  final String word;
  final String academicField;
  final String phonetic;
  final String question;
  final String hint;

  const AcademicPracticeExercise({
    required this.word,
    required this.academicField,
    required this.phonetic,
    required this.question,
    required this.hint,
  });
}

/// Mode 1: Pair 2 contrasting academic words with 2 real-world scenarios.
@immutable
class CasePairingExercise extends AcademicPracticeExercise {
  final String scenarioA;
  final String scenarioB;
  final List<String> wordChips;
  final Map<String, String> correctMapping;
  final String feedbackCorrect;
  final String feedbackWrong;

  const CasePairingExercise({
    required super.word,
    required super.academicField,
    required super.phonetic,
    required super.question,
    required super.hint,
    required this.scenarioA,
    required this.scenarioB,
    required this.wordChips,
    required this.correctMapping,
    required this.feedbackCorrect,
    required this.feedbackWrong,
  });
}

/// Mode 2: Assemble 4 scrambled phrase chunks into an academic clause frame.
@immutable
class ClauseSkeletonExercise extends AcademicPracticeExercise {
  final String anchorConnector;
  final List<String> orderedChunks;
  final int targetChunkIndex;
  final String explanation;

  const ClauseSkeletonExercise({
    required super.word,
    required super.academicField,
    required super.phonetic,
    required super.question,
    required super.hint,
    required this.anchorConnector,
    required this.orderedChunks,
    required this.targetChunkIndex,
    required this.explanation,
  });
}

/// Single token inside a Logic Radar abstract.
@immutable
class RadarToken {
  final String text;
  final bool isAcademic;
  final bool isFlawed;

  const RadarToken({
    required this.text,
    required this.isAcademic,
    required this.isFlawed,
  });
}

/// Mode 3: Spot the illogical word inside a short report, then repair it.
@immutable
class LogicRadarExercise extends AcademicPracticeExercise {
  final List<RadarToken> tokens;
  final String flawedWord;
  final List<String> repairOptions;
  final String correctRepair;
  final List<String> feedbackPerOption;

  const LogicRadarExercise({
    required super.word,
    required super.academicField,
    required super.phonetic,
    required super.question,
    required super.hint,
    required this.tokens,
    required this.flawedWord,
    required this.repairOptions,
    required this.correctRepair,
    required this.feedbackPerOption,
  });
}

/// Stage-2 Reviewer Verdict metadata extracted cleanly from [VocabularyQuest].
@immutable
class AcademicReviewClaim {
  final String claimSentence;
  final bool isValidClaim;
  final String verdictExplanation;

  const AcademicReviewClaim({
    required this.claimSentence,
    required this.isValidClaim,
    required this.verdictExplanation,
  });

  factory AcademicReviewClaim.fromQuest(VocabularyQuest quest) {
    final review = quest.wrongCollocations;
    if (review != null && review.length >= 2) {
      final tag = review[1].trim().toUpperCase();
      final isValid = tag == 'VALID';
      final explanation = review.length >= 3 && review[2].trim().isNotEmpty
          ? review[2].trim()
          : (isValid
                ? 'Sound academic usage and accurate logic.'
                : 'Contains a grammar, preposition, or logic flaw.');
      return AcademicReviewClaim(
        claimSentence: review[0],
        isValidClaim: isValid,
        verdictExplanation: explanation,
      );
    }
    final fallbackSentence =
        quest.usageExample ??
        quest.contextSentence ??
        'The study applied ${quest.word ?? 'this term'} accurately.';
    return AcademicReviewClaim(
      claimSentence: fallbackSentence,
      isValidClaim: true,
      verdictExplanation:
          quest.explanation ?? 'Sound academic phrasing and logic.',
    );
  }
}
