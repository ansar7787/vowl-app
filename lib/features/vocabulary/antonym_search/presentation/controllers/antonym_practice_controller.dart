import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/vocabulary/antonym_search/data/datasources/antonym_phase_data_source.dart';
import 'package:vowl/features/vocabulary/antonym_search/data/datasources/antonym_weak_pair_vault.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_practice_models.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_tts_helper.dart';

export 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_practice_models.dart';

/// Controller managing guided Practice exercises with localized [ValueNotifier] state.
class AntonymPracticeController {
  final AntonymPhaseDataSource _dataSource;
  final AntonymWeakPairVault _weakPairVault;

  AntonymPracticeController({
    AntonymPhaseDataSource? dataSource,
    AntonymWeakPairVault? weakPairVault,
  }) : _dataSource = dataSource ?? const AssetAntonymPhaseDataSource(),
       _weakPairVault = weakPairVault ?? const AntonymWeakPairVault();

  final ValueNotifier<bool> isLoading = ValueNotifier<bool>(true);
  final ValueNotifier<List<PracticeExerciseItem>> exercises =
      ValueNotifier<List<PracticeExerciseItem>>(const []);
  final ValueNotifier<int> currentIndex = ValueNotifier<int>(0);
  final ValueNotifier<bool> showHint = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isExerciseComplete = ValueNotifier<bool>(false);
  final ValueNotifier<String?> feedbackMessage = ValueNotifier<String?>(null);
  final ValueNotifier<bool> feedbackIsSuccess = ValueNotifier<bool>(false);

  // Story Reverser state
  final ValueNotifier<String?> activeSlotId = ValueNotifier<String?>(null);
  final ValueNotifier<Map<String, String>> solvedSlots =
      ValueNotifier<Map<String, String>>(const {});
  final ValueNotifier<int> storyShakeCount = ValueNotifier<int>(0);

  // Counter-Dialogue state
  final ValueNotifier<List<String?>> placedWords = ValueNotifier<List<String?>>(
    const [],
  );
  final ValueNotifier<int?> activeDialogueSlot = ValueNotifier<int?>(null);
  final ValueNotifier<Set<int>> lockedDialogueIndices = ValueNotifier<Set<int>>(
    const {},
  );
  final ValueNotifier<int> dialogueShakeCount = ValueNotifier<int>(0);

  bool _isDisposed = false;

  /// Parses raw Practice batch JSON string into level-matched exercises.
  static List<PracticeExerciseItem> parseBatchForLevel(
    String rawJson,
    int targetLevel,
  ) => AssetAntonymPhaseDataSource.parsePracticeBatch(rawJson, targetLevel);

  /// Loads Practice exercises for [level] via [_dataSource] with resilient fallback.
  Future<void> loadLevel(int level, {AssetBundle? bundle}) async {
    final loaded = await _dataSource.loadPracticeExercises(
      level,
      bundle: bundle,
    );
    if (_isDisposed) return;
    exercises.value = loaded;
    currentIndex.value = 0;
    _initCurrentExerciseState();
    isLoading.value = false;
  }

  PracticeExerciseItem? get currentExercise {
    final list = exercises.value;
    final idx = currentIndex.value;
    return (idx >= 0 && idx < list.length) ? list[idx] : null;
  }

  void _initCurrentExerciseState() {
    showHint.value = false;
    isExerciseComplete.value = false;
    feedbackMessage.value = null;
    feedbackIsSuccess.value = false;

    final ex = currentExercise;
    if (ex == null) return;

    if (ex.isStoryReverser) {
      solvedSlots.value = const {};
      final firstSlot = ex.segments
          .where((s) => s.isSlot && s.slotId != null)
          .map((s) => s.slotId!)
          .firstOrNull;
      activeSlotId.value = firstSlot;
      activeDialogueSlot.value = null;
    } else {
      placedWords.value = List<String?>.filled(
        ex.correctSequence.length,
        null,
        growable: false,
      );
      lockedDialogueIndices.value = const {};
      activeDialogueSlot.value = ex.correctSequence.isNotEmpty ? 0 : null;
    }
  }

  void toggleHint() {
    if (_isDisposed) return;
    showHint.value = !showHint.value;
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
    if (di.sl.isRegistered<SoundService>()) {
      if (showHint.value) {
        di.sl<SoundService>().playHint();
      } else {
        di.sl<SoundService>().playClick();
      }
    }
  }

  // ── Story Reverser Actions ──────────────────────────────────────────────

