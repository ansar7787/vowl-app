import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:vowl/features/vocabulary/data/services/vocabulary_phase_curriculum_loader.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_models.dart';

/// Contract for loading Phrasal Verbs Learn & Practice curriculum items.
abstract class PhrasalVerbsPhaseDataSource {
  Future<List<PhrasalLearnItem>> loadLearnItems(
    int level, {
    AssetBundle? bundle,
  });

  Future<List<PhrasalPracticeExercise>> loadPracticeExercises(
    int level, {
    AssetBundle? bundle,
  });
}

/// Asset-backed curriculum loader using O(1) batch boundary math.
class AssetPhrasalVerbsPhaseDataSource implements PhrasalVerbsPhaseDataSource {
  const AssetPhrasalVerbsPhaseDataSource();

  /// Computes the asset path for [phase] ('learn' or 'practice') and [level].
  static String batchPath(String phase, int level) =>
      VocabularyPhaseCurriculumLoader.batchAssetPath(
        gameType: 'phrasalVerbs',
        phase: phase,
        level: level,
      );

  static List<PhrasalLearnItem> _parseLearnDecoded(
    Map<String, dynamic> decoded,
    int targetLevel,
  ) {
    final rawQuests = decoded['quests'] as List<dynamic>? ?? const [];
    final all = rawQuests
        .whereType<Map<String, dynamic>>()
        .map(PhrasalLearnItem.fromJson)
        .where(
          (item) => item.verb.isNotEmpty && item.timelineParticles.isNotEmpty,
        )
        .toList();
    final matched = all.where((item) => item.level == targetLevel).toList();
    return matched.isNotEmpty ? matched : all;
  }

  /// Parses raw Learn JSON string and returns items matching [targetLevel].
  static List<PhrasalLearnItem> parseLearnBatch(
    String rawJson,
    int targetLevel,
  ) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    return _parseLearnDecoded(decoded, targetLevel);
  }

  static List<PhrasalPracticeExercise> _parsePracticeDecoded(
    Map<String, dynamic> decoded,
    int targetLevel,
  ) {
    final rawQuests = decoded['quests'] as List<dynamic>? ?? const [];
    final all = <PhrasalPracticeExercise>[];
    final matched = <PhrasalPracticeExercise>[];

    for (final quest in rawQuests.whereType<Map<String, dynamic>>()) {
      final level = (quest['level'] as num?)?.toInt() ?? 1;
      final exercises = quest['exercises'] as List<dynamic>? ?? const [];
      for (final ex in exercises.whereType<Map<String, dynamic>>()) {
        final parsed = PhrasalPracticeExercise.fromJson(
          questMeta: quest,
          exerciseJson: ex,
        );
        if (parsed != null) {
          all.add(parsed);
          if (level == targetLevel) {
            matched.add(parsed);
          }
        }
      }
    }
    return matched.isNotEmpty ? matched : all;
  }

  /// Parses raw Practice JSON string and returns exercises matching [targetLevel].
  static List<PhrasalPracticeExercise> parsePracticeBatch(
    String rawJson,
    int targetLevel,
  ) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    return _parsePracticeDecoded(decoded, targetLevel);
  }

  @override
  Future<List<PhrasalLearnItem>> loadLearnItems(
    int level, {
    AssetBundle? bundle,
  }) async {
    final safeLevel = VocabularyPhaseCurriculumLoader.clampLevel(level);
    final path = batchPath('learn', safeLevel);
    final decoded = await VocabularyPhaseCurriculumLoader.loadBatchMap(
      gameType: 'phrasalVerbs',
      phase: 'learn',
      level: safeLevel,
      bundle: bundle,
    );
    final items = _parseLearnDecoded(decoded, safeLevel);
    if (items.isEmpty) {
      throw StateError('No Learn items found for level $level in $path');
    }
    return items;
  }

  @override
  Future<List<PhrasalPracticeExercise>> loadPracticeExercises(
    int level, {
    AssetBundle? bundle,
  }) async {
    final safeLevel = VocabularyPhaseCurriculumLoader.clampLevel(level);
    final path = batchPath('practice', safeLevel);
    final decoded = await VocabularyPhaseCurriculumLoader.loadBatchMap(
      gameType: 'phrasalVerbs',
      phase: 'practice',
      level: safeLevel,
      bundle: bundle,
    );
    final exercises = _parsePracticeDecoded(decoded, safeLevel);
    if (exercises.isEmpty) {
      throw StateError('No Practice exercises found for level $level in $path');
    }
    return exercises;
  }
}
