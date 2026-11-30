import 'package:flutter/foundation.dart';

/// Single segment inside a Story Sentiment Reverser sentence.
@immutable
class StorySegment {
  final String text;
  final bool isSlot;
  final String? slotId;

  const StorySegment({required this.text, this.isSlot = false, this.slotId});

  factory StorySegment.fromJson(Map<String, dynamic> json) => StorySegment(
    text: json['text'] as String? ?? '',
    isSlot: json['isSlot'] as bool? ?? false,
    slotId: json['slotId'] as String?,
  );
}

/// Guided Practice exercise item supporting Story Reverser and Counter-Dialogue.
@immutable
class PracticeExerciseItem {
  final String mechanic;
  final String storyTitle;
  final List<StorySegment> segments;
  final Map<String, List<String>> slotOptions;
  final Map<String, String> correctAnswers;
  final String instruction;
  final String speakerALine;
  final String speakerBTemplate;
  final List<String> wordPool;
  final List<String> correctSequence;
  final String hint;
  final String explanation;
  final Map<String, String> distractorFeedback;

  const PracticeExerciseItem({
    required this.mechanic,
    this.storyTitle = '',
    this.segments = const [],
    this.slotOptions = const {},
    this.correctAnswers = const {},
    this.instruction = '',
    this.speakerALine = '',
    this.speakerBTemplate = '',
    this.wordPool = const [],
    this.correctSequence = const [],
    this.hint = '',
    this.explanation = '',
    this.distractorFeedback = const {},
  });

  bool get isStoryReverser => mechanic == 'storyReverser';

  /// Looks up a diagnostic explanation for a chosen trap distractor [option].
  String? diagnosticForOption(String option) {
    final key = option.trim().toLowerCase();
    final msg = distractorFeedback[key];
    return (msg != null && msg.trim().isNotEmpty) ? msg : null;
  }

  factory PracticeExerciseItem.fromJson(Map<String, dynamic> json) {
    final rawSlots = json['slotOptions'] as Map<String, dynamic>? ?? const {};
    final parsedSlots = <String, List<String>>{
      for (final e in rawSlots.entries)
        e.key: (e.value as List<dynamic>? ?? const [])
            .map((v) => v.toString())
            .toList(),
    };
    final rawCorrect =
        json['correctAnswers'] as Map<String, dynamic>? ?? const {};
    final parsedCorrect = <String, String>{
      for (final e in rawCorrect.entries) e.key: e.value.toString(),
    };
    final rawDistractorFb =
        json['distractorFeedback'] as Map<String, dynamic>? ?? const {};
    final parsedDistractorFb = <String, String>{
      for (final e in rawDistractorFb.entries)
        e.key.trim().toLowerCase(): e.value.toString().trim(),
    };

    return PracticeExerciseItem(
      mechanic: json['mechanic'] as String? ?? 'storyReverser',
      storyTitle: json['storyTitle'] as String? ?? '',
      segments: (json['segments'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(StorySegment.fromJson)
          .toList(),
      slotOptions: parsedSlots,
      correctAnswers: parsedCorrect,
      instruction: json['instruction'] as String? ?? '',
      speakerALine: json['speakerALine'] as String? ?? '',
      speakerBTemplate: json['speakerBTemplate'] as String? ?? '',
      wordPool: (json['wordPool'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      correctSequence: (json['correctSequence'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      hint: json['hint'] as String? ?? '',
      explanation: json['explanation'] as String? ?? '',
      distractorFeedback: parsedDistractorFb,
    );
  }
}
