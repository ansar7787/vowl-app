import 'package:equatable/equatable.dart';

/// Normalized multiple-choice question used across all Mastery Duel categories.
class MasteryDuelQuestion extends Equatable {
  /// Stable quest identifier from the source curriculum batch.
  final String id;

  /// Source [GameSubtype.name] (e.g., `idioms`, `prefixSuffix`).
  final String gameTypeName;

  /// 1-based curriculum level from which this question was drawn.
  final int level;

  /// Question stem or blanked sentence displayed to the player.
  final String prompt;

  /// Between 2 and 4 unique answer choices.
  final List<String> options;

  /// Zero-based index of the correct answer within [options].
  final int correctIndex;

  /// Brief pedagogical explanation shown in the end-of-match review.
  final String explanation;

  /// Optional clean phrase for optional TTS playback.
  final String? ttsText;

  const MasteryDuelQuestion({
    required this.id,
    required this.gameTypeName,
    required this.level,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    this.ttsText,
  });

  /// Returns the canonical correct answer text.
  String get correctOption => options[correctIndex];

  @override
  List<Object?> get props => [
    id,
    gameTypeName,
    level,
    prompt,
    options,
    correctIndex,
    explanation,
    ttsText,
  ];
}
