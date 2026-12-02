import 'package:flutter/foundation.dart';
import 'package:vowl/features/vocabulary/academic_word/academic_word_constants.dart';
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_models.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

/// Controller managing Mastery ("Peer Review Blitz") local UI & combo state.
class AcademicWordMasteryController {
  /// Selected option index in Stage 1 (`null` while awaiting snap).
  final ValueNotifier<int?> selectedOptionIndex = ValueNotifier(null);

  /// Incorrect option index last tapped in Stage 1 (for rose highlight & shake).
  final ValueNotifier<int?> wrongOptionIndex = ValueNotifier(null);

  /// Index of a distractor dimmed when the user activates a hint in Stage 1.
  final ValueNotifier<int?> eliminatedOptionIndex = ValueNotifier(null);

  /// Whether Stage 1 (Manuscript Gap Snap) passed and Stage 2 (Verdict) is active.
  final ValueNotifier<bool> stage1Locked = ValueNotifier(false);

  /// Whether the learner submitted Stage 2 (Reviewer Verdict) — used to select
  /// Stage-2 feedback explanation inside [GameFeedbackCard].
  final ValueNotifier<bool> answeredInStage2 = ValueNotifier(false);

  /// User's chosen Stage-2 verdict (`true` = Valid, `false` = Flawed, `null` = pending).
  final ValueNotifier<bool?> stage2Choice = ValueNotifier(null);

  /// Consecutive clean quest clears in the current Mastery session.
  final ValueNotifier<int> comboStreak = ValueNotifier(0);

  /// Whether Stage 1 uses Spell It (zero-options letter assembly) vs 4-card snap.
  final ValueNotifier<bool> blindRecallMode = ValueNotifier(false);

  /// Whether Stage 1 masks the printed passage so learners listen first.
  final ValueNotifier<bool> listenOnlyMode = ValueNotifier(false);

  /// Cached Stage-2 claim for the active quest.
  AcademicReviewClaim? _cachedClaim;
  String? _cachedQuestId;

  int get multiplier {
    final s = comboStreak.value;
    if (s >= AcademicWordConstants.streakTier3) return 3;
    if (s >= AcademicWordConstants.streakTier2) return 2;
    return 1;
  }

  AcademicReviewClaim getReviewClaim(VocabularyQuest quest) {
    if (_cachedQuestId != quest.id || _cachedClaim == null) {
      _cachedQuestId = quest.id;
      _cachedClaim = AcademicReviewClaim.fromQuest(quest);
    }
    return _cachedClaim!;
  }

  void applyHintElimination(VocabularyQuest quest) {
    if (stage1Locked.value || eliminatedOptionIndex.value != null) return;
    final options = quest.options;
    if (options == null || options.length < 2) return;
    final correct = quest.correctAnswer?.trim().toLowerCase() ?? '';
    for (var i = 0; i < options.length; i++) {
      if (i != quest.correctAnswerIndex &&
          options[i].trim().toLowerCase() != correct) {
        eliminatedOptionIndex.value = i;
        break;
      }
    }
  }

  /// Evaluates Stage 1 tap. Returns `true` if exact word matched.
  bool submitStage1Option(int index, VocabularyQuest quest) {
    final options = quest.options;
    if (options == null || index < 0 || index >= options.length) {
      return false;
    }
    if (eliminatedOptionIndex.value == index || stage1Locked.value) {
      return false;
    }

    final chosen = options[index].trim().toLowerCase();
    final expected = quest.correctAnswer?.trim().toLowerCase() ?? '';
    final matched =
        chosen == expected ||
        (quest.correctAnswerIndex != null && index == quest.correctAnswerIndex);

    selectedOptionIndex.value = index;
    if (matched) {
      wrongOptionIndex.value = null;
      stage1Locked.value = true;
      return true;
    } else {
      wrongOptionIndex.value = index;
      answeredInStage2.value = false;
      comboStreak.value = 0;
      return false;
    }
  }

  /// Evaluates Stage 1 zero-options spelling input. Returns `true` if exact word matched.
  bool submitStage1Word(String typedWord, VocabularyQuest quest) {
    if (stage1Locked.value) return false;
    final chosen = typedWord.trim().toLowerCase();
    final expected = (quest.correctAnswer ?? quest.word ?? '')
        .trim()
        .toLowerCase();
    final matched = expected.isNotEmpty && chosen == expected;
    if (matched) {
      wrongOptionIndex.value = null;
      stage1Locked.value = true;
      return true;
    }
    wrongOptionIndex.value = -1;
    answeredInStage2.value = false;
    comboStreak.value = 0;
    return false;
  }

  void toggleBlindRecall() {
    if (stage1Locked.value) return;
    blindRecallMode.value = !blindRecallMode.value;
  }

  void toggleListenOnly() {
    if (stage1Locked.value) return;
    listenOnlyMode.value = !listenOnlyMode.value;
  }

  /// Automatically escalates weak words or B1+ quests (`difficulty >= 2`) to Spell It.
  void applyAdaptiveStage1Defaults(
    VocabularyQuest quest, {
    required bool isWeakTarget,
  }) {
    if (stage1Locked.value) return;
    blindRecallMode.value = isWeakTarget || quest.difficulty >= 2;
  }

  /// Evaluates Stage 2 Reviewer Verdict (`validSelected`: true=Publish Valid, false=Flag Flaw).
  bool submitStage2Verdict(bool validSelected, VocabularyQuest quest) {
    final claim = getReviewClaim(quest);
    stage2Choice.value = validSelected;
    answeredInStage2.value = true;
    final passed = validSelected == claim.isValidClaim;
    if (passed) {
      comboStreak.value = comboStreak.value + 1;
    } else {
      comboStreak.value = 0;
    }
    return passed;
  }

  void recordTimeout() {
    answeredInStage2.value = stage1Locked.value;
    comboStreak.value = 0;
  }

  void resetForQuestion() {
    selectedOptionIndex.value = null;
    wrongOptionIndex.value = null;
    eliminatedOptionIndex.value = null;
    stage1Locked.value = false;
    answeredInStage2.value = false;
    stage2Choice.value = null;
    listenOnlyMode.value = false;
  }

  void dispose() {
    selectedOptionIndex.dispose();
    wrongOptionIndex.dispose();
    eliminatedOptionIndex.dispose();
    stage1Locked.dispose();
    answeredInStage2.dispose();
    stage2Choice.dispose();
    comboStreak.dispose();
    blindRecallMode.dispose();
    listenOnlyMode.dispose();
  }
}
