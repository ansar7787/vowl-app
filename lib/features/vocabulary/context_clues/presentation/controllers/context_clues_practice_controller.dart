import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vowl/features/vocabulary/context_clues/data/datasources/context_clues_phase_data_source.dart';
import 'package:vowl/features/vocabulary/context_clues/data/datasources/context_clues_weak_vault.dart';
import 'package:vowl/features/vocabulary/context_clues/data/models/context_clues_practice_item.dart';

/// Manages Visual Clue Wire and Context Clash Fixer UI state in Practice.
class ContextCluesPracticeController {
  final ContextCluesPhaseDataSource _dataSource;
  final ContextCluesWeakVault _vault;

  ContextCluesPracticeController({
    ContextCluesPhaseDataSource? dataSource,
    ContextCluesWeakVault? vault,
  }) : _dataSource = dataSource ?? const AssetContextCluesPhaseDataSource(),
       _vault = vault ?? const ContextCluesWeakVault();

  final ValueNotifier<bool> isLoading = ValueNotifier<bool>(true);
  final ValueNotifier<String?> errorMessage = ValueNotifier<String?>(null);
  final ValueNotifier<List<ContextCluesPracticeItem>> items =
      ValueNotifier<List<ContextCluesPracticeItem>>(const []);
  final ValueNotifier<int> currentIndex = ValueNotifier<int>(0);
  final ValueNotifier<bool> hintVisible = ValueNotifier<bool>(false);
  final ValueNotifier<String?> feedbackMessage = ValueNotifier<String?>(null);
  final ValueNotifier<bool> isExerciseSolved = ValueNotifier<bool>(false);
  final ValueNotifier<int> shakeTick = ValueNotifier<int>(0);

  // Clue Wire state
  final ValueNotifier<List<String>> rightMeanings = ValueNotifier<List<String>>(
    const [],
  );
  final ValueNotifier<int?> activeLeftPin = ValueNotifier<int?>(null);
  final ValueNotifier<Map<int, int>> connectedWires =
      ValueNotifier<Map<int, int>>({});

  // Clash Fixer state
  final ValueNotifier<bool> clashClueSpotted = ValueNotifier<bool>(false);
  final ValueNotifier<String?> chosenRepairWord = ValueNotifier<String?>(null);

  bool _disposed = false;

  ContextCluesPracticeItem? get currentItem {
    final list = items.value;
    if (list.isEmpty || currentIndex.value >= list.length) return null;
    return list[currentIndex.value];
  }

  bool get isLastExercise =>
      items.value.isNotEmpty && currentIndex.value >= items.value.length - 1;

