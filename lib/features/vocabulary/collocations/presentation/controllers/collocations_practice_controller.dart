import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/collocations/data/collocation_mistake_vault.dart';
import 'package:vowl/features/vocabulary/collocations/data/collocations_phase_models.dart';

typedef CollocationsPracticeLoader =
    Future<List<CollocationPracticeItem>> Function(int level);

/// Controller managing interactions, spot-first mode, and recall for Practice.
class CollocationsPracticeController {
  final CollocationsPracticeLoader? _loader;
  final AssetBundle? _bundle;
  final CollocationMistakeVault _mistakeVault;
  final Random _random;

  CollocationsPracticeController({
    CollocationsPracticeLoader? loader,
    AssetBundle? bundle,
    CollocationMistakeVault? mistakeVault,
    Random? random,
  }) : _loader = loader,
       _bundle = bundle,
       _mistakeVault = mistakeVault ?? CollocationMistakeVault(),
       _random = random ?? Random();

  final ValueNotifier<bool> isLoading = ValueNotifier(true);
  final ValueNotifier<String?> errorMessage = ValueNotifier(null);
  final ValueNotifier<List<CollocationPracticeItem>> items = ValueNotifier(
    const [],
  );
  final ValueNotifier<int> currentIndex = ValueNotifier(0);

  final ValueNotifier<int?> activeRepairIndex = ValueNotifier(0);
  final ValueNotifier<Set<int>> spottedSlots = ValueNotifier(const {});
  final ValueNotifier<Set<int>> repairedSlots = ValueNotifier(const {});
  final ValueNotifier<String?> trapFeedback = ValueNotifier(null);
  final ValueNotifier<String?> wrongChoiceTried = ValueNotifier(null);
  final ValueNotifier<String?> ruleTipBanner = ValueNotifier(null);
  final ValueNotifier<bool> hintVisible = ValueNotifier(false);
  final ValueNotifier<int> shakeCount = ValueNotifier(0);
  final ValueNotifier<bool> isDrillComplete = ValueNotifier(false);
  final ValueNotifier<String> recallDraft = ValueNotifier('');
  final ValueNotifier<List<String>> recallLetterBank = ValueNotifier(const []);
  final ValueNotifier<bool> recallFallbackToChoices = ValueNotifier(false);

  bool _missedCurrentSlot = false;
  bool _disposed = false;

  CollocationPracticeItem? get currentItem {
    final list = items.value;
    final idx = currentIndex.value;
    if (idx < 0 || idx >= list.length) return null;
    return list[idx];
  }

