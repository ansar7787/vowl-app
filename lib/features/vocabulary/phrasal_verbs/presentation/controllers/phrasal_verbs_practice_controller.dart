import 'package:flutter/foundation.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_data_source.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_models.dart';

/// Coordinates Practice-phase state across Action Domino, Split-or-Stick, and Daily Pair.
class PhrasalVerbsPracticeController {
  final PhrasalVerbsPhaseDataSource _dataSource;
  final Future<List<PhrasalPracticeExercise>> Function(int level)?
  _customLoader;
  final void Function(String text)? _customSpeak;

  PhrasalVerbsPracticeController({
    PhrasalVerbsPhaseDataSource? dataSource,
    Future<List<PhrasalPracticeExercise>> Function(int level)? customLoader,
    void Function(String text)? customSpeak,
  }) : _dataSource = dataSource ?? const AssetPhrasalVerbsPhaseDataSource(),
       _customLoader = customLoader,
       _customSpeak = customSpeak;

  final ValueNotifier<bool> isLoading = ValueNotifier(true);
  final ValueNotifier<String?> errorMessage = ValueNotifier(null);
  final ValueNotifier<List<PhrasalPracticeExercise>> exercises = ValueNotifier(
    const [],
  );
  final ValueNotifier<int> currentIndex = ValueNotifier(0);
  final ValueNotifier<bool> hintVisible = ValueNotifier(false);
  final ValueNotifier<bool> isSolved = ValueNotifier(false);
  final ValueNotifier<String?> feedbackMessage = ValueNotifier(null);
  final ValueNotifier<bool?> feedbackIsSuccess = ValueNotifier(null);
  final ValueNotifier<int> shakeCount = ValueNotifier(0);

  // Action Domino state
  final ValueNotifier<String?> selectedDominoParticle = ValueNotifier(null);

  // Split-or-Stick state
  final ValueNotifier<Set<String>> foundSplitTracks = ValueNotifier(const {});
  final ValueNotifier<String?> lastRejectedTrack = ValueNotifier(null);

  // Daily Pair state
  final ValueNotifier<String?> step1Choice = ValueNotifier(null);
  final ValueNotifier<String?> step2Choice = ValueNotifier(null);

  PhrasalPracticeExercise? get currentExercise {
    final list = exercises.value;
    final idx = currentIndex.value;
    if (idx < 0 || idx >= list.length) return null;
    return list[idx];
  }

