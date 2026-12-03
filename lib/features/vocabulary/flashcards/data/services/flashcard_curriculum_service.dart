import 'package:flutter/services.dart';
import 'package:vowl/core/data/models/phased_quest_model.dart';
import 'package:vowl/features/vocabulary/data/services/vocabulary_phase_curriculum_loader.dart';
import '../../presentation/pages/flashcards_learn_fallback_data.dart';

/// Data service dedicated to resolving, parsing, and caching Flashcard curriculum
/// quests for both Learn and Practice phases.
///
/// Ensures the Presentation Layer (UI screens) remains 100% decoupled from
/// asset bundle I/O, file paths, and JSON serialization.
class FlashcardCurriculumService {
  static final FlashcardCurriculumService _instance =
      FlashcardCurriculumService._internal();

  factory FlashcardCurriculumService({AssetBundle? bundle}) {
    if (bundle != null) {
      return FlashcardCurriculumService._internal(bundle: bundle);
    }
    return _instance;
  }

  FlashcardCurriculumService._internal({AssetBundle? bundle})
    : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;

  // In-memory cache to eliminate redundant disk reads when switching screens
  final Map<String, List<PhasedQuest>> _cache = {};

  /// Loads curriculum quests for the Learn phase.
  Future<List<PhasedQuest>> getLearnQuests(int level) async {
    final safeLevel = VocabularyPhaseCurriculumLoader.clampLevel(level);
    final range = VocabularyPhaseCurriculumLoader.batchRange(safeLevel);
    final cacheKey = 'learn_${range.start}_${range.end}_level_$safeLevel';

    if (_cache.containsKey(cacheKey)) {
      return _cache[cacheKey]!;
    }

    try {
      final result = await VocabularyPhaseCurriculumLoader.loadPhasedQuests(
        gameType: 'flashcards',
        phase: 'learn',
        level: safeLevel,
        policy: EmptyLevelPolicy.fallbackToAllInBatch,
        bundle: _bundle,
      );
      if (result.isEmpty) {
        return getFlashcardLearnFallbackQuests(level);
      }
      _cache[cacheKey] = result;
      return result;
    } catch (_) {
      return getFlashcardLearnFallbackQuests(level);
    }
  }

  /// Loads curriculum quests for the Practice phase.
  Future<List<PhasedQuest>> getPracticeQuests(int level) async {
    final safeLevel = VocabularyPhaseCurriculumLoader.clampLevel(level);
    final range = VocabularyPhaseCurriculumLoader.batchRange(safeLevel);
    final cacheKey = 'practice_${range.start}_${range.end}_level_$safeLevel';

    if (_cache.containsKey(cacheKey)) {
      return _cache[cacheKey]!;
    }

    try {
      final result = await VocabularyPhaseCurriculumLoader.loadPhasedQuests(
        gameType: 'flashcards',
        phase: 'practice',
        level: safeLevel,
        policy: EmptyLevelPolicy.fallbackToAllInBatch,
        bundle: _bundle,
      );
      if (result.isEmpty) {
        return getFlashcardPracticeFallbackQuests(level);
      }
      _cache[cacheKey] = result;
      return result;
    } catch (_) {
      return getFlashcardPracticeFallbackQuests(level);
    }
  }

  /// Clears the in-memory curriculum cache (useful for tests or hot reloads).
  void clearCache() {
    _cache.clear();
    VocabularyPhaseCurriculumLoader.clearCache();
  }
}
