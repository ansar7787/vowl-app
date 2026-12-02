import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

/// Reactive controller for Idioms Mastery ("Rapid Idiom Swipe Rush").
class IdiomsMasteryController {
  final HapticService? _hapticOverride;
  final TtsService? _ttsOverride;

  final ValueNotifier<int> currentCardIndex = ValueNotifier(0);
  final ValueNotifier<Set<int>> eliminatedIndices = ValueNotifier(<int>{});
  final ValueNotifier<int> comboStreak = ValueNotifier(0);
  final ValueNotifier<int> bestStreak = ValueNotifier(0);
  final ValueNotifier<int> shakeCount = ValueNotifier(0);
  final ValueNotifier<String?> lastSwipeBadge = ValueNotifier(null);
  final ValueNotifier<bool> showHintBanner = ValueNotifier(false);

  String? _loadedQuestId;
  bool _isLocked = false;

  IdiomsMasteryController({
    HapticService? hapticService,
    TtsService? ttsService,
  }) : _hapticOverride = hapticService,
       _ttsOverride = ttsService;

  HapticService? get _haptic {
    if (_hapticOverride != null) return _hapticOverride;
    return di.sl.isRegistered<HapticService>() ? di.sl<HapticService>() : null;
  }

  TtsService? get _tts {
    if (_ttsOverride != null) return _ttsOverride;
    return di.sl.isRegistered<TtsService>() ? di.sl<TtsService>() : null;
  }

  void resetSession() {
    _loadedQuestId = null;
    _isLocked = false;
    currentCardIndex.value = 0;
    eliminatedIndices.value = <int>{};
    comboStreak.value = 0;
    bestStreak.value = 0;
    lastSwipeBadge.value = null;
    showHintBanner.value = false;
  }

  void loadQuest(VocabularyQuest quest, {bool forceReset = false}) {
    if (!forceReset && _loadedQuestId == quest.id) return;
    _loadedQuestId = quest.id;
    _isLocked = false;
    eliminatedIndices.value = <int>{};
    currentCardIndex.value = 0;
    lastSwipeBadge.value = null;
    showHintBanner.value = false;
  }

  int resolveCorrectOptionIndex(VocabularyQuest quest) {
    final opts = quest.options ?? const <String>[];
    if (opts.isEmpty) return -1;
    final idx = quest.correctAnswerIndex;
    if (idx != null && idx >= 0 && idx < opts.length) {
      return idx;
    }
    final expected = (quest.correctAnswer ?? quest.word ?? '')
        .trim()
        .toLowerCase();
    return opts.indexWhere((o) => o.trim().toLowerCase() == expected);
  }

  bool isTopCardCorrect(VocabularyQuest quest) {
    final opts = quest.options ?? const <String>[];
    final top = currentCardIndex.value;
    if (top < 0 || top >= opts.length) return false;
    return top == resolveCorrectOptionIndex(quest);
  }

  int remainingCount(VocabularyQuest quest) {
    final opts = quest.options ?? const <String>[];
    var count = 0;
    for (var i = currentCardIndex.value; i < opts.length; i++) {
      if (!eliminatedIndices.value.contains(i)) count++;
    }
    return count;
  }

  /// Swipe LEFT = Pass on top candidate card.
  /// Anti-Guess Guard: passing the actual correct idiom counts as a miss.
  void swipeLeftPass(
    VocabularyQuest quest, {
    required VoidCallback onWrongMiss,
  }) {
    if (_isLocked) return;
    final opts = quest.options ?? const <String>[];
    if (currentCardIndex.value >= opts.length) return;

    if (isTopCardCorrect(quest)) {
      _isLocked = true;
      comboStreak.value = 0;
      shakeCount.value = shakeCount.value + 1;
      lastSwipeBadge.value = 'SKIPPED';
      onWrongMiss();
      return;
    }

    lastSwipeBadge.value = 'SKIP';
    _haptic?.selection();
    _advanceToNextAvailable(opts.length);
  }

  /// Swipe RIGHT = Choose top candidate card as the answer.
  void swipeRightLock(
    VocabularyQuest quest, {
    required VoidCallback onCorrectLock,
    required VoidCallback onWrongMiss,
  }) {
    if (_isLocked) return;
    final opts = quest.options ?? const <String>[];
    if (currentCardIndex.value >= opts.length) return;

    _isLocked = true;
    if (isTopCardCorrect(quest)) {
      final nextStreak = comboStreak.value + 1;
      comboStreak.value = nextStreak;
      if (nextStreak > bestStreak.value) {
        bestStreak.value = nextStreak;
      }
      lastSwipeBadge.value = 'CHOSEN';
      onCorrectLock();
    } else {
      comboStreak.value = 0;
      shakeCount.value = shakeCount.value + 1;
      lastSwipeBadge.value = 'WRONG MATCH';
      onWrongMiss();
    }
  }

  void activateHint(VocabularyQuest? quest) {
    showHintBanner.value = true;
    if (quest == null || _isLocked) return;
    final opts = quest.options ?? const <String>[];
    final correctIdx = resolveCorrectOptionIndex(quest);
    if (opts.length <= 1) return;

    // Eliminate the first non-eliminated wrong card strictly after currentCardIndex.
    for (var i = currentCardIndex.value + 1; i < opts.length; i++) {
      if (i != correctIdx && !eliminatedIndices.value.contains(i)) {
        eliminatedIndices.value = {...eliminatedIndices.value, i};
        _haptic?.selection();
        return;
      }
    }

    // If top card itself is wrong and no wrong cards remain after it, pass it cleanly.
    if (currentCardIndex.value != correctIdx) {
      _advanceToNextAvailable(opts.length);
      _haptic?.selection();
    }
  }

  void lockOnTimeout() {
    _isLocked = true;
    comboStreak.value = 0;
    shakeCount.value = shakeCount.value + 1;
    lastSwipeBadge.value = 'TIME UP';
  }

  void _advanceToNextAvailable(int totalOptions) {
    var next = currentCardIndex.value + 1;
    while (next < totalOptions && eliminatedIndices.value.contains(next)) {
      next++;
    }
    if (next < totalOptions) {
      currentCardIndex.value = next;
    }
  }

  void speak(String text) {
    final tts = _tts;
    if (tts == null || text.trim().isEmpty) return;
    try {
      tts.speak(text);
    } catch (_) {}
  }

  void stopTts() {
    try {
      _tts?.stop();
    } catch (_) {}
  }

  /// Pre-warms TTS engine cleanly on budget devices to eliminate first-tap lag.
  void preWarmTts() {
    final tts = _tts;
    if (tts == null) return;
    try {
      unawaited(tts.preWarm(locale: 'en-US'));
    } catch (_) {}
  }

  void dispose() {
    stopTts();
    currentCardIndex.dispose();
    eliminatedIndices.dispose();
    comboStreak.dispose();
    bestStreak.dispose();
    shakeCount.dispose();
    lastSwipeBadge.dispose();
    showHintBanner.dispose();
  }
}
