import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/controllers/contextual_usage_phase_models.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/controllers/contextual_usage_weak_pairs_store.dart';
import 'package:vowl/features/vocabulary/data/services/vocabulary_phase_curriculum_loader.dart';

export 'contextual_usage_phase_models.dart';
export 'contextual_usage_weak_pairs_store.dart';

String _tr(
  String key, {
  List<String> args = const [],
  required String fallback,
}) {
  if (di.sl.isRegistered<LocaleService>()) {
    try {
      return di.sl<LocaleService>().tr(key, args: args, fallback: fallback);
    } catch (_) {}
  }
  var value = fallback;
  for (var i = 0; i < args.length; i++) {
    value = value.replaceAll('{$i}', args[i]);
  }
  return value;
}

/// Reactive controller managing isolate JSON loading and local phase state
/// for Contextual Usage Learn and Practice screens.
class ContextualUsagePhaseController {
  final int level;

  ContextualUsagePhaseController({required this.level});

  final ValueNotifier<bool> isLoading = ValueNotifier(true);
  final ValueNotifier<String?> errorMessage = ValueNotifier(null);
  final ValueNotifier<int> currentIndex = ValueNotifier(0);
  final ValueNotifier<bool> slowSpeechMode = ValueNotifier(false);

  // Learn state
  final ValueNotifier<int> selectedStopIndex = ValueNotifier(0);
  final ValueNotifier<Set<int>> visitedStops = ValueNotifier({0});

  // Practice state
  final ValueNotifier<int> sortCardIndex = ValueNotifier(0);
  final ValueNotifier<List<ContextSortCard>> activeSortCards = ValueNotifier(
    const [],
  );
  final ValueNotifier<bool> hintActive = ValueNotifier(false);
  final ValueNotifier<int> shakeCount = ValueNotifier(0);
  final ValueNotifier<String?> coachFeedback = ValueNotifier(null);
  final ValueNotifier<bool> coachIsPositive = ValueNotifier(false);
  final ValueNotifier<String?> selectedSeamWord = ValueNotifier(null);
  final ValueNotifier<bool> isSeamCompleted = ValueNotifier(false);
  final ValueNotifier<bool> isRecallMode = ValueNotifier(false);
  final ValueNotifier<List<WeakPairEntry>> weakPairs = ValueNotifier(const []);

  final ContextualUsageWeakPairsStore _weakPairsStore =
      ContextualUsageWeakPairsStore();
  final Set<String> _missedSortIds = <String>{};
  bool _disposed = false;

  List<ContextualUsageLearnItem> learnItems = const [];
  List<ContextualUsagePracticeItem> practiceItems = const [];

  String assetPathForPhase(String phase) =>
      VocabularyPhaseCurriculumLoader.batchAssetPath(
        gameType: 'contextualUsage',
        phase: phase,
        level: level,
      );

