import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

/// Coordinates Mastery-phase Socket Snap & Twin Flip state without rebuilding screens.
class PhrasalVerbsMasteryController {
  final Random _random;

  PhrasalVerbsMasteryController({Random? random})
    : _random = random ?? Random();

  final ValueNotifier<String?> selectedParticle = ValueNotifier(null);
  final ValueNotifier<List<String>> stage2Options = ValueNotifier(const []);
  final ValueNotifier<String> stage2CorrectOption = ValueNotifier('');
  final ValueNotifier<String> stage2Prompt = ValueNotifier('');
  final ValueNotifier<String?> stage2Selected = ValueNotifier(null);
  final ValueNotifier<int> comboStreak = ValueNotifier(0);
  final ValueNotifier<int> shakeCount = ValueNotifier(0);
  final ValueNotifier<bool> blindRecallMode = ValueNotifier(false);

  String? _preparedQuestId;

  void toggleBlindRecall() {
    blindRecallMode.value = !blindRecallMode.value;
  }

  /// Prepares Stage 2 Twin Flip options ONCE per quest (never inside build()).
  void prepareForQuest(VocabularyQuest quest) {
    if (_preparedQuestId == quest.id) return;
    _preparedQuestId = quest.id;
    selectedParticle.value = null;
    stage2Selected.value = null;
    _buildStage2Challenge(quest);
  }

  /// Resets current quest selections after a non-final mistake retry.
  void resetForRetry(VocabularyQuest? quest) {
    selectedParticle.value = null;
    stage2Selected.value = null;
    comboStreak.value = 0;
    if (quest != null) {
      _buildStage2Challenge(quest);
    }
  }

  /// Clears prepared state on full question transition.
  void onQuestionReset() {
    _preparedQuestId = null;
    selectedParticle.value = null;
    stage2Selected.value = null;
  }

  void recordStage1Success(String particle) {
    selectedParticle.value = particle;
  }

  void recordMistake() {
    comboStreak.value = 0;
    shakeCount.value = shakeCount.value + 1;
  }

  void recordStage2Win(String choice) {
    stage2Selected.value = choice;
    comboStreak.value = comboStreak.value + 1;
  }

  void recordStage2Loss(String choice) {
    stage2Selected.value = choice;
    comboStreak.value = 0;
    shakeCount.value = shakeCount.value + 1;
  }

  void _buildStage2Challenge(VocabularyQuest quest) {
    final verb = (quest.word ?? 'VERB').toLowerCase();
    final particle = (quest.correctAnswer ?? '').toLowerCase();
    final phrase = '$verb $particle'.trim();
    final opposite = quest.antonyms?.isNotEmpty == true
        ? quest.antonyms!.first.trim()
        : null;

    final validColloc = quest.collocations?.isNotEmpty == true
        ? quest.collocations!.first
        : null;
    final trapColloc = quest.wrongCollocations?.isNotEmpty == true
        ? quest.wrongCollocations!.first
        : null;

    // Alternate Q2 quests into Opposite Reverse when an antonym exists so every level
    // tests both pronoun placement and opposite-meaning reflexes.
    final preferOpposite = quest.id.endsWith('Q2') || validColloc == null;
    if (preferOpposite && opposite != null && opposite.isNotEmpty) {
      stage2Prompt.value = 'Twin Flip: Which phrase means the OPPOSITE?';
      stage2CorrectOption.value = opposite;
      final pair = [opposite, phrase]..shuffle(_random);
      stage2Options.value = pair;
      return;
    }

    if (validColloc != null && trapColloc != null) {
      stage2Prompt.value = 'Twin Flip: Which natural phrasing is correct?';
      stage2CorrectOption.value = validColloc;
      final pair = [validColloc, trapColloc]..shuffle(_random);
      stage2Options.value = pair;
      return;
    }

    final fallbackValid = '$verb it $particle'.trim();
    final fallbackTrap = '$verb $particle it'.trim();
    stage2Prompt.value = 'Twin Flip: Pick the natural spoken order';
    stage2CorrectOption.value = fallbackValid;
    final pair = [fallbackValid, fallbackTrap]..shuffle(_random);
    stage2Options.value = pair;
  }

  void dispose() {
    selectedParticle.dispose();
    stage2Options.dispose();
    stage2CorrectOption.dispose();
    stage2Prompt.dispose();
    stage2Selected.dispose();
    comboStreak.dispose();
    shakeCount.dispose();
    blindRecallMode.dispose();
  }
}
