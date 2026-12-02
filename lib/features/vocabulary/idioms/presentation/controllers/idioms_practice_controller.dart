import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/idioms/data/idioms_phase_models.dart';
import 'package:vowl/features/vocabulary/idioms/data/idioms_repository.dart';

export 'package:vowl/features/vocabulary/idioms/data/idioms_phase_models.dart'
    show PreparedIdiomDrill;

/// Reactive controller for the Idioms Practice Phase (Reel Lock, Usage Filter & Cold Recall).
class IdiomsPracticeController {
  final int level;
  final IdiomsRepository _repository;
  final HapticService? _hapticOverride;
  final TtsService? _ttsOverride;
  final Random _random;

  final ValueNotifier<bool> isLoading = ValueNotifier(true);
  final ValueNotifier<String?> errorMessage = ValueNotifier(null);
  final ValueNotifier<List<PreparedIdiomDrill>> drills = ValueNotifier(
    const [],
  );
  final ValueNotifier<int> currentIndex = ValueNotifier(0);
  final ValueNotifier<List<int>> reelPositions = ValueNotifier(const []);
  final ValueNotifier<int?> selectedSceneIndex = ValueNotifier(null);
  final ValueNotifier<bool> hasChecked = ValueNotifier(false);
  final ValueNotifier<bool> isCorrect = ValueNotifier(false);
  final ValueNotifier<String?> feedbackText = ValueNotifier(null);
  final ValueNotifier<bool> showHint = ValueNotifier(false);
  final ValueNotifier<int> missCount = ValueNotifier(0);
  final ValueNotifier<int> shakeCount = ValueNotifier(0);
  final ValueNotifier<bool> answerRevealed = ValueNotifier(false);
  final ValueNotifier<String> typedAnswer = ValueNotifier('');
  final ValueNotifier<bool> showMaskClue = ValueNotifier(false);
  final ValueNotifier<bool> isRetryRound = ValueNotifier(false);
  final ValueNotifier<int> retryCount = ValueNotifier(0);

  final List<IdiomPracticeDrill> _missedSources = <IdiomPracticeDrill>[];

  IdiomsPracticeController({
    required this.level,
    IdiomsRepository? repository,
    IdiomAssetLoader? assetLoader,
    HapticService? hapticService,
    TtsService? ttsService,
    Random? random,
  }) : _repository =
           repository ?? AssetIdiomsRepository(assetLoader: assetLoader),
       _hapticOverride = hapticService,
       _ttsOverride = ttsService,
       _random = random ?? Random();

  HapticService? get _haptic {
    if (_hapticOverride != null) return _hapticOverride;
    return di.sl.isRegistered<HapticService>() ? di.sl<HapticService>() : null;
  }

  TtsService? get _tts {
    if (_ttsOverride != null) return _ttsOverride;
    return di.sl.isRegistered<TtsService>() ? di.sl<TtsService>() : null;
  }

  PreparedIdiomDrill? get currentDrill {
    final list = drills.value;
    final idx = currentIndex.value;
    if (idx < 0 || idx >= list.length) return null;
    return list[idx];
  }

  bool get isHintAvailable {
    final drill = currentDrill;
    if (isLoading.value || errorMessage.value != null || drill == null) {
      return false;
    }
    if (drill.source.hint.isEmpty) return false;
    return !(hasChecked.value && isCorrect.value);
  }

  bool get isActionEnabled {
    final drill = currentDrill;
    if (isLoading.value || errorMessage.value != null || drill == null) {
      return false;
    }
    if (hasChecked.value && isCorrect.value) return true;
    if (drill.source.isPhraseTumbler) return true;
    if (drill.source.isBlindRecall) return typedAnswer.value.trim().isNotEmpty;
    return selectedSceneIndex.value != null;
  }

