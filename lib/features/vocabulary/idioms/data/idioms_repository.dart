import 'package:flutter/services.dart';
import 'package:vowl/features/vocabulary/data/services/vocabulary_phase_curriculum_loader.dart';
import 'package:vowl/features/vocabulary/idioms/data/idioms_phase_models.dart';

/// Signature for loading a JSON string from an asset path (injectable for tests).
typedef IdiomAssetLoader = Future<String> Function(String path);

/// Abstraction separating Idioms Learn & Practice data loading from presentation logic.
abstract class IdiomsRepository {
  Future<List<IdiomLearnItem>> loadLearnItems(int level);
  Future<List<IdiomPracticeDrill>> loadPracticeDrills(int level);
}

/// Asset-backed repository loading batched CEFR-tagged Idioms curriculum JSONs.
class AssetIdiomsRepository implements IdiomsRepository {
  final IdiomAssetLoader _assetLoader;

  AssetIdiomsRepository({IdiomAssetLoader? assetLoader})
    : _assetLoader = assetLoader ?? rootBundle.loadString;

  static String batchPath({required String phase, required int level}) =>
      VocabularyPhaseCurriculumLoader.batchAssetPath(
        gameType: 'idioms',
        phase: phase,
        level: level,
      );

  @override
  Future<List<IdiomLearnItem>> loadLearnItems(int level) async {
    final jsonStr = await _assetLoader(batchPath(phase: 'learn', level: level));
    return parseIdiomsLearnBatch(jsonStr, level);
  }

  @override
  Future<List<IdiomPracticeDrill>> loadPracticeDrills(int level) async {
    final jsonStr = await _assetLoader(
      batchPath(phase: 'practice', level: level),
    );
    return parseIdiomsPracticeBatch(jsonStr, level);
  }
}
