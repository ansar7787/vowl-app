import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:vowl/features/vocabulary/academic_word/data/academic_word_progress_store.dart';
import 'package:vowl/features/vocabulary/academic_word/data/academic_word_repository.dart';
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_models.dart';

typedef AcademicPracticeLoader =
    Future<List<AcademicPracticeExercise>> Function(int level);

/// Controller coordinating Practice phase exercises via [ValueNotifier]s.
class AcademicWordPracticeController {
  final AcademicWordRepository _repository;
  final AcademicPracticeLoader? _loader;

  final ValueNotifier<bool> isLoading = ValueNotifier(true);
  final ValueNotifier<String?> errorMessage = ValueNotifier(null);
  final ValueNotifier<List<AcademicPracticeExercise>> exercises = ValueNotifier(
    const [],
  );
  final ValueNotifier<int> currentIndex = ValueNotifier(0);
  final ValueNotifier<bool> showHint = ValueNotifier(false);

  /// Words injected into this session from the cross-level weak-word SRS store.
  final ValueNotifier<Set<String>> reviewWords = ValueNotifier(const {});

  // Shared check & coaching state
  final ValueNotifier<bool> hasChecked = ValueNotifier(false);
  final ValueNotifier<bool> isCorrect = ValueNotifier(false);
  final ValueNotifier<String?> feedbackMessage = ValueNotifier(null);

  // Mode 1: Case Pairing (`A` / `B` -> selected chip)
  final ValueNotifier<String?> activeChip = ValueNotifier(null);
  final ValueNotifier<Map<String, String>> caseAssignments = ValueNotifier({});

  // Mode 2: Clause Skeleton (`availableChunks` + `assembledIndices`)
  final ValueNotifier<List<String>> shuffledChunks = ValueNotifier(const []);
  final ValueNotifier<List<int>> assembledChunkIndices = ValueNotifier(
    const [],
  );

  // Mode 3: Logic Radar (spotted flaw token index + selected repair option)
  final ValueNotifier<int?> tappedTokenIndex = ValueNotifier(null);
  final ValueNotifier<bool> flawSpotted = ValueNotifier(false);
  final ValueNotifier<String?> selectedRepair = ValueNotifier(null);
  final ValueNotifier<bool> wrongTokenNudge = ValueNotifier(false);

  AcademicWordPracticeController({
    AcademicWordRepository? repository,
    AcademicPracticeLoader? loader,
  }) : _repository = repository ?? AssetAcademicWordRepository(),
       _loader = loader;

  AcademicPracticeExercise? get currentExercise {
    final list = exercises.value;
    final idx = currentIndex.value;
    if (idx < 0 || idx >= list.length) return null;
    return list[idx];
  }

  bool get canCheckCurrent {
    final ex = currentExercise;
    if (ex == null) return false;
    return switch (ex) {
      CasePairingExercise _ =>
        caseAssignments.value.containsKey('A') &&
            caseAssignments.value.containsKey('B'),
      ClauseSkeletonExercise s =>
        assembledChunkIndices.value.length == s.orderedChunks.length,
      LogicRadarExercise _ => flawSpotted.value && selectedRepair.value != null,
    };
  }