  Future<void> loadLevel(int level, {AssetBundle? bundle}) async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final loaded = await _dataSource.loadPracticeItems(level, bundle: bundle);
      final finalItems = List<ContextCluesPracticeItem>.from(loaded);
      final weakEntries = await _vault.loadWeakEntries().timeout(
        const Duration(milliseconds: 250),
        onTimeout: () => const [],
      );
      if (weakEntries.isNotEmpty) {
        final weakWords = weakEntries.map((e) => e.normalizedKey).toSet();
        final excludeIds = finalItems.map((e) => e.id).toSet();
        final reviewItem = await _dataSource.findPracticeReviewItem(
          level,
          weakWords: weakWords,
          excludeIds: excludeIds,
          bundle: bundle,
        );
        if (reviewItem != null) {
          finalItems.add(reviewItem);
        }
      }
      if (_disposed) return;
      items.value = finalItems;
      currentIndex.value = 0;
      _setupCurrentExercise();
    } on ContextCluesDataException catch (e) {
      if (_disposed) return;
      items.value = const [];
      errorMessage.value = e.message;
    } catch (_) {
      if (_disposed) return;
      items.value = const [];
      errorMessage.value =
          'Could not load Context Clues Practice exercises. Please try again.';
    } finally {
      if (!_disposed) {
        isLoading.value = false;
      }
    }
  }

  void toggleHint() {
    hintVisible.value = true;
    final item = currentItem;
    if (item != null && !item.isClueWire && !clashClueSpotted.value) {
      clashClueSpotted.value = true;
    }
  }

  // ── Clue Wire Actions ──────────────────────────────────────────────────────

  void selectLeftPin(int leftIndex) {
    if (isExerciseSolved.value) return;
    if (connectedWires.value.containsKey(leftIndex)) return;
    activeLeftPin.value = activeLeftPin.value == leftIndex ? null : leftIndex;
    feedbackMessage.value = null;
  }

  void selectRightPin(int rightIndex) {
    final item = currentItem;
    if (item == null || !item.isClueWire || isExerciseSolved.value) return;
    final leftIdx = activeLeftPin.value;
    if (leftIdx == null) {
      feedbackMessage.value = 'Tap a highlighted word card on the left first.';
      return;
    }
    if (connectedWires.value.containsValue(rightIndex)) return;

    final expectedMeaning = item.pairs[leftIdx].meaning;
    final pickedMeaning = rightMeanings.value[rightIndex];

    if (pickedMeaning == expectedMeaning) {
      final next = Map<int, int>.from(connectedWires.value);
      next[leftIdx] = rightIndex;
      connectedWires.value = next;
      activeLeftPin.value = null;
      unawaited(
        _vault.recordAttempt(
          word: item.pairs[leftIdx].word,
          meaning: item.pairs[leftIdx].meaning,
          clueType: item.pairs[leftIdx].clueType,
          isCorrect: true,
        ),
      );

      if (next.length >= item.pairs.length) {
        isExerciseSolved.value = true;
        feedbackMessage.value = item.explanation;
      } else {
        feedbackMessage.value =
            'Nice! "${item.pairs[leftIdx].clueSpan}" explains "${item.pairs[leftIdx].word}". Now match the next word.';
      }
    } else {
      activeLeftPin.value = null;
      shakeTick.value++;
      unawaited(
        _vault.recordAttempt(
          word: item.pairs[leftIdx].word,
          meaning: item.pairs[leftIdx].meaning,
          clueType: item.pairs[leftIdx].clueType,
          isCorrect: false,
        ),
      );
      feedbackMessage.value =
          'Not "$pickedMeaning" — check "${item.pairs[leftIdx].clueSpan}".';
    }
  }

  // ── Clash Fixer Actions ────────────────────────────────────────────────────

  void spotClashingClue() {
    if (isExerciseSolved.value || clashClueSpotted.value) return;
    clashClueSpotted.value = true;
    feedbackMessage.value = 'Good catch! Now choose the word that fits.';
  }

  void tapNonCluePassageWord() {
    final item = currentItem;
    if (item == null || isExerciseSolved.value || clashClueSpotted.value) {
      return;
    }
    shakeTick.value++;
    feedbackMessage.value =
        'Look for the words that show "${item.wrongWord}" does not fit.';
  }

  void selectRepairWord(String word) {
    final item = currentItem;
    if (item == null || item.isClueWire || isExerciseSolved.value) return;
    if (!clashClueSpotted.value) {
      clashClueSpotted.value = true;
    }
    chosenRepairWord.value = word;

    if (word.toLowerCase() == item.correctRepair.toLowerCase()) {
      isExerciseSolved.value = true;
      feedbackMessage.value = item.explanation;
      unawaited(
        _vault.recordAttempt(
          word: item.correctRepair,
          meaning: item.clashingClue,
          clueType: 'Contrast',
          isCorrect: true,
        ),
      );
    } else {
      shakeTick.value++;
      unawaited(
        _vault.recordAttempt(
          word: item.correctRepair,
          meaning: item.clashingClue,
          clueType: 'Contrast',
          isCorrect: false,
        ),
      );
      feedbackMessage.value =
          item.trapReasons[word] ??
          '"$word" still contradicts "${item.clashingClue}". Try another fit.';
    }
  }

  bool advance() {
    if (!isExerciseSolved.value) return false;
    if (currentIndex.value < items.value.length - 1) {
      currentIndex.value++;
      _setupCurrentExercise();
      return true;
    }
    return false;
  }

  void _setupCurrentExercise() {
    final item = currentItem;
    hintVisible.value = false;
    feedbackMessage.value = null;
    isExerciseSolved.value = false;
    activeLeftPin.value = null;
    connectedWires.value = {};
    clashClueSpotted.value = false;
    chosenRepairWord.value = null;

    if (item != null && item.isClueWire) {
      final meanings = <String>[
        ...item.pairs.map((p) => p.meaning),
        if (item.decoyMeaning.isNotEmpty) item.decoyMeaning,
      ];
      meanings.shuffle(Random(item.id.hashCode ^ item.level));
      rightMeanings.value = meanings;
    } else {
      rightMeanings.value = const [];
    }
  }

  void dispose() {
    _disposed = true;
    isLoading.dispose();
    errorMessage.dispose();
    items.dispose();
    currentIndex.dispose();
    hintVisible.dispose();
    feedbackMessage.dispose();
    isExerciseSolved.dispose();
    shakeTick.dispose();
    rightMeanings.dispose();
    activeLeftPin.dispose();
    connectedWires.dispose();
    clashClueSpotted.dispose();
    chosenRepairWord.dispose();
  }
}
