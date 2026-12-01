import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/collocations/data/collocation_mistake_vault.dart';
import 'package:vowl/features/vocabulary/collocations/data/collocations_phase_models.dart';

typedef CollocationsPracticeLoader =
    Future<List<CollocationPracticeItem>> Function(int level);

/// Controller managing state and interactions for the Collocations Practice phase.
class CollocationsPracticeController {
  final CollocationsPracticeLoader? _loader;
  final AssetBundle? _bundle;
  final CollocationMistakeVault _mistakeVault;

  CollocationsPracticeController({
    CollocationsPracticeLoader? loader,
    AssetBundle? bundle,
    CollocationMistakeVault? mistakeVault,
  }) : _loader = loader,
       _bundle = bundle,
       _mistakeVault = mistakeVault ?? CollocationMistakeVault();

  final ValueNotifier<bool> isLoading = ValueNotifier(true);
  final ValueNotifier<String?> errorMessage = ValueNotifier(null);
  final ValueNotifier<List<CollocationPracticeItem>> items = ValueNotifier(
    const [],
  );
  final ValueNotifier<int> currentIndex = ValueNotifier(0);

  final ValueNotifier<int?> activeRepairIndex = ValueNotifier(0);
  final ValueNotifier<Set<int>> repairedSlots = ValueNotifier(const {});
  final ValueNotifier<String?> trapFeedback = ValueNotifier(null);
  final ValueNotifier<String?> wrongChoiceTried = ValueNotifier(null);
  final ValueNotifier<String?> ruleTipBanner = ValueNotifier(null);
  final ValueNotifier<bool> hintVisible = ValueNotifier(false);
  final ValueNotifier<int> shakeCount = ValueNotifier(0);
  final ValueNotifier<bool> isDrillComplete = ValueNotifier(false);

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
    activeRepairIndex.value = index;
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
      trapFeedback.value = null;
      wrongChoiceTried.value = null;
      ruleTipBanner.value = target.ruleTip;
      _triggerSuccessHaptic();
      _speak(target.polishedPhrase);

      int? nextSlot;
      for (int i = 0; i < item.repairs.length; i++) {
        if (!updated.contains(i)) {
          nextSlot = i;
          break;
        }
      }
      activeRepairIndex.value = nextSlot;
      isDrillComplete.value = updated.length >= item.repairs.length;
    } else {
      wrongChoiceTried.value = choice;
      trapFeedback.value = target.feedbackForChoice(choice);
      shakeCount.value = shakeCount.value + 1;
      unawaited(_mistakeVault.recordMistake(target.polishedPhrase));
      _triggerSelectionHaptic();
    }
  }

  void revealHint() {
    if (_disposed || hintVisible.value) return;
    hintVisible.value = true;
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
    activeRepairIndex.value = (item != null && item.repairs.isNotEmpty)
        ? 0
        : null;
    repairedSlots.value = const {};
    trapFeedback.value = null;
    wrongChoiceTried.value = null;
    ruleTipBanner.value = null;
    hintVisible.value = false;
    isDrillComplete.value = false;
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
    repairedSlots.dispose();
    trapFeedback.dispose();
    wrongChoiceTried.dispose();
    ruleTipBanner.dispose();
    hintVisible.dispose();
    shakeCount.dispose();
    isDrillComplete.dispose();
  }
}