  Future<void> load(int level) async {
    if (_disposed) return;
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final loaded = _loader != null
          ? await _loader(level)
          : await CollocationsCurriculumLoader.loadPracticeItems(
              level,
              bundle: _bundle,
            );
      if (_disposed) return;
      if (loaded.isEmpty) {
        errorMessage.value =
            'No practice drills are available for level $level yet.';
      } else {
        items.value = loaded;
        currentIndex.value = 0;
        _resetDrillState();
      }
    } catch (_) {
      if (_disposed) return;
      errorMessage.value =
          'Could not load this practice session. Please try again.';
    } finally {
      if (!_disposed) {
        isLoading.value = false;
      }
    }
  }

  void selectRepairSlot(int index) {
    final item = currentItem;
    if (_disposed || item == null) return;
    if (index < 0 || index >= item.repairs.length) return;
    if (repairedSlots.value.contains(index)) return;
    spottedSlots.value = {...spottedSlots.value, index};
    activeRepairIndex.value = index;
    trapFeedback.value = null;
    wrongChoiceTried.value = null;
    _missedCurrentSlot = false;
    recallFallbackToChoices.value = false;
    _configureRecallForActiveSlot();
    _triggerSelectionHaptic();
  }

  void tapNaturalSegment() {
    final item = currentItem;
    if (_disposed || item == null || !item.spotFirst || isDrillComplete.value) {
      return;
    }
    trapFeedback.value =
        'That part already sounds natural—tap a phrase that feels off.';
    shakeCount.value = shakeCount.value + 1;
    _triggerSelectionHaptic();
  }

  void tapRecallLetter(String letter) {
    final item = currentItem;
    final slotIdx = activeRepairIndex.value;
    if (_disposed || item == null || slotIdx == null) return;
    if (repairedSlots.value.contains(slotIdx)) return;

    final target = item.repairs[slotIdx];
    final cleanAnchor = target.correctAnchor.trim();
    if (recallDraft.value.length >= cleanAnchor.length) return;

    final nextDraft = '${recallDraft.value}$letter';
    recallDraft.value = nextDraft;
    _triggerSelectionHaptic();

    if (nextDraft.length == cleanAnchor.length) {
      if (nextDraft.toLowerCase() == cleanAnchor.toLowerCase()) {
        chooseAnchor(target.correctAnchor);
      } else {
        _missedCurrentSlot = true;
        wrongChoiceTried.value = nextDraft;
        trapFeedback.value =
            "Not '$nextDraft' — try again or tap 'Show choices'.";
        shakeCount.value = shakeCount.value + 1;
        unawaited(
          _mistakeVault.recordDetailedMistake(
            pair: target.polishedPhrase,
            wrongAttempt: nextDraft,
          ),
        );
        recallDraft.value = cleanAnchor.substring(0, 1).toLowerCase();
      }
    }
  }

  void backspaceRecallLetter() {
    if (_disposed || recallDraft.value.length <= 1) return;
    recallDraft.value = recallDraft.value.substring(
      0,
      recallDraft.value.length - 1,
    );
  }

  void switchToChoices() {
    if (_disposed) return;
    recallFallbackToChoices.value = true;
    trapFeedback.value = null;
    wrongChoiceTried.value = null;
  }

  void chooseAnchor(String choice) {
    final item = currentItem;
    final slotIdx = activeRepairIndex.value;
    if (_disposed || item == null || slotIdx == null) return;
    if (slotIdx < 0 || slotIdx >= item.repairs.length) return;
    if (repairedSlots.value.contains(slotIdx)) return;

    final target = item.repairs[slotIdx];
    final isMatch =
        choice.trim().toLowerCase() ==
        target.correctAnchor.trim().toLowerCase();

    if (isMatch) {
      final updated = {...repairedSlots.value, slotIdx};
      repairedSlots.value = updated;
      spottedSlots.value = {...spottedSlots.value, slotIdx};
      trapFeedback.value = null;
      wrongChoiceTried.value = null;
      ruleTipBanner.value = target.ruleTip;
      if (!_missedCurrentSlot) {
        unawaited(_mistakeVault.recordCleanRecall(target.polishedPhrase));
      }
      _missedCurrentSlot = false;
      _triggerSuccessHaptic();
      _speak(target.polishedPhrase);

      int? nextSlot;
      if (!item.spotFirst) {
        for (int i = 0; i < item.repairs.length; i++) {
          if (!updated.contains(i)) {
            nextSlot = i;
            break;
          }
        }
      } else {
        for (final i in spottedSlots.value) {
          if (!updated.contains(i)) {
            nextSlot = i;
            break;
          }
        }
      }
      activeRepairIndex.value = nextSlot;
      recallFallbackToChoices.value = false;
      _configureRecallForActiveSlot();
      isDrillComplete.value = updated.length >= item.repairs.length;
    } else {
      _missedCurrentSlot = true;
      wrongChoiceTried.value = choice;
      trapFeedback.value = target.feedbackForChoice(choice);
      shakeCount.value = shakeCount.value + 1;
      final recordedTrap =
          target.flawedPhrase.toLowerCase().contains(choice.toLowerCase())
          ? target.flawedPhrase
          : choice;
      unawaited(
        _mistakeVault.recordDetailedMistake(
          pair: target.polishedPhrase,
          wrongAttempt: recordedTrap,
        ),
      );
      _triggerSelectionHaptic();
    }
  }

  void revealHint() {
    final item = currentItem;
    if (_disposed) return;
    hintVisible.value = true;
    if (item != null && item.spotFirst) {
      final allSpots = {for (int i = 0; i < item.repairs.length; i++) i};
      spottedSlots.value = allSpots;
      if (activeRepairIndex.value == null) {
        for (int i = 0; i < item.repairs.length; i++) {
          if (!repairedSlots.value.contains(i)) {
            activeRepairIndex.value = i;
            break;
          }
        }
        _configureRecallForActiveSlot();
      }
    }
    _triggerSelectionHaptic();
  }

  void speakFullMessage() {
    final item = currentItem;
    if (_disposed || item == null) return;
    _speak(
      item.textToSpeak.isNotEmpty ? item.textToSpeak : item.fullPolishedMessage,
    );
  }

  void nextOrComplete(VoidCallback onComplete) {
    if (_disposed || !isDrillComplete.value) return;
    if (currentIndex.value < items.value.length - 1) {
      currentIndex.value = currentIndex.value + 1;
      _resetDrillState();
    } else {
      onComplete();
    }
  }

  void _resetDrillState() {
    final item = currentItem;
    final allSpots = item == null
        ? const <int>{}
        : (item.spotFirst
              ? const <int>{}
              : {for (int i = 0; i < item.repairs.length; i++) i});
    spottedSlots.value = allSpots;
    activeRepairIndex.value =
        (item != null && !item.spotFirst && item.repairs.isNotEmpty) ? 0 : null;
    repairedSlots.value = const {};
    trapFeedback.value = null;
    wrongChoiceTried.value = null;
    ruleTipBanner.value = null;
    hintVisible.value = false;
    isDrillComplete.value = false;
    _missedCurrentSlot = false;
    recallFallbackToChoices.value = false;
    _configureRecallForActiveSlot();
  }

  void _configureRecallForActiveSlot() {
    final item = currentItem;
    final idx = activeRepairIndex.value;
    if (item == null || idx == null || idx < 0 || idx >= item.repairs.length) {
      recallDraft.value = '';
      recallLetterBank.value = const [];
      return;
    }
    final target = item.repairs[idx];
    final anchor = target.correctAnchor.trim();
    if (!target.isRecallSlot ||
        recallFallbackToChoices.value ||
        !RegExp(r'^[a-zA-Z]{3,10}$').hasMatch(anchor)) {
      recallDraft.value = '';
      recallLetterBank.value = const [];
      return;
    }

    final lower = anchor.toLowerCase();
    recallDraft.value = lower.substring(0, 1);
    final bank = lower.substring(1).split('');
    const extras = ['r', 's', 't', 'n', 'a', 'e', 'o', 'l'];
    for (final ch in extras) {
      if (bank.length >= lower.length + 2) break;
      if (!bank.contains(ch)) bank.add(ch);
    }
    bank.shuffle(_random);
    recallLetterBank.value = List<String>.unmodifiable(bank);
  }

  void _speak(String text) {
    if (text.trim().isEmpty) return;
    if (di.sl.isRegistered<TtsService>()) {
      try {
        di.sl<TtsService>().speak(text);
      } catch (_) {}
    }
  }

  void _triggerSuccessHaptic() {
    if (di.sl.isRegistered<HapticService>()) {
      try {
        di.sl<HapticService>().success();
      } catch (_) {}
    }
  }

  void _triggerSelectionHaptic() {
    if (di.sl.isRegistered<HapticService>()) {
      try {
        di.sl<HapticService>().selection();
      } catch (_) {}
    }
  }

  void dispose() {
    _disposed = true;
    isLoading.dispose();
    errorMessage.dispose();
    items.dispose();
    currentIndex.dispose();
    activeRepairIndex.dispose();
    spottedSlots.dispose();
    repairedSlots.dispose();
    trapFeedback.dispose();
    wrongChoiceTried.dispose();
    ruleTipBanner.dispose();
    hintVisible.dispose();
    shakeCount.dispose();
    isDrillComplete.dispose();
    recallDraft.dispose();
    recallLetterBank.dispose();
    recallFallbackToChoices.dispose();
  }
}
