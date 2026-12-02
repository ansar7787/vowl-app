import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/controllers/contextual_usage_phase_models.dart';

export 'contextual_usage_phase_models.dart';

/// Reactive controller managing isolate JSON loading and local phase state
/// for Contextual Usage Learn and Practice screens.
class ContextualUsagePhaseController {
  final int level;

  ContextualUsagePhaseController({required this.level});

  final ValueNotifier<bool> isLoading = ValueNotifier(true);
  final ValueNotifier<String?> errorMessage = ValueNotifier(null);
  final ValueNotifier<int> currentIndex = ValueNotifier(0);

  // Learn state
  final ValueNotifier<int> selectedStopIndex = ValueNotifier(0);
  final ValueNotifier<Set<int>> visitedStops = ValueNotifier({0});

  // Practice state
  final ValueNotifier<int> sortCardIndex = ValueNotifier(0);
  final ValueNotifier<bool> hintActive = ValueNotifier(false);
  final ValueNotifier<int> shakeCount = ValueNotifier(0);
  final ValueNotifier<String?> coachFeedback = ValueNotifier(null);
  final ValueNotifier<bool> coachIsPositive = ValueNotifier(false);
  final ValueNotifier<String?> selectedSeamWord = ValueNotifier(null);
  final ValueNotifier<bool> isSeamCompleted = ValueNotifier(false);

  List<ContextualUsageLearnItem> learnItems = const [];
  List<ContextualUsagePracticeItem> practiceItems = const [];

  int get _batchStart => ((level - 1) ~/ 10) * 10 + 1;
  int get _batchEnd => _batchStart + 9;

  String assetPathForPhase(String phase) =>
      'assets/curriculum/vocabulary/contextualUsage_${phase}_${_batchStart}_$_batchEnd.json';

  Future<void> loadLearn({
    List<ContextualUsageLearnItem>? initialItems,
    Future<List<ContextualUsageLearnItem>> Function(int level)? loader,
  }) async {
    if (initialItems != null && initialItems.isNotEmpty) {
      learnItems = initialItems;
      isLoading.value = false;
      errorMessage.value = null;
      _resetLearnItemState();
      return;
    }

    isLoading.value = true;
    errorMessage.value = null;
    try {
      final parsed = loader != null
          ? await loader(level)
          : await () async {
              final raw = await rootBundle.loadString(
                assetPathForPhase('learn'),
              );
              return compute(parseLearnBatchIsolate, {
                'json': raw,
                'level': level,
              });
            }();
      if (parsed.isEmpty) {
        errorMessage.value = 'No learning scenes found for Level $level.';
      } else {
        learnItems = parsed;
        _resetLearnItemState();
      }
    } catch (_) {
      errorMessage.value = 'Could not load Level $level scenes. Please retry.';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadPractice({
    List<ContextualUsagePracticeItem>? initialItems,
    Future<List<ContextualUsagePracticeItem>> Function(int level)? loader,
  }) async {
    if (initialItems != null && initialItems.isNotEmpty) {
      practiceItems = initialItems;
      isLoading.value = false;
      errorMessage.value = null;
      _resetPracticeExerciseState();
      return;
    }

    isLoading.value = true;
    errorMessage.value = null;
    try {
      final parsed = loader != null
          ? await loader(level)
          : await () async {
              final raw = await rootBundle.loadString(
                assetPathForPhase('practice'),
              );
              return compute(parsePracticeBatchIsolate, {
                'json': raw,
                'level': level,
              });
            }();
      if (parsed.isEmpty) {
        errorMessage.value = 'No practice drills found for Level $level.';
      } else {
        practiceItems = parsed;
        _resetPracticeExerciseState();
      }
    } catch (_) {
      errorMessage.value = 'Could not load Level $level drills. Please retry.';
    } finally {
      isLoading.value = false;
    }
  }

  void selectStop(int index, int maxStops) {
    final clamped = index.clamp(0, maxStops - 1);
    selectedStopIndex.value = clamped;
    visitedStops.value = {...visitedStops.value, clamped};
  }

  bool isLearnItemExplored(ContextualUsageLearnItem item) {
    return visitedStops.value.length >= item.scenes.length;
  }

  void moveLearnItem(int delta) {
    final next = (currentIndex.value + delta).clamp(0, learnItems.length - 1);
    if (next == currentIndex.value) return;
    currentIndex.value = next;
    _resetLearnItemState();
  }

  void _resetLearnItemState() {
    selectedStopIndex.value = 0;
    visitedStops.value = {0};
  }

  bool submitSortBucket(ContextualUsagePracticeItem item, String bucketId) {
    final cardIdx = sortCardIndex.value;
    if (cardIdx >= item.sortCards.length) return false;
    final card = item.sortCards[cardIdx];

    if (card.correctBucket == bucketId) {
      final matchedWord = item.bucketById[bucketId]?.word ?? bucketId;
      coachIsPositive.value = true;
      coachFeedback.value =
          'Nice fit! "${card.clueWord}" pairs with $matchedWord.';
      hintActive.value = false;
      sortCardIndex.value = cardIdx + 1;
      return true;
    }

    coachIsPositive.value = false;
    coachFeedback.value = card.wrongBucketCoach;
    shakeCount.value = shakeCount.value + 1;
    return false;
  }

  bool submitSeamOption(ContextualUsagePracticeItem item, String option) {
    if (isSeamCompleted.value) return true;
    selectedSeamWord.value = option;
    final isRight =
        option.trim().toLowerCase() ==
        item.seamChallenge.correctWord.trim().toLowerCase();

    if (isRight) {
      isSeamCompleted.value = true;
      coachIsPositive.value = true;
      coachFeedback.value = item.seamChallenge.explanation;
      return true;
    }

    coachIsPositive.value = false;
    coachFeedback.value = item.seamChallenge.hint;
    shakeCount.value = shakeCount.value + 1;
    return false;
  }

  void revealPracticeHint() {
    hintActive.value = true;
  }

  void advancePracticeExercise() {
    if (currentIndex.value < practiceItems.length - 1) {
      currentIndex.value = currentIndex.value + 1;
      _resetPracticeExerciseState();
    }
  }

  void _resetPracticeExerciseState() {
    sortCardIndex.value = 0;
    hintActive.value = false;
    coachFeedback.value = null;
    coachIsPositive.value = false;
    selectedSeamWord.value = null;
    isSeamCompleted.value = false;
  }

  void dispose() {
    isLoading.dispose();
    errorMessage.dispose();
    currentIndex.dispose();
    selectedStopIndex.dispose();
    visitedStops.dispose();
    sortCardIndex.dispose();
    hintActive.dispose();
    shakeCount.dispose();
    coachFeedback.dispose();
    coachIsPositive.dispose();
    selectedSeamWord.dispose();
    isSeamCompleted.dispose();
  }
}
