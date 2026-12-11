import 'dart:collection';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vowl/core/data/models/phased_quest_model.dart';

/// Explicit policy defining how [PhaseCurriculumLoader] handles
/// a batch JSON that contains zero quests matching the requested `level`.
enum EmptyLevelPolicy {
  /// Throws a [StateError] when zero quests match the requested level.
  throwError,

  /// Returns an empty list (`[]`).
  returnEmpty,

  /// Falls back to returning all quests parsed from the 10-level batch.
  fallbackToAllInBatch,

  /// Falls back to returning the first `N` quests parsed from the batch.
  fallbackToFirstN,

  /// Invokes the caller-supplied fallback builder.
  customFallback,
}

Map<String, dynamic> _decodePhaseJsonMapIsolate(String rawJson) {
  final decoded = jsonDecode(rawJson);
  if (decoded is Map<String, dynamic>) {
    return decoded;
  }
  if (decoded is Map) {
    return Map<String, dynamic>.from(decoded);
  }
  throw const FormatException('Curriculum root must be a JSON object.');
}

/// Shared batched-JSON curriculum loader across 3-phase categories
/// (`vocabulary`, `elite_mastery`, and future phased categories).
///
/// Centralizes level clamping (`level < 1 ? 1 : level`), 10-level batch path
/// resolution, bounded LRU batch caching keyed by `(bundle, assetPath)` to
/// avoid cross-test bundle leakage, safe numeric `level` coercion, optional
/// isolate decoding, and explicit [EmptyLevelPolicy] handling.
class PhaseCurriculumLoader {
  PhaseCurriculumLoader._();

  static const int _maxCacheEntries = 5;
  static final LinkedHashMap<String, Map<String, dynamic>> _batchCache =
      LinkedHashMap<String, Map<String, dynamic>>();

  /// Clamps [level] so invalid non-positive values resolve safely to `1`.
  static int clampLevel(int level) => level < 1 ? 1 : level;

  /// Resolves the inclusive 10-level batch range (`1..10`, `11..20`, ...).
  static ({int start, int end}) batchRange(int level) {
    final safe = clampLevel(level);
    final start = ((safe - 1) ~/ 10) * 10 + 1;
    return (start: start, end: start + 9);
  }

  /// Resolves `assets/curriculum/$category/${gameType}_${phase}_${start}_$end.json`.
  static String batchAssetPath({
    String category = 'vocabulary',
    required String gameType,
    required String phase,
    required int level,
  }) {
    final range = batchRange(level);
    return 'assets/curriculum/$category/${gameType}_${phase}_${range.start}_${range.end}.json';
  }

  /// Clears the decoded batch LRU cache (primarily for tests/hot-reload).
  static void clearCache() => _batchCache.clear();

  /// Loads and decodes a batch JSON map for [category], [gameType], [phase],
  /// and [level], or for a caller-supplied [assetPath].
  ///
  /// When [bundle] is passed, caching is isolated by `(identityHashCode(bundle), path)`.
  /// Custom [assetLoader] callbacks bypass the shared cache unless [cacheScope]
  /// is explicitly provided, ensuring injected test loaders are never shadowed.
  static Future<Map<String, dynamic>> loadBatchMap({
    String category = 'vocabulary',
    required String gameType,
    required String phase,
    required int level,
    String? assetPath,
    AssetBundle? bundle,
    Future<String> Function(String path)? assetLoader,
    Object? cacheScope,
    bool useIsolate = false,
    bool useCache = true,
  }) async {
    final path =
        assetPath ??
        batchAssetPath(
          category: category,
          gameType: gameType,
          phase: phase,
          level: level,
        );
    final effectiveScope =
        cacheScope ?? (assetLoader == null ? (bundle ?? rootBundle) : null);
    final cacheKey = effectiveScope != null
        ? '${identityHashCode(effectiveScope)}|$path'
        : null;

    if (useCache && cacheKey != null && _batchCache.containsKey(cacheKey)) {
      final cached = _batchCache.remove(cacheKey)!;
      _batchCache[cacheKey] = cached;
      return cached;
    }

    final raw = assetLoader != null
        ? await assetLoader(path)
        : await (bundle ?? rootBundle).loadString(path);
    if (raw.trim().isEmpty) {
      throw FormatException('Empty curriculum file at $path');
    }

    final decoded = useIsolate
        ? await compute(_decodePhaseJsonMapIsolate, raw)
        : _decodePhaseJsonMapIsolate(raw);

    if (useCache && cacheKey != null) {
      _batchCache.remove(cacheKey);
      _batchCache[cacheKey] = decoded;
      while (_batchCache.length > _maxCacheEntries) {
        _batchCache.remove(_batchCache.keys.first);
      }
    }
    return decoded;
  }

