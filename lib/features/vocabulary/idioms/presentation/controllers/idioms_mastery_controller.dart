import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

/// Reactive controller for Idioms Mastery ("Rapid Idiom Swipe Rush").
class IdiomsMasteryController {
  final HapticService? _hapticOverride;
  final TtsService? _ttsOverride;
  final Random _random;
  final bool _shuffleCards;

  final ValueNotifier<int> currentCardIndex = ValueNotifier(0);
  final ValueNotifier<Set<int>> eliminatedIndices = ValueNotifier(<int>{});
  final ValueNotifier<int> comboStreak = ValueNotifier(0);
  final ValueNotifier<int> bestStreak = ValueNotifier(0);
  final ValueNotifier<int> shakeCount = ValueNotifier(0);
  final ValueNotifier<String?> lastSwipeBadge = ValueNotifier(null);
  final ValueNotifier<bool> showHintBanner = ValueNotifier(false);

  String? _loadedQuestId;
  bool _isLocked = false;
  List<int> _cardOrder = const [];
  int _orderPos = 0;

  @visibleForTesting
  List<int> get cardOrder => List.unmodifiable(_cardOrder);

  IdiomsMasteryController({
    HapticService? hapticService,
    TtsService? ttsService,
    Random? random,
    bool shuffleCards = true,
  }) : _hapticOverride = hapticService,
       _ttsOverride = ttsService,
       _random = random ?? Random(),
       _shuffleCards = shuffleCards;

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
    _cardOrder = const [];
    _orderPos = 0;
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
    final opts = quest.options ?? const <String>[];
    _cardOrder = List<int>.generate(opts.length, (i) => i);
    if (_shuffleCards && _cardOrder.length > 1) {
      _cardOrder.shuffle(_random);
    }
    _orderPos = 0;
    currentCardIndex.value = _cardOrder.isEmpty ? 0 : _cardOrder[0];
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
    if (_cardOrder.isEmpty) return 0;
    var count = 0;
    for (var p = _orderPos; p < _cardOrder.length; p++) {
      if (!eliminatedIndices.value.contains(_cardOrder[p])) count++;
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
    if (_cardOrder.isEmpty || _orderPos >= _cardOrder.length) return;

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
    _advanceToNextAvailable();
  }

  /// Swipe RIGHT = Choose top candidate card as the answer.
  void swipeRightLock(
    VocabularyQuest quest, {
    required VoidCallback onCorrectLock,
    required VoidCallback onWrongMiss,
  }) {
    if (_isLocked) return;
    if (_cardOrder.isEmpty || _orderPos >= _cardOrder.length) return;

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
    if (opts.length <= 1 || _cardOrder.isEmpty) return;

    // Eliminate the first non-eliminated wrong card strictly after current deck position.
    for (var p = _orderPos + 1; p < _cardOrder.length; p++) {
      final optIdx = _cardOrder[p];
      if (optIdx != correctIdx && !eliminatedIndices.value.contains(optIdx)) {
        eliminatedIndices.value = {...eliminatedIndices.value, optIdx};
        _haptic?.selection();
        return;
      }
    }

    // If top card itself is wrong and no wrong cards remain after it, pass it cleanly.
    if (_orderPos < _cardOrder.length && _cardOrder[_orderPos] != correctIdx) {
      _advanceToNextAvailable();
      _haptic?.selection();
    }
  }

  void lockOnTimeout() {
    _isLocked = true;
    comboStreak.value = 0;
    shakeCount.value = shakeCount.value + 1;
    lastSwipeBadge.value = 'TIME UP';
  }

  void _advanceToNextAvailable() {
    var nextPos = _orderPos + 1;
    while (nextPos < _cardOrder.length &&
        eliminatedIndices.value.contains(_cardOrder[nextPos])) {
      nextPos++;
    }
    if (nextPos < _cardOrder.length) {
      _orderPos = nextPos;
      currentCardIndex.value = _cardOrder[nextPos];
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
