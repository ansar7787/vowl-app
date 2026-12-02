import 'package:flutter/foundation.dart';
import 'package:vowl/features/vocabulary/academic_word/data/academic_word_progress_store.dart';
import 'package:vowl/features/vocabulary/academic_word/data/academic_word_repository.dart';
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_models.dart';

typedef AcademicLearnLoader =
    Future<List<AcademicLearnItem>> Function(int level);

/// Controller managing Learn phase state via granular [ValueNotifier]s.
class AcademicWordLearnController {
  final AcademicWordRepository _repository;
  final AcademicLearnLoader? _loader;

  final ValueNotifier<bool> isLoading = ValueNotifier(true);
  final ValueNotifier<String?> errorMessage = ValueNotifier(null);
  final ValueNotifier<List<AcademicLearnItem>> items = ValueNotifier(const []);
  final ValueNotifier<int> currentIndex = ValueNotifier(0);

  /// Active Logic Strip slot (`0` = subject, `1` = action, `2` = target).
  final ValueNotifier<int> activeStripSlot = ValueNotifier(1);

  /// Active Precision Lens tab (`0` = In Real Writing, `1` = Don't Confuse With).
  final ValueNotifier<int> activeLensTab = ValueNotifier(0);

  /// Currently speaking syllable index (`null` when idle).
  final ValueNotifier<int?> speakingSyllable = ValueNotifier(null);

  /// Selected answer index on the 1-tap Lookalike Micro-Check (`null` if unanswered).
  final ValueNotifier<int?> quickCheckSelected = ValueNotifier(null);

  /// Tracks which words have been explored (visited or check answered).
  final ValueNotifier<Set<int>> exploredIndices = ValueNotifier({0});

  /// Masks the target word in Logic Strip so learners can self-test recall.
  final ValueNotifier<bool> hideWordForRecall = ValueNotifier(false);

  AcademicWordLearnController({
    AcademicWordRepository? repository,
    AcademicLearnLoader? loader,
  }) : _repository = repository ?? AssetAcademicWordRepository(),
       _loader = loader;

  AcademicLearnItem? get currentItem {
    final list = items.value;
    final idx = currentIndex.value;
    if (idx < 0 || idx >= list.length) return null;
    return list[idx];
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
          : await _repository.loadLearnItems(level);
      if (loaded.isEmpty) {
        errorMessage.value = 'No study words found for level $level yet.';
      } else {
        final merged = List<AcademicLearnItem>.from(loaded);
        if (_loader == null && progressStore != null) {
          final dueList = progressStore
              .dueWeakWords()
              .where((w) => w.level != level)
              .toList();
          for (final due in dueList) {
            final alreadyHere = merged.any(
              (item) =>
                  item.word.trim().toLowerCase() ==
                  due.word.trim().toLowerCase(),
            );
            if (!alreadyHere) {
              final reviewItem = await _repository.findLearnItem(
                due.level,
                due.word,
              );
              if (reviewItem != null) {
                merged.insert(0, reviewItem.asReviewTarget());
                break;
              }
            }
          }
        }
        items.value = merged;
        currentIndex.value = 0;
        exploredIndices.value = {0};
        _resetWordLocalState();
      }
    } catch (_) {
      errorMessage.value =
          'Could not load the study deck right now. Please try again.';
    } finally {
      isLoading.value = false;
    }
  }

  void selectStripSlot(int slot) {
    activeStripSlot.value = slot.clamp(0, 2);
  }

  void selectLensTab(int tab) {
    activeLensTab.value = tab.clamp(0, 1);
  }

  void setSpeakingSyllable(int? index) {
    speakingSyllable.value = index;
  }

  void submitQuickCheck(int optionIndex) {
    quickCheckSelected.value = optionIndex;
  }

  void toggleHideWordForRecall() {
    hideWordForRecall.value = !hideWordForRecall.value;
  }

  void nextWord() {
    if (currentIndex.value < items.value.length - 1) {
      final next = currentIndex.value + 1;
      currentIndex.value = next;
      exploredIndices.value = {...exploredIndices.value, next};
      _resetWordLocalState();
    }
  }

  void previousWord() {
    if (currentIndex.value > 0) {
      currentIndex.value = currentIndex.value - 1;
      _resetWordLocalState();
    }
  }

  void _resetWordLocalState() {
    activeStripSlot.value = 1;
    activeLensTab.value = 0;
    speakingSyllable.value = null;
    quickCheckSelected.value = null;
    hideWordForRecall.value = false;
  }

  void dispose() {
    isLoading.dispose();
    errorMessage.dispose();
    items.dispose();
    currentIndex.dispose();
    activeStripSlot.dispose();
    activeLensTab.dispose();
    speakingSyllable.dispose();
    quickCheckSelected.dispose();
    exploredIndices.dispose();
    hideWordForRecall.dispose();
  }
}