  /// Resolves a level-filtered quest list according to [policy].
  static List<T> applyEmptyPolicy<T>({
    required List<T> matched,
    required List<T> allInBatch,
    required EmptyLevelPolicy policy,
    int firstN = 3,
    List<T> Function()? customFallback,
    String? emptyErrorMessage,
  }) {
    if (matched.isNotEmpty) return matched;
    switch (policy) {
      case EmptyLevelPolicy.throwError:
        throw StateError(
          emptyErrorMessage ?? 'No curriculum entries found for level.',
        );
      case EmptyLevelPolicy.returnEmpty:
        return <T>[];
      case EmptyLevelPolicy.fallbackToAllInBatch:
        return allInBatch;
      case EmptyLevelPolicy.fallbackToFirstN:
        return allInBatch.take(firstN).toList();
      case EmptyLevelPolicy.customFallback:
        return customFallback != null ? customFallback() : <T>[];
    }
  }

  /// Extracts safe integer level from a raw quest JSON map using `level` first,
  /// then `_L<n>_` ID notation, then [fallbackLevel].
  static int extractQuestLevel(
    Map<String, dynamic> questJson, {
    required int fallbackLevel,
  }) {
    final raw = questJson['level'];
    if (raw is num) return raw.toInt();
    if (raw is String) {
      final parsed = int.tryParse(raw.trim());
      if (parsed != null) return parsed;
    }
    final id = questJson['id']?.toString() ?? '';
    final idMatch = RegExp(r'_l(\d+)_', caseSensitive: false).firstMatch(id);
    if (idMatch != null) {
      return int.tryParse(idMatch.group(1)!) ?? fallbackLevel;
    }
    return fallbackLevel;
  }

  /// Loads raw JSON quest maps from [category] / [gameType] / [phase] for
  /// [level], filtering by [extractQuestLevel] and applying [policy] when empty.
  static Future<List<Map<String, dynamic>>> loadRawLevelQuests({
    String category = 'vocabulary',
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
  }) async {
    final safeLevel = clampLevel(level);
    final decoded = await loadBatchMap(
      category: category,
      gameType: gameType,
      phase: phase,
      level: safeLevel,
      bundle: bundle,
      assetLoader: assetLoader,
      cacheScope: cacheScope,
      useIsolate: useIsolate,
      useCache: useCache,
    );
    final rawList = decoded['quests'] as List<dynamic>? ?? const [];
    final all = <Map<String, dynamic>>[];
    final matched = <Map<String, dynamic>>[];
    final defaultLevel = missingLevelDefault ?? safeLevel;

    for (final entry in rawList) {
      if (entry is Map) {
        final q = entry is Map<String, dynamic>
            ? entry
            : Map<String, dynamic>.from(entry);
        all.add(q);
        final qLevel = extractQuestLevel(q, fallbackLevel: defaultLevel);
        if (qLevel == safeLevel) {
          matched.add(q);
        }
      }
    }

    return applyEmptyPolicy<Map<String, dynamic>>(
      matched: matched,
      allInBatch: all,
      policy: policy,
      firstN: firstN,
      customFallback: customFallback,
      emptyErrorMessage:
          emptyErrorMessage ??
          'No $phase quests found for $gameType level $safeLevel.',
    );
  }

  /// Loads [PhasedQuest] entries from [PhasedQuestBatch] for games using
  /// the unified `PhasedQuest` schema.
  static Future<List<PhasedQuest>> loadPhasedQuests({
    String category = 'vocabulary',
    required String gameType,
    required String phase,
    required int level,
    EmptyLevelPolicy policy = EmptyLevelPolicy.fallbackToAllInBatch,
    List<PhasedQuest> Function()? customFallback,
    AssetBundle? bundle,
    Future<String> Function(String path)? assetLoader,
    Object? cacheScope,
    bool useCache = true,
  }) async {
    final safeLevel = clampLevel(level);
    final decoded = await loadBatchMap(
      category: category,
      gameType: gameType,
      phase: phase,
      level: safeLevel,
      bundle: bundle,
      assetLoader: assetLoader,
      cacheScope: cacheScope,
      useCache: useCache,
    );
    final batch = PhasedQuestBatch.fromJson(decoded);
    final matched = batch.quests.where((q) => q.level == safeLevel).toList();
    return applyEmptyPolicy<PhasedQuest>(
      matched: matched,
      allInBatch: batch.quests,
      policy: policy,
      customFallback: customFallback,
    );
  }
}
