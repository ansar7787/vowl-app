import 'package:flutter/services.dart';
import 'package:vowl/core/data/models/phased_quest_model.dart';
import 'package:vowl/core/data/services/phase_curriculum_loader.dart';

export 'package:vowl/core/data/services/phase_curriculum_loader.dart'
    show EmptyLevelPolicy;

/// Shared batched-JSON curriculum loader for all 12 Vocabulary games.
///
/// Delegates to [PhaseCurriculumLoader] with `category: 'vocabulary'` so all
/// phased categories share one caching, clamping, and filtering implementation.
class VocabularyPhaseCurriculumLoader {
  VocabularyPhaseCurriculumLoader._();

  /// Clamps [level] so invalid non-positive values resolve safely to `1`.
  static int clampLevel(int level) => PhaseCurriculumLoader.clampLevel(level);

  /// Resolves the inclusive 10-level batch range (`1..10`, `11..20`, ...).
  static ({int start, int end}) batchRange(int level) =>
      PhaseCurriculumLoader.batchRange(level);

  /// Resolves `assets/curriculum/vocabulary/${gameType}_${phase}_${start}_$end.json`.
  static String batchAssetPath({
    required String gameType,
    required String phase,
    required int level,
  }) => PhaseCurriculumLoader.batchAssetPath(
    category: 'vocabulary',
    gameType: gameType,
    phase: phase,
    level: level,
  );

  /// Clears the decoded batch LRU cache (primarily for tests/hot-reload).
  static void clearCache() => PhaseCurriculumLoader.clearCache();

  /// Loads and decodes a batch JSON map for [gameType], [phase], and [level],
  /// or for a caller-supplied [assetPath].
  static Future<Map<String, dynamic>> loadBatchMap({
    required String gameType,
    required String phase,
    required int level,
    String? assetPath,
    AssetBundle? bundle,
    Future<String> Function(String path)? assetLoader,
    Object? cacheScope,
    bool useIsolate = false,
    bool useCache = true,
  }) => PhaseCurriculumLoader.loadBatchMap(
    category: 'vocabulary',
    gameType: gameType,
    phase: phase,
    level: level,
    assetPath: assetPath,
    bundle: bundle,
    assetLoader: assetLoader,
    cacheScope: cacheScope,
    useIsolate: useIsolate,
    useCache: useCache,
  );

  /// Resolves a level-filtered quest list according to [policy].
  static List<T> applyEmptyPolicy<T>({
    required List<T> matched,
    required List<T> allInBatch,
    required EmptyLevelPolicy policy,
    int firstN = 3,
    List<T> Function()? customFallback,
    String? emptyErrorMessage,
  }) => PhaseCurriculumLoader.applyEmptyPolicy<T>(
    matched: matched,
    allInBatch: allInBatch,
    policy: policy,
    firstN: firstN,
    customFallback: customFallback,
    emptyErrorMessage: emptyErrorMessage,
  );

  /// Extracts safe integer level from a raw quest JSON map using `(q['level'] as num?)?.toInt()`.
  static int extractQuestLevel(
    Map<String, dynamic> questJson, {
    required int fallbackLevel,
  }) => PhaseCurriculumLoader.extractQuestLevel(
    questJson,
    fallbackLevel: fallbackLevel,
  );

  /// Loads raw JSON quest maps from [gameType] / [phase] for [level].
  static Future<List<Map<String, dynamic>>> loadRawLevelQuests({
    required String gameType,
    required String phase,
    required int level,
    int? missingLevelDefault,
    EmptyLevelPolicy policy = EmptyLevelPolicy.returnEmpty,
    int firstN = 3,
    List<Map<String, dynamic>> Function()? customFallback,
    String? emptyErrorMessage,
    AssetBundle? bundle,
    Future<String> Function(String path)? assetLoader,
    Object? cacheScope,
    bool useIsolate = false,
    bool useCache = true,
  }) => PhaseCurriculumLoader.loadRawLevelQuests(
    category: 'vocabulary',
    gameType: gameType,
    phase: phase,
    level: level,
    missingLevelDefault: missingLevelDefault,
    policy: policy,
    firstN: firstN,
    customFallback: customFallback,
    emptyErrorMessage: emptyErrorMessage,
    bundle: bundle,
    assetLoader: assetLoader,
    cacheScope: cacheScope,
    useIsolate: useIsolate,
    useCache: useCache,
  );

  /// Loads [PhasedQuest] entries from [PhasedQuestBatch] for games using
  /// the unified `PhasedQuest` schema (e.g. `flashcards`, `wordFormation`).
  static Future<List<PhasedQuest>> loadPhasedQuests({
    required String gameType,
    required String phase,
    required int level,
    EmptyLevelPolicy policy = EmptyLevelPolicy.fallbackToAllInBatch,
    List<PhasedQuest> Function()? customFallback,
    AssetBundle? bundle,
    Future<String> Function(String path)? assetLoader,
    Object? cacheScope,
    bool useCache = true,
  }) => PhaseCurriculumLoader.loadPhasedQuests(
    category: 'vocabulary',
    gameType: gameType,
    phase: phase,
    level: level,
    policy: policy,
    customFallback: customFallback,
    bundle: bundle,
    assetLoader: assetLoader,
    cacheScope: cacheScope,
    useCache: useCache,
  );
}