  Future<void> load(
    int level, {
    AcademicWordProgressStore? progressStore,
  }) async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final loaded = _loader != null
          ? await _loader(level)
          : await _repository.loadPracticeExercises(level);
      if (loaded.isEmpty) {
        errorMessage.value =
            'No practice exercises available for level $level.';
      } else {
        final merged = List<AcademicPracticeExercise>.from(loaded);
        final taggedReviews = <String>{};
        if (_loader == null && progressStore != null) {
          final dueList = progressStore
              .dueWeakWords()
              .where((w) => w.level != level)
              .toList();
          for (final due in dueList) {
            final key = due.word.trim().toLowerCase();
            final alreadyHere = merged.any(
              (ex) => ex.word.trim().toLowerCase() == key,
            );
            if (!alreadyHere) {
              final reviewEx = await _repository.findPracticeExercise(
                due.level,
                due.word,
              );
              if (reviewEx != null) {
                merged.insert(0, reviewEx);
                taggedReviews.add(key);
                break;
              }
            }
          }
        }
        reviewWords.value = taggedReviews;
        exercises.value = merged;
        currentIndex.value = 0;
        _prepareExerciseState();
      }
    } catch (_) {
      errorMessage.value =
          'Could not load practice exercises. Please try again.';
    } finally {
      isLoading.value = false;
    }
  }

  void toggleHint() {
    showHint.value = !showHint.value;
  }

  // ── Mode 1: Case Pairing ──────────────────────────────────────────────────

  void selectChip(String chip) {
    if (hasChecked.value && isCorrect.value) return;
    activeChip.value = activeChip.value == chip ? null : chip;
    if (hasChecked.value && !isCorrect.value) _clearWrongCheck();
  }

  void assignScenario(String scenarioKey) {
    if (hasChecked.value && isCorrect.value) return;
    final ex = currentExercise;
    if (ex is! CasePairingExercise) return;
    if (hasChecked.value && !isCorrect.value) _clearWrongCheck();

    final currentMap = Map<String, String>.from(caseAssignments.value);
    final chosen = activeChip.value;

    if (chosen == null) {
      // Tap filled slot to remove chip, or auto-place remaining chip
      if (currentMap.containsKey(scenarioKey)) {
        currentMap.remove(scenarioKey);
      } else {
        final used = currentMap.values.toSet();
        final remaining = ex.wordChips.where((c) => !used.contains(c)).toList();
        if (remaining.length == 1) {
          currentMap[scenarioKey] = remaining.first;
        }
      }
      caseAssignments.value = currentMap;
      return;
    }

    // Ensure 1-to-1 pairing: remove `chosen` from the other scenario if placed there.
    currentMap.removeWhere((_, v) => v == chosen);
    currentMap[scenarioKey] = chosen;
    activeChip.value = null;
    caseAssignments.value = currentMap;
  }

  // ── Mode 2: Clause Skeleton ───────────────────────────────────────────────

  void tapAvailableChunk(int shuffledIndex) {
    if (hasChecked.value && isCorrect.value) return;
    if (hasChecked.value && !isCorrect.value) _clearWrongCheck();
    final current = List<int>.from(assembledChunkIndices.value);
    if (!current.contains(shuffledIndex)) {
      current.add(shuffledIndex);
      assembledChunkIndices.value = current;
    }
  }

  void removeAssembledChunkAt(int trayPosition) {
    if (hasChecked.value && isCorrect.value) return;
    if (hasChecked.value && !isCorrect.value) _clearWrongCheck();
    final current = List<int>.from(assembledChunkIndices.value);
    if (trayPosition >= 0 && trayPosition < current.length) {
      current.removeAt(trayPosition);
      assembledChunkIndices.value = current;
    }
  }

  // ── Mode 3: Logic Radar ───────────────────────────────────────────────────

  /// Returns `true` if the tapped token is the flawed word, `false` otherwise.
  bool tapRadarToken(int index) {
    final ex = currentExercise;
    if (ex is! LogicRadarExercise) return false;
    if (flawSpotted.value || index < 0 || index >= ex.tokens.length) {
      return flawSpotted.value;
    }

    tappedTokenIndex.value = index;
    final token = ex.tokens[index];
    if (token.isFlawed) {
      flawSpotted.value = true;
      wrongTokenNudge.value = false;
      feedbackMessage.value = null;
      return true;
    }

    wrongTokenNudge.value = true;
    feedbackMessage.value =
        '"${token.text}" fits the sentence logically — tap the word that contradicts the meaning.';
    return false;
  }

  void selectRepairOption(String repair) {
    if (hasChecked.value && isCorrect.value) return;
    if (hasChecked.value && !isCorrect.value) _clearWrongCheck();
    selectedRepair.value = repair;
  }

  // ── Check & Retry / Next ──────────────────────────────────────────────────

  /// Evaluates the current exercise and returns whether it passed.
  bool checkAnswer() {
    final ex = currentExercise;
    if (ex == null || !canCheckCurrent) return false;

    switch (ex) {
      case CasePairingExercise c:
        final passed =
            caseAssignments.value['A'] == c.correctMapping['A'] &&
            caseAssignments.value['B'] == c.correctMapping['B'];
        hasChecked.value = true;
        isCorrect.value = passed;
        feedbackMessage.value = passed ? c.feedbackCorrect : c.feedbackWrong;
        return passed;

      case ClauseSkeletonExercise s:
        final built = assembledChunkIndices.value
            .map((i) => shuffledChunks.value[i])
            .toList();
        var passed = built.length == s.orderedChunks.length;
        if (passed) {
          for (var i = 0; i < built.length; i++) {
            if (built[i] != s.orderedChunks[i]) {
              passed = false;
              break;
            }
          }
        }
        hasChecked.value = true;
        isCorrect.value = passed;
        feedbackMessage.value = passed
            ? (s.explanation.isNotEmpty
                  ? s.explanation
                  : 'Nice! The sentence reads smoothly.')
            : 'Check "${s.anchorConnector}" — put the parts in a clear, natural order.';
        return passed;

      case LogicRadarExercise r:
        final chosen = selectedRepair.value ?? '';
        final passed = chosen == r.correctRepair;
        final optIdx = r.repairOptions.indexOf(chosen);
        final customFeedback =
            (optIdx >= 0 && optIdx < r.feedbackPerOption.length)
            ? r.feedbackPerOption[optIdx]
            : (passed
                  ? 'Right! "${r.correctRepair}" fits the meaning here.'
                  : 'Read the full sentence again — "${r.correctRepair}" fits better.');
        hasChecked.value = true;
        isCorrect.value = passed;
        feedbackMessage.value = customFeedback;
        return passed;
    }
  }

  void retryCurrentExercise() {
    _clearWrongCheck();
    final ex = currentExercise;
    if (ex is CasePairingExercise) {
      caseAssignments.value = {};
      activeChip.value = null;
    } else if (ex is ClauseSkeletonExercise) {
      assembledChunkIndices.value = const [];
    } else if (ex is LogicRadarExercise) {
      selectedRepair.value = null;
    }
  }

  void nextExercise() {
    if (currentIndex.value < exercises.value.length - 1) {
      currentIndex.value = currentIndex.value + 1;
      _prepareExerciseState();
    }
  }

  void _clearWrongCheck() {
    hasChecked.value = false;
    isCorrect.value = false;
    feedbackMessage.value = null;
  }

  void _prepareExerciseState() {
    showHint.value = false;
    hasChecked.value = false;
    isCorrect.value = false;
    feedbackMessage.value = null;
    activeChip.value = null;
    caseAssignments.value = {};
    assembledChunkIndices.value = const [];
    tappedTokenIndex.value = null;
    flawSpotted.value = false;
    selectedRepair.value = null;
    wrongTokenNudge.value = false;

    final ex = currentExercise;
    if (ex is ClauseSkeletonExercise) {
      final list = List<String>.from(ex.orderedChunks);
      if (list.length > 1) {
        final rand = math.Random(ex.word.hashCode ^ currentIndex.value);
        list.shuffle(rand);
        // Guarantee chunks do not start already solved.
        var identical = true;
        for (var i = 0; i < list.length; i++) {
          if (list[i] != ex.orderedChunks[i]) {
            identical = false;
            break;
          }
        }
        if (identical) {
          final first = list.removeAt(0);
          list.add(first);
        }
      }
      shuffledChunks.value = list;
    } else {
      shuffledChunks.value = const [];
    }
  }

  void dispose() {
    isLoading.dispose();
    errorMessage.dispose();
    exercises.dispose();
    currentIndex.dispose();
    showHint.dispose();
    reviewWords.dispose();
    hasChecked.dispose();
    isCorrect.dispose();
    feedbackMessage.dispose();
    activeChip.dispose();
    caseAssignments.dispose();
    shuffledChunks.dispose();
    assembledChunkIndices.dispose();
    tappedTokenIndex.dispose();
    flawSpotted.dispose();
    selectedRepair.dispose();
    wrongTokenNudge.dispose();
  }
}
