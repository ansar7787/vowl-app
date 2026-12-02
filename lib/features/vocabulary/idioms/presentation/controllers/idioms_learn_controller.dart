import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/idioms/data/idioms_phase_models.dart';
import 'package:vowl/features/vocabulary/idioms/data/idioms_repository.dart';

/// Reactive controller for the Idioms Learn Phase ("Metaphor Story Stepper").
class IdiomsLearnController {
  final int level;
  final IdiomsRepository _repository;
  final TtsService? _ttsOverride;
  final HapticService? _hapticOverride;

  final ValueNotifier<bool> isLoading = ValueNotifier(true);
  final ValueNotifier<String?> errorMessage = ValueNotifier(null);
  final ValueNotifier<List<IdiomLearnItem>> items = ValueNotifier(const []);
  final ValueNotifier<int> currentIndex = ValueNotifier(0);
  final ValueNotifier<int> currentBeat = ValueNotifier(0); // 0, 1, 2
  final ValueNotifier<String?> selectedReaction = ValueNotifier(null);
  final ValueNotifier<bool?> reactionCorrect = ValueNotifier(null);
  final ValueNotifier<int> shakeCount = ValueNotifier(0);
  final ValueNotifier<bool> isSpeaking = ValueNotifier(false);
  final ValueNotifier<bool> nudgeReaction = ValueNotifier(false);

  final Set<int> _completedIndices = <int>{};
  Timer? _speechTimer;
  Timer? _nudgeTimer;

  IdiomsLearnController({
    required this.level,
    IdiomsRepository? repository,
    IdiomAssetLoader? assetLoader,
    TtsService? ttsService,
    HapticService? hapticService,
  }) : _repository =
           repository ?? AssetIdiomsRepository(assetLoader: assetLoader),
       _ttsOverride = ttsService,
       _hapticOverride = hapticService;

  TtsService? get _tts {
    if (_ttsOverride != null) return _ttsOverride;
    return di.sl.isRegistered<TtsService>() ? di.sl<TtsService>() : null;
  }

  HapticService? get _haptic {
    if (_hapticOverride != null) return _hapticOverride;
    return di.sl.isRegistered<HapticService>() ? di.sl<HapticService>() : null;
  }

  IdiomLearnItem? get currentItem {
    final list = items.value;
    final idx = currentIndex.value;
    if (idx < 0 || idx >= list.length) return null;
    return list[idx];
  }

  bool get canGoPrevious =>
      !isLoading.value &&
      errorMessage.value == null &&
      items.value.isNotEmpty &&
      (currentBeat.value > 0 || currentIndex.value > 0);

  bool get isActionEnabled {
    if (isLoading.value || errorMessage.value != null || items.value.isEmpty) {
      return false;
    }
    if (currentBeat.value < 2) return true;
    final item = currentItem;
    if (item == null || item.reactionChoices.isEmpty) return true;
    return reactionCorrect.value == true ||
        _completedIndices.contains(currentIndex.value);
  }

  String get actionLabel {
    if (currentBeat.value == 0) return 'See meaning';
    if (currentBeat.value == 1) return 'See example';
    final isLast = currentIndex.value >= items.value.length - 1;
    return isLast ? 'Start practice' : 'Next idiom';
  }

  String get actionLabelKey {
    if (currentBeat.value == 0) return 'idioms_game.action_see_meaning';
    if (currentBeat.value == 1) return 'idioms_game.action_see_context';
    final isLast = currentIndex.value >= items.value.length - 1;
    return isLast
        ? 'idioms_game.action_start_practice'
        : 'idioms_game.action_next_idiom';
  }

  Future<void> load() async {
    isLoading.value = true;
    errorMessage.value = null;

    try {
      final parsed = await _repository.loadLearnItems(level);
      if (parsed.isEmpty) {
        errorMessage.value = 'No idioms found for Level $level.';
        items.value = const [];
      } else {
        items.value = parsed;
        currentIndex.value = 0;
        currentBeat.value = 0;
        selectedReaction.value = null;
        reactionCorrect.value = null;
        _completedIndices.clear();
      }
    } catch (_) {
      errorMessage.value =
          'Unable to load idioms for Level $level. Please retry.';
      items.value = const [];
    } finally {
      isLoading.value = false;
    }
  }

  void jumpToBeat(int beat) {
    if (beat < 0 || beat > 2 || beat == currentBeat.value) return;
    stopTts();
    _haptic?.selection();
    currentBeat.value = beat;
  }

  void selectReaction(String choice) {
    final item = currentItem;
    if (item == null) return;
    selectedReaction.value = choice;
    final isMatch =
        choice.trim().toLowerCase() == item.reactionAnswer.trim().toLowerCase();
    reactionCorrect.value = isMatch;
    if (isMatch) {
      _completedIndices.add(currentIndex.value);
      nudgeReaction.value = false;
      _haptic?.success();
    } else {
      shakeCount.value = shakeCount.value + 1;
      _haptic?.error();
    }
  }

  void triggerReactionNudge() {
    nudgeReaction.value = true;
    _haptic?.selection();
    _nudgeTimer?.cancel();
    _nudgeTimer = Timer(const Duration(milliseconds: 900), () {
      nudgeReaction.value = false;
    });
  }

  void handlePrimaryAction({required VoidCallback onComplete}) {
    if (!isActionEnabled) {
      triggerReactionNudge();
      return;
    }
    stopTts();
    if (currentBeat.value < 2) {
      _haptic?.light();
      currentBeat.value = currentBeat.value + 1;
      return;
    }
    if (currentIndex.value < items.value.length - 1) {
      _haptic?.selection();
      currentIndex.value = currentIndex.value + 1;
      currentBeat.value = 0;
      _restoreReactionForCurrent();
    } else {
      _haptic?.success();
      onComplete();
    }
  }

  void handlePrevious() {
    if (!canGoPrevious) return;
    stopTts();
    _haptic?.light();
    if (currentBeat.value > 0) {
      currentBeat.value = currentBeat.value - 1;
      return;
    }
    if (currentIndex.value > 0) {
      currentIndex.value = currentIndex.value - 1;
      currentBeat.value = 2;
      _restoreReactionForCurrent();
    }
  }

  void _restoreReactionForCurrent() {
    final item = currentItem;
    if (item != null && _completedIndices.contains(currentIndex.value)) {
      selectedReaction.value = item.reactionAnswer;
      reactionCorrect.value = true;
    } else {
      selectedReaction.value = null;
      reactionCorrect.value = null;
    }
  }

  void speak(String text) {
    final tts = _tts;
    if (tts == null || text.trim().isEmpty) return;
    try {
      _speechTimer?.cancel();
      isSpeaking.value = true;
      _haptic?.selection();
      tts.speak(text);
      _speechTimer = Timer(const Duration(milliseconds: 1800), () {
        isSpeaking.value = false;
      });
    } catch (_) {
      isSpeaking.value = false;
    }
  }

  void stopTts() {
    _speechTimer?.cancel();
    isSpeaking.value = false;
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
    _speechTimer?.cancel();
    _nudgeTimer?.cancel();
    stopTts();
    isLoading.dispose();
    errorMessage.dispose();
    items.dispose();
    currentIndex.dispose();
    currentBeat.dispose();
    selectedReaction.dispose();
    reactionCorrect.dispose();
    shakeCount.dispose();
    isSpeaking.dispose();
    nudgeReaction.dispose();
  }
}
