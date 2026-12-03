import 'package:vowl/features/vocabulary/academic_word/academic_word_constants.dart';
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_models.dart';
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_parser.dart';
import 'package:vowl/features/vocabulary/data/services/vocabulary_phase_curriculum_loader.dart';

/// Signature for reading a JSON asset string by path (injectable for tests).
typedef AcademicAssetLoader = Future<String> Function(String path);

/// Abstraction separating Academic Word Learn & Practice data loading from UI controllers.
abstract class AcademicWordRepository {
  Future<List<AcademicLearnItem>> loadLearnItems(int level);

  Future<List<AcademicPracticeExercise>> loadPracticeExercises(int level);

  Future<AcademicLearnItem?> findLearnItem(int level, String word) async =>
      null;

  Future<AcademicPracticeExercise?> findPracticeExercise(
    int level,
    String word,
  ) async => null;
}

/// Asset-backed repository loading batched CEFR-tagged Academic Word JSON files.
class AssetAcademicWordRepository implements AcademicWordRepository {
  final AcademicAssetLoader? _customAssetLoader;

  AssetAcademicWordRepository({AcademicAssetLoader? assetLoader})
    : _customAssetLoader = assetLoader;

  @override
  Future<List<AcademicLearnItem>> loadLearnItems(int level) async {
    final safeLevel = VocabularyPhaseCurriculumLoader.clampLevel(level);
    final decoded = await VocabularyPhaseCurriculumLoader.loadBatchMap(
      gameType: AcademicWordConstants.gameType,
      phase: 'learn',
      level: safeLevel,
      assetPath: AcademicWordConstants.learnAssetPath(safeLevel),
      assetLoader: _customAssetLoader,
      cacheScope: _customAssetLoader != null ? this : null,
    );
    return AcademicWordPhaseParser.parseLearnBatch(decoded, safeLevel);
  }

  @override
  Future<List<AcademicPracticeExercise>> loadPracticeExercises(
    int level,
  ) async {
    final safeLevel = VocabularyPhaseCurriculumLoader.clampLevel(level);
    final decoded = await VocabularyPhaseCurriculumLoader.loadBatchMap(
      gameType: AcademicWordConstants.gameType,
      phase: 'practice',
      level: safeLevel,
      assetPath: AcademicWordConstants.practiceAssetPath(safeLevel),
      assetLoader: _customAssetLoader,
      cacheScope: _customAssetLoader != null ? this : null,
    );
    return AcademicWordPhaseParser.parsePracticeBatch(decoded, safeLevel);
  }

  @override
  Future<AcademicLearnItem?> findLearnItem(int level, String word) async {
    try {
      final items = await loadLearnItems(level);
      final target = word.trim().toLowerCase();
      for (final item in items) {
        if (item.word.trim().toLowerCase() == target) return item;
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<AcademicPracticeExercise?> findPracticeExercise(
    int level,
    String word,
  ) async {
    try {
      final list = await loadPracticeExercises(level);
      final target = word.trim().toLowerCase();
      for (final ex in list) {
        if (ex.word.trim().toLowerCase() == target) return ex;
      }
    } catch (_) {}
    return null;
  }
}
