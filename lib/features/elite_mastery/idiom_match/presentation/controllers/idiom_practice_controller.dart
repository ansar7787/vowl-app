import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:vowl/core/presentation/phases/phase_tts_helper.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/elite_mastery/idiom_match/presentation/models/idiom_practice_models.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/models/idiom_weak_memory_store.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

export 'package:vowl/features/elite_mastery/idiom_match/presentation/models/idiom_practice_models.dart';
export 'package:vowl/features/elite_mastery/idiom_match/presentation/models/idiom_weak_memory_store.dart';

/// Controller managing Connections Clear and Broken-Word Tap Repair state.
class IdiomPracticeController {
  static const double kTtsRate = 0.45;

  final int level;
  final Future<String> Function(String path)? assetLoader;
  final Random? random;

  final ValueNotifier<bool> isLoading = ValueNotifier(true);
  final ValueNotifier<String?> errorMessage = ValueNotifier(null);
  final ValueNotifier<List<IdiomPracticeBoard>> boards = ValueNotifier(
    const [],
  );
  final ValueNotifier<int> currentIndex = ValueNotifier(0);

  final ValueNotifier<List<int>> situationOrder = ValueNotifier(const []);
  final ValueNotifier<List<IdiomChoiceItem>> idiomChoices = ValueNotifier(
    const [],
  );
  final ValueNotifier<int?> selectedSituationIdx = ValueNotifier(null);
  final ValueNotifier<int?> selectedChoiceIdx = ValueNotifier(null);
  final ValueNotifier<Set<int>> matchedPairIndices = ValueNotifier(const {});
  final ValueNotifier<String?> boardFeedback = ValueNotifier(null);
  final ValueNotifier<bool> lastFeedbackWasMatch = ValueNotifier(false);
  final ValueNotifier<int> boardShakeCount = ValueNotifier(0);
  final ValueNotifier<int> boardMistakes = ValueNotifier(0);
  final ValueNotifier<Set<int>> trippedPairIndices = ValueNotifier(const {});
  final ValueNotifier<bool> showHint = ValueNotifier(false);

  final ValueNotifier<bool> isRepairSolved = ValueNotifier(false);
  final ValueNotifier<String?> repairFeedback = ValueNotifier(null);
  final ValueNotifier<int> repairShakeCount = ValueNotifier(0);
  final ValueNotifier<WeakIdiomEntry?> weakWarmupItem = ValueNotifier(null);

  bool _disposed = false;

  IdiomPracticeController({required this.level, this.assetLoader, this.random});

  IdiomPracticeBoard? get currentBoard {
    final list = boards.value;
    if (list.isEmpty) return null;
    return list[currentIndex.value.clamp(0, list.length - 1)];
  }

  bool get allPairsMatched {
    final b = currentBoard;
    if (b == null) return false;
    return matchedPairIndices.value.length >= b.pairs.length;
  }

  bool get isLastBoard {
    final list = boards.value;
    if (list.isEmpty) return true;
    return currentIndex.value >= list.length - 1;
  }

  bool get isActionEnabled => currentBoard != null && isRepairSolved.value;

  bool get isHintAvailable {
    final b = currentBoard;
    return b != null && b.hint.trim().isNotEmpty && !isRepairSolved.value;
  }

  String get actionLabel {
    final b = currentBoard;
    if (b == null) return 'Continue';
    if (!allPairsMatched) {
      return 'Match Pairs (${matchedPairIndices.value.length}/${b.pairs.length})';
    }
    if (!isRepairSolved.value) {
      return 'Tap the Broken Word';
    }
    return isLastBoard ? 'Start Mastery' : 'Next Board';
  }

  void preWarmTts() => unawaited(PhaseTtsHelper.preWarmConfiguredLanguages());

  void stopAudio() => PhaseTtsHelper.stopAll(stopService: true);