  String get actionLabel {
    final drill = currentDrill;
    if (drill == null) return 'Check';
    if (hasChecked.value && isCorrect.value) {
      if (currentIndex.value < drills.value.length - 1 ||
          _missedSources.isNotEmpty) {
        return 'Next drill';
      }
      return 'Start test';
    }
    if (drill.source.isPhraseTumbler) return 'Check phrase';
    if (drill.source.isBlindRecall) return 'Check answer';
    return 'Check choice';
  }

  String get actionLabelKey {
    final drill = currentDrill;
    if (drill == null) return 'idioms_game.action_check';
    if (hasChecked.value && isCorrect.value) {
      if (currentIndex.value < drills.value.length - 1 ||
          _missedSources.isNotEmpty) {
        return 'idioms_game.action_next_drill';
      }
      return 'idioms_game.action_enter_mastery';
    }
    if (drill.source.isPhraseTumbler) return 'idioms_game.action_lock_phrase';
    if (drill.source.isBlindRecall) return 'idioms_game.action_check';
    return 'idioms_game.action_check_usage';
  }

  Future<void> load() async {
    isLoading.value = true;
    errorMessage.value = null;

    try {
      final raw = await _repository.loadPracticeDrills(level);
      if (raw.isEmpty) {
        errorMessage.value = 'No practice drills found for Level $level.';
        drills.value = const [];
      } else {
        _missedSources.clear();
        isRetryRound.value = false;
        retryCount.value = 0;
        drills.value = raw
            .map((d) => PreparedIdiomDrill.fromSource(d, _random))
            .toList();
        _setupDrill(0);
      }
    } catch (_) {
      errorMessage.value =
          'Unable to load practice drills for Level $level. Please retry.';
      drills.value = const [];
    } finally {
      isLoading.value = false;
    }
  }

  void _setupDrill(int index) {
    currentIndex.value = index;
    final drill = drills.value[index];
    // Start reels off-target when possible so the learner actively spins them.
    final initialPositions = <int>[];
    for (final slot in drill.reels) {
      if (slot.choices.length > 1) {
        initialPositions.add((slot.correctIndex + 1) % slot.choices.length);
      } else {
        initialPositions.add(0);
      }
    }
    reelPositions.value = initialPositions;
    selectedSceneIndex.value = null;
    hasChecked.value = false;
    isCorrect.value = false;
    feedbackText.value = null;
    showHint.value = false;
    missCount.value = 0;
    answerRevealed.value = false;
    typedAnswer.value = '';
    showMaskClue.value = false;
    if (isRetryRound.value) {
      retryCount.value = drills.value.length - index;
    }
  }

  void cycleReel(int reelIndex, int delta) {
    if (hasChecked.value && isCorrect.value) return;
    final drill = currentDrill;
    if (drill == null || reelIndex < 0 || reelIndex >= drill.reels.length) {
      return;
    }
    final count = drill.reels[reelIndex].choices.length;
    if (count <= 1) return;

    final updated = List<int>.from(reelPositions.value);
    updated[reelIndex] = (updated[reelIndex] + delta + count) % count;
    reelPositions.value = updated;
    _clearWrongFeedback();
    _haptic?.selection();
  }

  void selectScene(int optionIndex) {
    if (hasChecked.value && isCorrect.value) return;
    selectedSceneIndex.value = optionIndex;
    _clearWrongFeedback();
    _haptic?.selection();
  }

  void setTypedAnswer(String value) {
    if (hasChecked.value && isCorrect.value) return;
    typedAnswer.value = value;
    _clearWrongFeedback();
  }

  void _clearWrongFeedback() {
    if (hasChecked.value && !isCorrect.value) {
      hasChecked.value = false;
      feedbackText.value = null;
    }
  }

  void toggleHint() {
    showHint.value = !showHint.value;
    _haptic?.selection();
  }

  void toggleMaskClue() {
    showMaskClue.value = !showMaskClue.value;
    _haptic?.selection();
  }

  void _recordMissedCurrent(IdiomPracticeDrill source) {
    if (isRetryRound.value) return;
    if (!_missedSources.contains(source)) {
      _missedSources.add(source);
    }
  }