  Future<void> loadLearn({
    List<ContextualUsageLearnItem>? initialItems,
    Future<List<ContextualUsageLearnItem>> Function(int level)? loader,
  }) async {
    _refreshWeakPairs();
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
        errorMessage.value = _tr(
          'contextual_usage_ui.load_learn_empty',
          args: ['$level'],
          fallback: 'No examples found for Level $level.',
        );
      } else {
        learnItems = parsed;
        _resetLearnItemState();
      }
    } catch (_) {
      errorMessage.value = _tr(
        'contextual_usage_ui.load_learn_error',
        args: ['$level'],
        fallback: 'Could not load Level $level examples. Please retry.',
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadPractice({
    List<ContextualUsagePracticeItem>? initialItems,
    Future<List<ContextualUsagePracticeItem>> Function(int level)? loader,
  }) async {
    _refreshWeakPairs();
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
        errorMessage.value = _tr(
          'contextual_usage_ui.load_practice_empty',
          args: ['$level'],
          fallback: 'No practice questions found for Level $level.',
        );
      } else {
        practiceItems = parsed;
        _resetPracticeExerciseState();
      }
    } catch (_) {
      errorMessage.value = _tr(
        'contextual_usage_ui.load_practice_error',
        args: ['$level'],
        fallback: 'Could not load Level $level practice. Please retry.',
      );
    } finally {
      isLoading.value = false;
    }
  }

  void toggleSlowSpeech() {
    slowSpeechMode.value = !slowSpeechMode.value;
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
    if (activeSortCards.value.isEmpty && item.sortCards.isNotEmpty) {
      activeSortCards.value = List<ContextSortCard>.from(item.sortCards);
    }
    final queue = activeSortCards.value;
    final cardIdx = sortCardIndex.value;
    if (cardIdx >= queue.length) return false;
    final card = queue[cardIdx];

    if (card.correctBucket == bucketId) {
      final matchedWord = item.bucketById[bucketId]?.word ?? bucketId;
      coachIsPositive.value = true;
      coachFeedback.value = _tr(
        'contextual_usage_ui.coach_nice_fit',
        args: [card.clueWord, matchedWord],
        fallback: 'Good match — "${card.clueWord}" goes with $matchedWord.',
      );
      hintActive.value = false;
      sortCardIndex.value = cardIdx + 1;
      return true;
    }

    if (!card.isRematch && _missedSortIds.add(card.id)) {
      activeSortCards.value = [...queue, card.copyWith(isRematch: true)];
    }
    _recordMistake(item.wordPair, card.wrongBucketCoach, item.audioSentence);
    coachIsPositive.value = false;
    coachFeedback.value = card.wrongBucketCoach;
    shakeCount.value = shakeCount.value + 1;
    return false;
  }

  void toggleRecallMode() {
    isRecallMode.value = !isRecallMode.value;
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

    _recordMistake(
      item.wordPair,
      item.seamChallenge.explanation,
      item.audioSentence,
    );
    coachIsPositive.value = false;
    coachFeedback.value = item.seamChallenge.hint;
    shakeCount.value = shakeCount.value + 1;
    return false;
  }

  Future<void> markWeakPairReviewed(String pairKey) async {
    final next = await _weakPairsStore.markReviewed(pairKey);
    if (!_disposed) {
      weakPairs.value = next;
    }
  }

  Future<void> _refreshWeakPairs() async {
    final loaded = await _weakPairsStore.loadWeakPairs();
    if (!_disposed) {
      weakPairs.value = loaded;
    }
  }

  Future<void> _recordMistake(
    List<String> wordPair,
    String tip,
    String example,
  ) async {
    await _weakPairsStore.recordMistake(
      wordPair: wordPair,
      tip: tip,
      exampleSentence: example,
    );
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
    _missedSortIds.clear();
    final idx = currentIndex.value;
    if (idx >= 0 && idx < practiceItems.length) {
      final item = practiceItems[idx];
      activeSortCards.value = List<ContextSortCard>.from(item.sortCards);
      isRecallMode.value =
          item.seamChallenge.requireRecall || item.difficulty >= 4;
    } else {
      activeSortCards.value = const [];
      isRecallMode.value = false;
    }
    hintActive.value = false;
    coachFeedback.value = null;
    coachIsPositive.value = false;
    selectedSeamWord.value = null;
    isSeamCompleted.value = false;
  }

  void dispose() {
    _disposed = true;
    isLoading.dispose();
    errorMessage.dispose();
    currentIndex.dispose();
    slowSpeechMode.dispose();
    selectedStopIndex.dispose();
    visitedStops.dispose();
    sortCardIndex.dispose();
    activeSortCards.dispose();
    hintActive.dispose();
    shakeCount.dispose();
    coachFeedback.dispose();
    coachIsPositive.dispose();
    selectedSeamWord.dispose();
    isSeamCompleted.dispose();
    isRecallMode.dispose();
    weakPairs.dispose();
  }
}
