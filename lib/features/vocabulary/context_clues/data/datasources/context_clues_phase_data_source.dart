import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:vowl/features/vocabulary/context_clues/data/models/context_clues_learn_item.dart';
import 'package:vowl/features/vocabulary/context_clues/data/models/context_clues_practice_item.dart';
import 'package:vowl/features/vocabulary/data/services/vocabulary_phase_curriculum_loader.dart';

/// Exception thrown when Context Clues curriculum assets cannot be loaded or parsed.
class ContextCluesDataException implements Exception {
  final String message;

  const ContextCluesDataException(this.message);

  @override
  String toString() => 'ContextCluesDataException: $message';
}

/// Contract for loading Context Clues Learn and Practice curriculum data.
abstract class ContextCluesPhaseDataSource {
  Future<List<ContextCluesLearnItem>> loadLearnItems(
    int level, {
    AssetBundle? bundle,
  });

  Future<List<ContextCluesPracticeItem>> loadPracticeItems(
    int level, {
    AssetBundle? bundle,
  });

  /// Optional spaced-review lookup returning an earlier missed Practice item.
  Future<ContextCluesPracticeItem?> findPracticeReviewItem(
    int level, {
    required Set<String> weakWords,
    required Set<String> excludeIds,
    AssetBundle? bundle,
  });
}

/// Asset-backed curriculum loader for Context Clues Learn and Practice phases.
class AssetContextCluesPhaseDataSource implements ContextCluesPhaseDataSource {
  const AssetContextCluesPhaseDataSource();

  static String batchPath(String phase, int level) =>
      VocabularyPhaseCurriculumLoader.batchAssetPath(
        gameType: 'contextClues',
        phase: phase,
        level: level,
      );

  static List<ContextCluesLearnItem> _parseLearnMap(
    Map<String, dynamic> map,
    int targetLevel,
  ) {
    final rawQuests = map['quests'] as List<dynamic>? ?? const [];
    return rawQuests
        .whereType<Map<String, dynamic>>()
        .map(ContextCluesLearnItem.fromJson)
        .where((item) => item.level == targetLevel && item.word.isNotEmpty)
        .toList();
  }

  /// Parses raw Learn JSON batch string into level-matched items.
  static List<ContextCluesLearnItem> parseLearnBatch(
    String rawJson,
    int targetLevel,
  ) {
    final map = jsonDecode(rawJson) as Map<String, dynamic>;
    return _parseLearnMap(map, targetLevel);
  }

  static List<ContextCluesPracticeItem> _parsePracticeMap(
    Map<String, dynamic> map,
    int targetLevel,
  ) {
    final rawQuests = map['quests'] as List<dynamic>? ?? const [];
    return rawQuests
        .whereType<Map<String, dynamic>>()
        .map(ContextCluesPracticeItem.fromJson)
        .where((item) => item.level == targetLevel && item.passage.isNotEmpty)
        .toList();
  }

  /// Parses raw Practice JSON batch string into level-matched exercises.
  static List<ContextCluesPracticeItem> parsePracticeBatch(
    String rawJson,
    int targetLevel,
  ) {
    final map = jsonDecode(rawJson) as Map<String, dynamic>;
    return _parsePracticeMap(map, targetLevel);
  }

  @override
  Future<List<ContextCluesLearnItem>> loadLearnItems(
    int level, {
    AssetBundle? bundle,
  }) async {
    try {
      final safeLevel = VocabularyPhaseCurriculumLoader.clampLevel(level);
      final map = await VocabularyPhaseCurriculumLoader.loadBatchMap(
        gameType: 'contextClues',
        phase: 'learn',
        level: safeLevel,
        bundle: bundle,
      );
      final parsed = _parseLearnMap(map, safeLevel);
      if (parsed.isEmpty) {
        throw ContextCluesDataException(
          'No Context Clues Learn exercises were found for level $safeLevel.',
        );
      }
      return parsed;
    } on ContextCluesDataException {
      rethrow;
    } catch (_) {
      throw ContextCluesDataException(
        'Unable to load Context Clues Learn curriculum for level $level.',
      );
    }
  }

  @override
  Future<List<ContextCluesPracticeItem>> loadPracticeItems(
    int level, {
    AssetBundle? bundle,
  }) async {
    try {
      final safeLevel = VocabularyPhaseCurriculumLoader.clampLevel(level);
      final map = await VocabularyPhaseCurriculumLoader.loadBatchMap(
        gameType: 'contextClues',
        phase: 'practice',
        level: safeLevel,
        bundle: bundle,
      );
      final parsed = _parsePracticeMap(map, safeLevel);
      if (parsed.isEmpty) {
        throw ContextCluesDataException(
          'No Context Clues Practice exercises were found for level $safeLevel.',
        );
      }
      return parsed;
    } on ContextCluesDataException {
      rethrow;
    } catch (_) {
      throw ContextCluesDataException(
        'Unable to load Context Clues Practice curriculum for level $level.',
      );
    }
  }

  @override
  Future<ContextCluesPracticeItem?> findPracticeReviewItem(
    int level, {
    required Set<String> weakWords,
    required Set<String> excludeIds,
    AssetBundle? bundle,
  }) async {
    if (weakWords.isEmpty) return null;
    try {
      final safeLevel = VocabularyPhaseCurriculumLoader.clampLevel(level);
      final map = await VocabularyPhaseCurriculumLoader.loadBatchMap(
        gameType: 'contextClues',
        phase: 'practice',
        level: safeLevel,
        bundle: bundle,
      );
      final rawQuests = map['quests'] as List<dynamic>? ?? const [];
      for (final entry in rawQuests.whereType<Map<String, dynamic>>()) {
        final item = ContextCluesPracticeItem.fromJson(entry);
        if (item.level > level || excludeIds.contains(item.id)) continue;
        final matchesPair = item.pairs.any(
          (p) => weakWords.contains(p.word.trim().toLowerCase()),
        );
        final matchesRepair = weakWords.contains(
          item.correctRepair.trim().toLowerCase(),
        );
        if (matchesPair || matchesRepair) {
          return item.asReviewFlashback();
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