  void revealAnswer() {
    final drill = currentDrill;
    if (drill == null) return;
    _recordMissedCurrent(drill.source);
    if (drill.source.isPhraseTumbler) {
      reelPositions.value = [for (final r in drill.reels) r.correctIndex];
      feedbackText.value = 'Answer: "${drill.source.word}".';
    } else if (drill.source.isBlindRecall) {
      typedAnswer.value = drill.source.word;
      feedbackText.value = 'Answer: "${drill.source.word}".';
    } else {
      selectedSceneIndex.value = drill.correctSceneIndex;
      feedbackText.value = drill.feedbackPerOption.isNotEmpty
          ? drill.feedbackPerOption[drill.correctSceneIndex]
          : 'Answer shown.';
    }
    hasChecked.value = true;
    isCorrect.value = true;
    answerRevealed.value = true;
    _haptic?.selection();
  }

  void handlePrimaryAction({required VoidCallback onComplete}) {
    if (!isActionEnabled) return;
    if (hasChecked.value && isCorrect.value) {
      stopTts();
      if (currentIndex.value < drills.value.length - 1) {
        _setupDrill(currentIndex.value + 1);
      } else if (_missedSources.isNotEmpty) {
        final retryBatch = _missedSources
            .map((d) => PreparedIdiomDrill.fromSource(d, _random))
            .toList();
        _missedSources.clear();
        isRetryRound.value = true;
        retryCount.value = retryBatch.length;
        drills.value = retryBatch;
        _setupDrill(0);
        _haptic?.selection();
      } else {
        _haptic?.success();
        onComplete();
      }
      return;
    }

    final drill = currentDrill;
    if (drill == null) return;

    if (drill.source.isPhraseTumbler) {
      var allMatch = drill.reels.isNotEmpty;
      for (var i = 0; i < drill.reels.length; i++) {
        if (i >= reelPositions.value.length ||
            reelPositions.value[i] != drill.reels[i].correctIndex) {
          allMatch = false;
          break;
        }
      }
      final msg = allMatch
          ? 'Right! "${drill.source.word}" is exact.'
          : (drill.source.feedbackIfWrong.isNotEmpty
                ? drill.source.feedbackIfWrong
                : 'Not quite — adjust the words to match the idiom.');
      _applyCheckResult(allMatch, drill.source, msg);
    } else if (drill.source.isBlindRecall) {
      final (matched, msg) = evaluateBlindIdiomAnswer(
        typedAnswer.value,
        drill.source.word,
      );
      _applyCheckResult(matched, drill.source, msg);
    } else {
      final chosen = selectedSceneIndex.value;
      if (chosen == null) return;
      final matched = chosen == drill.correctSceneIndex;
      final msg = (chosen >= 0 && chosen < drill.feedbackPerOption.length)
          ? drill.feedbackPerOption[chosen]
          : (matched ? 'Natural usage!' : 'Try another message.');
      _applyCheckResult(matched, drill.source, msg);
    }
  }

  void _applyCheckResult(bool matched, IdiomPracticeDrill source, String msg) {
    hasChecked.value = true;
    isCorrect.value = matched;
    feedbackText.value = msg;
    if (matched) {
      _haptic?.success();
    } else {
      _recordMissedCurrent(source);
      missCount.value = missCount.value + 1;
      shakeCount.value = shakeCount.value + 1;
      _haptic?.error();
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
    isLoading.dispose();
    errorMessage.dispose();
    drills.dispose();
    currentIndex.dispose();
    reelPositions.dispose();
    selectedSceneIndex.dispose();
    hasChecked.dispose();
    isCorrect.dispose();
    feedbackText.dispose();
    showHint.dispose();
    missCount.dispose();
    shakeCount.dispose();
    answerRevealed.dispose();
    typedAnswer.dispose();
    showMaskClue.dispose();
    isRetryRound.dispose();
    retryCount.dispose();
  }
}