  void selectStorySlot(String slotId) {
    if (_isDisposed || solvedSlots.value.containsKey(slotId)) return;
    activeSlotId.value = slotId;
    feedbackMessage.value = null;
    _selectionFeedback();
  }

  void pickStoryReplacement(String option) {
    final ex = currentExercise;
    final slotId = activeSlotId.value;
    if (_isDisposed || ex == null || slotId == null || !ex.isStoryReverser) {
      return;
    }
    if (isExerciseComplete.value) return;

    final expected = ex.correctAnswers[slotId];
    if (expected != null &&
        option.trim().toLowerCase() == expected.trim().toLowerCase()) {
      final updated = Map<String, String>.from(solvedSlots.value)
        ..[slotId] = expected;
      solvedSlots.value = updated;

      final nextUnsolved = ex.segments
          .where(
            (s) =>
                s.isSlot && s.slotId != null && !updated.containsKey(s.slotId),
          )
          .map((s) => s.slotId!)
          .firstOrNull;
      activeSlotId.value = nextUnsolved;

      if (updated.length >= ex.correctAnswers.length) {
        isExerciseComplete.value = true;
        feedbackIsSuccess.value = true;
        feedbackMessage.value = ex.explanation.isNotEmpty
            ? ex.explanation
            : 'Great work reversing the story meaning!';
        _successFeedback(comboStep: updated.length);
      } else {
        feedbackIsSuccess.value = true;
        feedbackMessage.value =
            'Nice! "$expected" flipped that piece. Keep going!';
        _successFeedback(comboStep: updated.length);
      }
    } else {
      storyShakeCount.value = storyShakeCount.value + 1;
      feedbackIsSuccess.value = false;
      final trapReason = ex.diagnosticForOption(option);
      feedbackMessage.value =
          trapReason ??
          '"$option" does not reverse that word in context. Try another opposite!';
      final originalWord = ex.segments
          .where((s) => s.isSlot && s.slotId == slotId)
          .map((s) => s.text)
          .firstOrNull;
      if (originalWord != null && expected != null) {
        unawaited(_weakPairVault.recordMissedPair(originalWord, expected));
      }
      _softWrongFeedback();
    }
  }

  String buildCompletedStoryText(PracticeExerciseItem ex) {
    final solved = solvedSlots.value;
    return ex.segments.map((s) {
      if (s.isSlot && s.slotId != null && solved.containsKey(s.slotId)) {
        return solved[s.slotId]!;
      }
      return s.text;
    }).join();
  }

  // ── Counter-Dialogue Actions ────────────────────────────────────────────

  bool get canCheckDialogue {
    final ex = currentExercise;
    if (ex == null || ex.isStoryReverser || isExerciseComplete.value) {
      return false;
    }
    return placedWords.value.every((w) => w != null && w.isNotEmpty);
  }

  /// Focuses an empty unlocked slot, or clears + focuses a filled unlocked slot.
  void selectDialogueSlot(int slotIndex) {
    if (_isDisposed || isExerciseComplete.value) return;
    if (lockedDialogueIndices.value.contains(slotIndex)) return;
    final current = List<String?>.from(placedWords.value);
    if (slotIndex < 0 || slotIndex >= current.length) return;

    if (current[slotIndex] != null) {
      current[slotIndex] = null;
      placedWords.value = current;
    }
    activeDialogueSlot.value = slotIndex;
    feedbackMessage.value = null;
    _selectionFeedback();
  }

  void tapPoolWord(String word) {
    final ex = currentExercise;
    if (_isDisposed || ex == null || ex.isStoryReverser) return;
    if (isExerciseComplete.value) return;

    final current = List<String?>.from(placedWords.value);
    if (current.contains(word)) return;

    final locked = lockedDialogueIndices.value;
    final focused = activeDialogueSlot.value;
    int targetIdx = -1;
    if (focused != null &&
        focused >= 0 &&
        focused < current.length &&
        !locked.contains(focused) &&
        current[focused] == null) {
      targetIdx = focused;
    } else {
      targetIdx = current.indexWhere((w) => w == null);
    }
    if (targetIdx == -1) return;

    current[targetIdx] = word;
    placedWords.value = current;

    final nextEmpty = current.indexWhere((w) => w == null);
    activeDialogueSlot.value = nextEmpty == -1 ? null : nextEmpty;
    feedbackMessage.value = null;
    _selectionFeedback();
  }