  Future<void> load() async {
    if (_disposed) return;
    isLoading.value = true;
    errorMessage.value = null;

    try {
      final raw = await ElitePhaseHelper.loadQuests(
        gameType: 'idiomMatch',
        phase: 'practice',
        level: level,
        assetLoader: assetLoader,
      );
      if (_disposed) return;

      final parsed = raw
          .map((q) => IdiomPracticeBoard.fromJson(q, fallbackLevel: level))
          .where((b) => b.pairs.isNotEmpty)
          .toList();

      if (parsed.isEmpty) {
        errorMessage.value = 'No practice boards found for Level $level.';
      } else {
        boards.value = parsed;
        currentIndex.value = 0;
        _prepareBoard();
        await _loadWeakWarmup(parsed);
      }
    } catch (_) {
      if (!_disposed) {
        errorMessage.value =
            'Could not load Practice for Level $level. Please try again.';
      }
    } finally {
      if (!_disposed) {
        isLoading.value = false;
      }
    }
  }

  void toggleHint() {
    if (!isHintAvailable) return;
    ElitePhaseHelper.playSelectionHaptic();
    showHint.value = !showHint.value;
  }

  void speakText(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _disposed) return;
    ElitePhaseHelper.playAudio(trimmed, speed: kTtsRate);
  }

  Future<void> _loadWeakWarmup(List<IdiomPracticeBoard> loadedBoards) async {
    final activeIdioms = {
      for (final b in loadedBoards)
        for (final p in b.pairs) p.idiom,
    };
    final candidate = await IdiomWeakMemoryStore.pickNextReview(
      excludeIdioms: activeIdioms,
    );
    if (!_disposed && candidate != null) {
      weakWarmupItem.value = candidate;
    }
  }

  void dismissWeakWarmup() {
    final item = weakWarmupItem.value;
    if (item == null || _disposed) return;
    ElitePhaseHelper.playSelectionHaptic();
    weakWarmupItem.value = null;
    unawaited(IdiomWeakMemoryStore.markMastered(item.idiom));
  }

  /// Displays and plays the completed sentence of an already matched pair chip.
  void reviewMatchedPair(int pairIndex) {
    final board = currentBoard;
    if (board == null || pairIndex < 0 || pairIndex >= board.pairs.length) {
      return;
    }
    final sentence = board.pairs[pairIndex].completedSentence;
    ElitePhaseHelper.playSelectionHaptic();
    lastFeedbackWasMatch.value = true;
    boardFeedback.value = sentence;
    speakText(sentence);
  }

  void selectSituation(int pairIndex) {
    if (allPairsMatched) return;
    if (matchedPairIndices.value.contains(pairIndex)) return;
    ElitePhaseHelper.playSelectionHaptic();
    selectedSituationIdx.value = selectedSituationIdx.value == pairIndex
        ? null
        : pairIndex;
    _tryEvaluateSelection();
  }

  void selectIdiomChoice(int choiceIndex) {
    if (allPairsMatched) return;
    if (choiceIndex < 0 || choiceIndex >= idiomChoices.value.length) return;
    final choice = idiomChoices.value[choiceIndex];
    if (choice.pairIndex >= 0 &&
        matchedPairIndices.value.contains(choice.pairIndex)) {
      return;
    }
    ElitePhaseHelper.playSelectionHaptic();
    selectedChoiceIdx.value = selectedChoiceIdx.value == choiceIndex
        ? null
        : choiceIndex;
    _tryEvaluateSelection();
  }

  void _tryEvaluateSelection() {
    final sitIdx = selectedSituationIdx.value;
    final chIdx = selectedChoiceIdx.value;
    final board = currentBoard;
    if (sitIdx == null || chIdx == null || board == null) return;
    if (sitIdx < 0 || sitIdx >= board.pairs.length) return;
    if (chIdx < 0 || chIdx >= idiomChoices.value.length) return;

    final choice = idiomChoices.value[chIdx];
    final isMatch = choice.pairIndex == sitIdx;

    selectedSituationIdx.value = null;
    selectedChoiceIdx.value = null;

    if (isMatch) {
      final pair = board.pairs[sitIdx];
      matchedPairIndices.value = {...matchedPairIndices.value, sitIdx};
      lastFeedbackWasMatch.value = true;
      boardFeedback.value = pair.completedSentence;
      _triggerHaptic(success: true);
      speakText(pair.completedSentence);
    } else {
      lastFeedbackWasMatch.value = false;
      boardShakeCount.value = boardShakeCount.value + 1;
      boardMistakes.value = boardMistakes.value + 1;
      trippedPairIndices.value = {...trippedPairIndices.value, sitIdx};
      boardFeedback.value = choice.pairIndex == -1
          ? (board.decoyTrapNote.isNotEmpty
                ? board.decoyTrapNote
                : 'Careful — "${choice.idiom}" is a decoy that fits a different context.')
          : board.pairs[sitIdx].trapNote;
      final missedPair = board.pairs[sitIdx];
      unawaited(
        IdiomWeakMemoryStore.recordWeak(
          WeakIdiomEntry(
            idiom: missedPair.idiom,
            sentence: missedPair.completedSentence,
            note: missedPair.trapNote,
            fromLevel: level,
          ),
        ),
      );
      _triggerHaptic(success: false);
    }
  }

  void tapRepairWord(int wordIndex) {
    final board = currentBoard;
    if (board == null || !allPairsMatched || isRepairSolved.value) return;
    if (wordIndex < 0 || wordIndex >= board.repairSentenceWords.length) return;

    if (wordIndex == board.brokenWordIndex) {
      isRepairSolved.value = true;
      repairFeedback.value = board.repairExplanation;
      _triggerHaptic(success: true);
      speakText(board.repairedSentence);
    } else {
      repairShakeCount.value = repairShakeCount.value + 1;
      repairFeedback.value =
          'Not "${board.repairSentenceWords[wordIndex]}" — look for the word inside the idiom that sounds off.';
      _triggerHaptic(success: false);
    }
  }

  void advanceBoard({required VoidCallback onComplete}) {
    if (!isActionEnabled) return;
    stopAudio();
    ElitePhaseHelper.playSelectionHaptic();
    if (currentIndex.value < boards.value.length - 1) {
      currentIndex.value = currentIndex.value + 1;
      _prepareBoard();
    } else {
      onComplete();
    }
  }

  void _prepareBoard() {
    final board = currentBoard;
    if (board == null) return;
    final rng = random ?? Random(board.id.hashCode);

    final sOrder = List<int>.generate(board.pairs.length, (i) => i);
    if (sOrder.length > 1) {
      sOrder.shuffle(rng);
      if (sOrder.asMap().entries.every((e) => e.key == e.value)) {
        final first = sOrder.removeAt(0);
        sOrder.add(first);
      }
    }

    final choices = <IdiomChoiceItem>[
      for (int i = 0; i < board.pairs.length; i++)
        IdiomChoiceItem(idiom: board.pairs[i].idiom, pairIndex: i),
      if (board.decoyIdiom.trim().isNotEmpty)
        IdiomChoiceItem(idiom: board.decoyIdiom, pairIndex: -1),
    ];
    if (choices.length > 1) {
      choices.shuffle(rng);
      final sameRowAsSituations = sOrder.asMap().entries.every(
        (e) => e.key < choices.length && choices[e.key].pairIndex == e.value,
      );
      if (sameRowAsSituations) {
        final first = choices.removeAt(0);
        choices.add(first);
      }
    }

    situationOrder.value = sOrder;
    idiomChoices.value = choices;
    selectedSituationIdx.value = null;
    selectedChoiceIdx.value = null;
    matchedPairIndices.value = const {};
    boardFeedback.value = null;
    lastFeedbackWasMatch.value = false;
    boardMistakes.value = 0;
    trippedPairIndices.value = const {};
    showHint.value = false;
    isRepairSolved.value = false;
    repairFeedback.value = null;
  }

  void _triggerHaptic({required bool success}) {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        if (success) {
          di.sl<HapticService>().success();
        } else {
          di.sl<HapticService>().error();
        }
      }
    } catch (_) {}
  }

  void dispose() {
    _disposed = true;
    stopAudio();
    isLoading.dispose();
    errorMessage.dispose();
    boards.dispose();
    currentIndex.dispose();
    situationOrder.dispose();
    idiomChoices.dispose();
    selectedSituationIdx.dispose();
    selectedChoiceIdx.dispose();
    matchedPairIndices.dispose();
    boardFeedback.dispose();
    lastFeedbackWasMatch.dispose();
    boardShakeCount.dispose();
    boardMistakes.dispose();
    trippedPairIndices.dispose();
    showHint.dispose();
    isRepairSolved.dispose();
    repairFeedback.dispose();
    repairShakeCount.dispose();
    weakWarmupItem.dispose();
  }
}