  Future<void> load(int level) async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final loaded = _customLoader != null
          ? await _customLoader(level)
          : await _dataSource.loadPracticeExercises(level);
      if (loaded.isEmpty) {
        errorMessage.value =
            'No practice exercises available for level $level yet.';
      } else {
        exercises.value = loaded;
        currentIndex.value = 0;
        _resetExerciseState();
      }
    } catch (_) {
      errorMessage.value =
          'Could not load practice exercises for level $level. Please try again.';
    } finally {
      isLoading.value = false;
    }
  }

  void toggleHint() {
    hintVisible.value = !hintVisible.value;
    _hapticSelection();
  }

  /// Evaluates a candidate inside [ActionDominoExercise].
  void selectDominoCandidate(DominoCandidate candidate) {
    if (isSolved.value) return;
    selectedDominoParticle.value = candidate.particle;
    feedbackMessage.value = candidate.feedback;
    feedbackIsSuccess.value = candidate.isCorrect;

    if (candidate.isCorrect) {
      isSolved.value = true;
      _hapticSuccess();
      final ex = currentExercise;
      if (ex is ActionDominoExercise && ex.textToSpeak.isNotEmpty) {
        speak(ex.textToSpeak);
      }
    } else {
      shakeCount.value = shakeCount.value + 1;
      _hapticError();
    }
  }

  /// Evaluates dropping/tapping [track] ('split' or 'together') in [SplitOrStickExercise].
  void trySplitTrack(String track) {
    final ex = currentExercise;
    if (ex is! SplitOrStickExercise || isSolved.value) return;

    if (ex.validTracks.contains(track)) {
      lastRejectedTrack.value = null;
      if (foundSplitTracks.value.contains(track)) {
        feedbackIsSuccess.value = true;
        feedbackMessage.value =
            'Already unlocked! Now test the other track to complete both.';
        _hapticSelection();
        return;
      }
      final updated = Set<String>.from(foundSplitTracks.value)..add(track);
      foundSplitTracks.value = updated;
      final isDone = updated.length >= ex.validTracks.length;
      feedbackIsSuccess.value = true;
      feedbackMessage.value = track == 'split'
          ? ex.splitFeedback
          : ex.togetherFeedback;

      if (isDone) {
        isSolved.value = true;
        _hapticSuccess();
        speak(
          track == 'split'
              ? '${ex.sentencePrefix} ${ex.verb} ${ex.pill} ${ex.particle} ${ex.sentenceSuffix}'
              : '${ex.sentencePrefix} ${ex.verb} ${ex.particle} ${ex.pill} ${ex.sentenceSuffix}',
        );
      } else {
        _hapticSelection();
      }
    } else {
      lastRejectedTrack.value = track;
      feedbackIsSuccess.value = false;
      feedbackMessage.value = track == 'split'
          ? ex.splitFeedback
          : ex.togetherFeedback;
      shakeCount.value = shakeCount.value + 1;
      _hapticError();
    }
  }

  /// Evaluates selecting [particle] for step 1 or 2 of [DailyPairExercise].
  void selectPairStep(int step, String particle) {
    final ex = currentExercise;
    if (ex is! DailyPairExercise || isSolved.value) return;

    final isCorrect = step == 1
        ? particle == ex.step1Target
        : particle == ex.step2Target;

    if (!isCorrect) {
      feedbackIsSuccess.value = false;
      final verb = step == 1 ? ex.step1Verb : ex.step2Verb;
      feedbackMessage.value =
          "'$verb $particle' doesn't fit step $step. Check the cue and try another particle.";
      shakeCount.value = shakeCount.value + 1;
      _hapticError();
      return;
    }

    if (step == 1) {
      step1Choice.value = particle;
    } else {
      step2Choice.value = particle;
    }

    if (step1Choice.value == ex.step1Target &&
        step2Choice.value == ex.step2Target) {
      isSolved.value = true;
      feedbackIsSuccess.value = true;
      feedbackMessage.value = ex.explanation;
      _hapticSuccess();
      speak(
        '${ex.step1Verb} ${ex.step1Target}. ${ex.step2Verb} ${ex.step2Target}.',
      );
    } else {
      feedbackIsSuccess.value = true;
      feedbackMessage.value = step == 1
          ? 'Step 1 locked! Now complete Step 2.'
          : 'Step 2 locked! Now complete Step 1.';
      _hapticSelection();
    }
  }

  bool nextExercise() {
    if (currentIndex.value < exercises.value.length - 1) {
      currentIndex.value = currentIndex.value + 1;
      _resetExerciseState();
      _hapticSelection();
      return true;
    }
    return false;
  }

  void speak(String text) {
    if (text.trim().isEmpty) return;
    if (_customSpeak != null) {
      _customSpeak(text);
      return;
    }
    if (di.sl.isRegistered<TtsService>()) {
      try {
        di.sl<TtsService>().speak(text);
      } catch (_) {}
    }
  }

  void _resetExerciseState() {
    hintVisible.value = false;
    isSolved.value = false;
    feedbackMessage.value = null;
    feedbackIsSuccess.value = null;
    selectedDominoParticle.value = null;
    foundSplitTracks.value = const {};
    lastRejectedTrack.value = null;
    step1Choice.value = null;
    step2Choice.value = null;
  }

  void _hapticSelection() {
    if (di.sl.isRegistered<HapticService>()) {
      try {
        di.sl<HapticService>().selection();
      } catch (_) {}
    }
  }

  void _hapticSuccess() {
    if (di.sl.isRegistered<HapticService>()) {
      try {
        di.sl<HapticService>().success();
      } catch (_) {}
    }
  }

  void _hapticError() {
    if (di.sl.isRegistered<HapticService>()) {
      try {
        di.sl<HapticService>().error();
      } catch (_) {}
    }
  }

  void dispose() {
    isLoading.dispose();
    errorMessage.dispose();
    exercises.dispose();
    currentIndex.dispose();
    hintVisible.dispose();
    isSolved.dispose();
    feedbackMessage.dispose();
    feedbackIsSuccess.dispose();
    shakeCount.dispose();
    selectedDominoParticle.dispose();
    foundSplitTracks.dispose();
    lastRejectedTrack.dispose();
    step1Choice.dispose();
    step2Choice.dispose();
  }
}
