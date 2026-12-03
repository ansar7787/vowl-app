import 'package:flutter/services.dart';
import 'package:vowl/features/vocabulary/data/services/vocabulary_phase_curriculum_loader.dart';
import 'package:vowl/features/vocabulary/synonym_search/data/datasources/synonym_weak_words_store.dart';
import 'package:vowl/features/vocabulary/synonym_search/presentation/models/synonym_phase_models.dart';

/// Isolated local data source for Synonym Search Learn & Practice JSON curricula.
///
/// Decouples asset path resolution, raw string loading, and JSON deserialization
/// strictly from presentation screens and widgets.
class SynonymPhaseLocalDataSource {
  final AssetBundle _bundle;

  SynonymPhaseLocalDataSource({AssetBundle? bundle})
    : _bundle = bundle ?? rootBundle;

  /// Computes the 10-level batch filename prefix (e.g. `1_10`, `11_20`).
  static String batchSuffixForLevel(int level) {
    final range = VocabularyPhaseCurriculumLoader.batchRange(level);
    return '${range.start}_${range.end}';
  }

  static String learnAssetPath(int level) =>
      VocabularyPhaseCurriculumLoader.batchAssetPath(
        gameType: 'synonymSearch',
        phase: 'learn',
        level: level,
      );

  static String practiceAssetPath(int level) =>
      VocabularyPhaseCurriculumLoader.batchAssetPath(
        gameType: 'synonymSearch',
        phase: 'practice',
        level: level,
      );

  /// Loads and parses Learn Phase pairs for [level].
  Future<List<SynonymLearnItem>> loadLearnItems(int level) async {
    final safeLevel = VocabularyPhaseCurriculumLoader.clampLevel(level);
    final decoded = await VocabularyPhaseCurriculumLoader.loadBatchMap(
      gameType: 'synonymSearch',
      phase: 'learn',
      level: safeLevel,
      bundle: _bundle,
    );
    final batch = SynonymLearnBatch.fromJson(decoded);
    final items = batch.itemsForLevel(safeLevel);
    return items.isNotEmpty ? items : [SynonymLearnItem.fallback(level)];
  }

  /// Loads, parses, and interleaves Practice Phase drills for [level].
  Future<List<SynonymPracticeExercise>> loadPracticeExercises(int level) async {
    final safeLevel = VocabularyPhaseCurriculumLoader.clampLevel(level);
    final decoded = await VocabularyPhaseCurriculumLoader.loadBatchMap(
      gameType: 'synonymSearch',
      phase: 'practice',
      level: safeLevel,
      bundle: _bundle,
    );
    final batch = SynonymPracticeBatch.fromJson(decoded);
    return batch.buildInterleavedExercisesForLevel(safeLevel);
  }

  /// Loads Practice drills for [level], appends due weak-word contrast reviews,
  /// and builds a lookup map of Learn items covering both [level] and prior levels.
  Future<
    ({
      List<SynonymPracticeExercise> exercises,
      Map<String, int> reviewLevels,
      Map<String, SynonymLearnItem> learnLookup,
    })
  >
  loadPracticeWithWeakReviews(int level) async {
    final exercises = await loadPracticeExercises(level);
    final combined = List<SynonymPracticeExercise>.from(exercises);
    final reviewLevels = <String, int>{};
    final weakPairs = await SynonymWeakWordsStore.loadDueWeakPairs(
      excludeLevel: level,
      limit: 1,
    );
    for (final weak in weakPairs) {
      try {
        final prior = await loadPracticeExercises(weak.level);
        final match = prior.where(
          (ex) =>
              ex.type == SynonymPracticeExerciseType.contrastSwap &&
              ex.baseWord.toLowerCase() == weak.baseWord.toLowerCase() &&
              ex.targetSynonym.toLowerCase() == weak.synonym.toLowerCase(),
        );
        if (match.isNotEmpty) {
          combined.add(match.first);
          reviewLevels[match.first.parentId] = weak.level;
        }
      } catch (_) {}
    }

    final learnLookup = <String, SynonymLearnItem>{};
    for (final lvl in {level, ...reviewLevels.values}) {
      try {
        for (final item in await loadLearnItems(lvl)) {
          learnLookup['${item.baseWord.trim().toLowerCase()}__${item.synonym.trim().toLowerCase()}'] =
              item;
        }
      } catch (_) {}
    }

    return (
      exercises: combined,
      reviewLevels: reviewLevels,
      learnLookup: learnLookup,
    );
  }
}