  void clearDialogueSlot(int slotIndex) {
    if (_isDisposed || isExerciseComplete.value) return;
    if (lockedDialogueIndices.value.contains(slotIndex)) return;
    final current = List<String?>.from(placedWords.value);
    if (slotIndex < 0 || slotIndex >= current.length) return;
    current[slotIndex] = null;
    placedWords.value = current;
    activeDialogueSlot.value = slotIndex;
    feedbackMessage.value = null;
    _selectionFeedback();
  }

  String buildCompletedDialogueText(PracticeExerciseItem ex) {
    final words = placedWords.value;
    return ex.speakerBTemplate.replaceAllMapped(RegExp(r'\{(\d+)\}'), (m) {
      final idx = int.tryParse(m.group(1) ?? '') ?? 0;
      if (idx >= 0 && idx < words.length && words[idx] != null) {
        return words[idx]!;
      }
      return '';
    });
  }

  void checkDialogueAnswer() {
    final ex = currentExercise;
    if (_isDisposed || ex == null || ex.isStoryReverser) return;
    if (!canCheckDialogue) return;

    final current = List<String?>.from(placedWords.value);
    final newLocked = Set<int>.from(lockedDialogueIndices.value);
    final anchors = RegExp(
      r'\[([^\]]+)\]',
    ).allMatches(ex.speakerALine).map((m) => m.group(1) ?? '').toList();
    var hasMismatch = false;
    String? firstWrongWord;

    for (int i = 0; i < ex.correctSequence.length; i++) {
      final expectedRaw = ex.correctSequence[i].trim();
      final expected = expectedRaw.toLowerCase();
      final actual = (current[i] ?? '').trim().toLowerCase();
      if (actual == expected) {
        newLocked.add(i);
      } else {
        firstWrongWord ??= current[i];
        current[i] = null;
        hasMismatch = true;
        if (i < anchors.length && anchors[i].trim().isNotEmpty) {
          unawaited(_weakPairVault.recordMissedPair(anchors[i], expectedRaw));
        }
      }
    }

    lockedDialogueIndices.value = newLocked;
    placedWords.value = current;

    if (!hasMismatch) {
      activeDialogueSlot.value = null;
      isExerciseComplete.value = true;
      feedbackIsSuccess.value = true;
      feedbackMessage.value = ex.explanation.isNotEmpty
          ? ex.explanation
          : 'Spot-on opposite reply!';
      _successFeedback(comboStep: ex.correctSequence.length);
    } else {
      final nextEmpty = current.indexWhere((w) => w == null);
      activeDialogueSlot.value = nextEmpty == -1 ? null : nextEmpty;
      dialogueShakeCount.value = dialogueShakeCount.value + 1;
      feedbackIsSuccess.value = false;
      final trapReason = firstWrongWord != null
          ? ex.diagnosticForOption(firstWrongWord)
          : null;
      feedbackMessage.value =
          trapReason ??
          (newLocked.isNotEmpty
              ? 'Correct slots stayed locked! Fix the remaining slot.'
              : 'Check the highlighted words above and pick their exact opposites.');
      _softWrongFeedback();
    }
  }

  /// Advances to the next Practice exercise, returning `false` when finished.
  bool advanceExercise() {
    if (_isDisposed) return false;
    AntonymTtsHelper.stopAll();
    if (currentIndex.value < exercises.value.length - 1) {
      currentIndex.value = currentIndex.value + 1;
      _initCurrentExerciseState();
      _selectionFeedback();
      return true;
    }
    return false;
  }

  void speak(String text) {
    AntonymTtsHelper.speak(text);
  }

  void _selectionFeedback() {
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
    if (di.sl.isRegistered<SoundService>()) {
      di.sl<SoundService>().playClick();
    }
  }

  void _successFeedback({int comboStep = 1}) {
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().success();
    }
    if (di.sl.isRegistered<SoundService>()) {
      di.sl<SoundService>().playCorrect(comboStep: comboStep);
    }
  }

  void _softWrongFeedback() {
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().error();
    }
    if (di.sl.isRegistered<SoundService>()) {
      di.sl<SoundService>().playSoftWrong();
    }
  }

  void dispose() {
    _isDisposed = true;
    AntonymTtsHelper.stopAll();
    isLoading.dispose();
    exercises.dispose();
    currentIndex.dispose();
    showHint.dispose();
    isExerciseComplete.dispose();
    feedbackMessage.dispose();
    feedbackIsSuccess.dispose();
    activeSlotId.dispose();
    solvedSlots.dispose();
    storyShakeCount.dispose();
    placedWords.dispose();
    activeDialogueSlot.dispose();
    lockedDialogueIndices.dispose();
    dialogueShakeCount.dispose();
  }
}
