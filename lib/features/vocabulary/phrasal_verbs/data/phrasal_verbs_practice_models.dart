import 'package:meta/meta.dart';

/// Candidate particle inside an [ActionDominoExercise].
@immutable
class DominoCandidate {
  final String particle;
  final String phrase;
  final bool isCorrect;
  final String feedback;

  const DominoCandidate({
    required this.particle,
    required this.phrase,
    required this.isCorrect,
    required this.feedback,
  });

  factory DominoCandidate.fromJson(Map<String, dynamic> json) {
    return DominoCandidate(
      particle: (json['particle'] ?? '').toString(),
      phrase: (json['phrase'] ?? '').toString(),
      isCorrect: json['isCorrect'] as bool? ?? false,
      feedback: (json['feedback'] ?? '').toString(),
    );
  }
}

/// Sealed hierarchy for the 3 distinct Practice mini-games.
@immutable
sealed class PhrasalPracticeExercise {
  final String id;
  final int level;
  final String cefr;
  final String word;
  final String hint;
  String get exerciseType;

  const PhrasalPracticeExercise({
    required this.id,
    required this.level,
    required this.cefr,
    required this.word,
    required this.hint,
  });

  static PhrasalPracticeExercise? fromJson({
    required Map<String, dynamic> questMeta,
    required Map<String, dynamic> exerciseJson,
  }) {
    final id = (questMeta['id'] ?? '').toString();
    final level = (questMeta['level'] as num?)?.toInt() ?? 1;
    final cefr = (questMeta['cefr'] ?? 'A2').toString();
    final word = (questMeta['word'] ?? '').toString();
    final hint = (exerciseJson['hint'] ?? '').toString();
    final type = (exerciseJson['exerciseType'] ?? '').toString();

    switch (type) {
      case 'actionDomino':
        final candidates =
            (exerciseJson['candidates'] as List<dynamic>? ?? const [])
                .whereType<Map<String, dynamic>>()
                .map(DominoCandidate.fromJson)
                .toList();
        return ActionDominoExercise(
          id: id,
          level: level,
          cefr: cefr,
          word: word,
          hint: hint,
          triggerEmoji: (exerciseJson['triggerEmoji'] ?? '⚡').toString(),
          trigger: (exerciseJson['trigger'] ?? '').toString(),
          outcome: (exerciseJson['outcome'] ?? '').toString(),
          verb: (exerciseJson['verb'] ?? '').toString(),
          candidates: candidates,
          textToSpeak: (exerciseJson['textToSpeak'] ?? '').toString(),
        );
      case 'splitOrStick':
        final trackFb =
            (exerciseJson['trackFeedback'] as Map<String, dynamic>?) ??
            const {};
        final validTracks =
            (exerciseJson['validTracks'] as List<dynamic>? ?? const [])
                .map((e) => e.toString())
                .toSet();
        return SplitOrStickExercise(
          id: id,
          level: level,
          cefr: cefr,
          word: word,
          hint: hint,
          pill: (exerciseJson['pill'] ?? 'it').toString(),
          isPronoun: exerciseJson['isPronoun'] as bool? ?? false,
          sentencePrefix: (exerciseJson['sentencePrefix'] ?? '').toString(),
          verb: (exerciseJson['verb'] ?? '').toString(),
          particle: (exerciseJson['particle'] ?? '').toString(),
          sentenceSuffix: (exerciseJson['sentenceSuffix'] ?? '').toString(),
          validTracks: validTracks,
          splitFeedback: (trackFb['split'] ?? '').toString(),
          togetherFeedback: (trackFb['together'] ?? '').toString(),
        );
      case 'dailyPair':
        return DailyPairExercise(
          id: id,
          level: level,
          cefr: cefr,
          word: word,
          hint: hint,
          title: (exerciseJson['title'] ?? 'Daily Pair').toString(),
          step1Cue: (exerciseJson['step1Cue'] ?? '').toString(),
          step1Verb: (exerciseJson['step1Verb'] ?? '').toString(),
          step1Target: (exerciseJson['step1Target'] ?? '').toString(),
          step1Options:
              (exerciseJson['step1Options'] as List<dynamic>? ?? const [])
                  .map((e) => e.toString())
                  .toList(),
          step2Cue: (exerciseJson['step2Cue'] ?? '').toString(),
          step2Verb: (exerciseJson['step2Verb'] ?? '').toString(),
          step2Target: (exerciseJson['step2Target'] ?? '').toString(),
          step2Options:
              (exerciseJson['step2Options'] as List<dynamic>? ?? const [])
                  .map((e) => e.toString())
                  .toList(),
          explanation: (exerciseJson['explanation'] ?? '').toString(),
        );
      default:
        return null;
    }
  }
}

/// Cause-and-effect domino: Trigger -> Phrasal Verb -> Outcome.
@immutable
class ActionDominoExercise extends PhrasalPracticeExercise {
  final String triggerEmoji;
  final String trigger;
  final String outcome;
  final String verb;
  final List<DominoCandidate> candidates;
  final String textToSpeak;

  @override
  String get exerciseType => 'actionDomino';

  const ActionDominoExercise({
    required super.id,
    required super.level,
    required super.cefr,
    required super.word,
    required super.hint,
    required this.triggerEmoji,
    required this.trigger,
    required this.outcome,
    required this.verb,
    required this.candidates,
    required this.textToSpeak,
  });
}

/// Two-track sentence placement puzzle (`split` vs `together`).
@immutable
class SplitOrStickExercise extends PhrasalPracticeExercise {
  final String pill;
  final bool isPronoun;
  final String sentencePrefix;
  final String verb;
  final String particle;
  final String sentenceSuffix;
  final Set<String> validTracks;
  final String splitFeedback;
  final String togetherFeedback;

  @override
  String get exerciseType => 'splitOrStick';

  const SplitOrStickExercise({
    required super.id,
    required super.level,
    required super.cefr,
    required super.word,
    required super.hint,
    required this.pill,
    required this.isPronoun,
    required this.sentencePrefix,
    required this.verb,
    required this.particle,
    required this.sentenceSuffix,
    required this.validTracks,
    required this.splitFeedback,
    required this.togetherFeedback,
  });
}

/// Two-beat routine / opposite sequence builder.
@immutable
class DailyPairExercise extends PhrasalPracticeExercise {
  final String title;
  final String step1Cue;
  final String step1Verb;
  final String step1Target;
  final List<String> step1Options;
  final String step2Cue;
  final String step2Verb;
  final String step2Target;
  final List<String> step2Options;
  final String explanation;

  @override
  String get exerciseType => 'dailyPair';

  const DailyPairExercise({
    required super.id,
    required super.level,
    required super.cefr,
    required super.word,
    required super.hint,
    required this.title,
    required this.step1Cue,
    required this.step1Verb,
    required this.step1Target,
    required this.step1Options,
    required this.step2Cue,
    required this.step2Verb,
    required this.step2Target,
    required this.step2Options,
    required this.explanation,
  });
}
