import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/idioms/data/idioms_phase_models.dart';
import 'package:vowl/features/vocabulary/idioms/data/idioms_repository.dart';

/// Prepared runtime copy of a drill with deterministically shuffled choices.
@immutable
class PreparedIdiomDrill {
  final IdiomPracticeDrill source;
  final List<IdiomReelSlot> reels;
  final List<String> sceneOptions;
  final int correctSceneIndex;
  final List<String> feedbackPerOption;

  const PreparedIdiomDrill({
    required this.source,
    required this.reels,
    required this.sceneOptions,
    required this.correctSceneIndex,
    required this.feedbackPerOption,
  });

  factory PreparedIdiomDrill.fromSource(
    IdiomPracticeDrill drill,
    Random random,
  ) {
    final shuffledReels = drill.reels.map((slot) {
      if (slot.choices.length <= 1) return slot;
      final indexed = List<int>.generate(slot.choices.length, (i) => i)
        ..shuffle(random);
      final newChoices = [for (final i in indexed) slot.choices[i]];
      final newCorrect = indexed.indexOf(slot.correctIndex);
      return IdiomReelSlot(choices: newChoices, correctIndex: newCorrect);
    }).toList();

    final rawOpts = drill.options;
    var newOpts = rawOpts;
    var newCorrectScene = drill.correctAnswerIndex;
    var newFeedback = drill.feedbackPerOption;

    if (rawOpts.length > 1) {
      final indexed = List<int>.generate(rawOpts.length, (i) => i)
        ..shuffle(random);
      newOpts = [for (final i in indexed) rawOpts[i]];
      newCorrectScene = indexed.indexOf(drill.correctAnswerIndex);
      if (drill.feedbackPerOption.length == rawOpts.length) {
        newFeedback = [for (final i in indexed) drill.feedbackPerOption[i]];
      }
    }

    return PreparedIdiomDrill(
      source: drill,
      reels: shuffledReels,
      sceneOptions: newOpts,
      correctSceneIndex: newCorrectScene < 0 ? 0 : newCorrectScene,
      feedbackPerOption: newFeedback,
    );
  }
}

/// Reactive controller for the Idioms Practice Phase ("Idiom Reel Lock & Native Usage Filter").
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
    return selectedSceneIndex.value != null;
  }

  String get actionLabel {
    final drill = currentDrill;
    if (drill == null) return 'Check';
    if (hasChecked.value && isCorrect.value) {
      return currentIndex.value >= drills.value.length - 1
          ? 'Enter Mastery'
          : 'Next Drill';
    }
    return drill.source.isPhraseTumbler ? 'Lock Phrase' : 'Check Usage';
  }

  String get actionLabelKey {
    final drill = currentDrill;
    if (drill == null) return 'idioms_game.action_check';
    if (hasChecked.value && isCorrect.value) {
      return currentIndex.value >= drills.value.length - 1
          ? 'idioms_game.action_enter_mastery'
          : 'idioms_game.action_next_drill';
    }
    return drill.source.isPhraseTumbler
        ? 'idioms_game.action_lock_phrase'
        : 'idioms_game.action_check_usage';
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
    // Start reels on non-all-correct position when choices allow so user actively spins.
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
    if (hasChecked.value && !isCorrect.value) {
      hasChecked.value = false;
      feedbackText.value = null;
    }
    _haptic?.selection();
  }

  void selectScene(int optionIndex) {
    if (hasChecked.value && isCorrect.value) return;
    selectedSceneIndex.value = optionIndex;
    if (hasChecked.value && !isCorrect.value) {
      hasChecked.value = false;
      feedbackText.value = null;
    }
    _haptic?.selection();
  }

  void toggleHint() {
    showHint.value = !showHint.value;
    _haptic?.selection();
  }

  void revealAnswer() {
    final drill = currentDrill;
    if (drill == null) return;
    if (drill.source.isPhraseTumbler) {
      reelPositions.value = [for (final r in drill.reels) r.correctIndex];
      feedbackText.value = 'Answer shown: "${drill.source.word}".';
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
      hasChecked.value = true;
      isCorrect.value = allMatch;
      if (allMatch) {
        feedbackText.value = 'Locked in! "${drill.source.word}" is exact.';
        _haptic?.success();
      } else {
        missCount.value = missCount.value + 1;
        shakeCount.value = shakeCount.value + 1;
        feedbackText.value = drill.source.feedbackIfWrong.isNotEmpty
            ? drill.source.feedbackIfWrong
            : 'Not quite — spin the reels to match the exact idiom.';
        _haptic?.error();
      }
    } else {
      final chosen = selectedSceneIndex.value;
      if (chosen == null) return;
      final matched = chosen == drill.correctSceneIndex;
      hasChecked.value = true;
      isCorrect.value = matched;
      final fb = (chosen >= 0 && chosen < drill.feedbackPerOption.length)
          ? drill.feedbackPerOption[chosen]
          : (matched ? 'Natural usage!' : 'Try another message.');
      feedbackText.value = fb;
      if (matched) {
        _haptic?.success();
      } else {
        missCount.value = missCount.value + 1;
        shakeCount.value = shakeCount.value + 1;
        _haptic?.error();
      }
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
  }
}
