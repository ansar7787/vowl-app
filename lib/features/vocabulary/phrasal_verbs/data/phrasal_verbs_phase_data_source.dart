import 'dart:convert';
import 'package:flutter/services.dart';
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
  static String batchPath(String phase, int level) {
    final safeLevel = level < 1 ? 1 : level;
    final batchIndex = ((safeLevel - 1) ~/ 10) + 1;
    final start = (batchIndex - 1) * 10 + 1;
    final end = batchIndex * 10;
    return 'assets/curriculum/vocabulary/phrasalVerbs_${phase}_${start}_$end.json';
  }

  /// Parses raw Learn JSON string and returns items matching [targetLevel].
  static List<PhrasalLearnItem> parseLearnBatch(
    String rawJson,
    int targetLevel,
  ) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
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

  /// Parses raw Practice JSON string and returns exercises matching [targetLevel].
  static List<PhrasalPracticeExercise> parsePracticeBatch(
    String rawJson,
    int targetLevel,
  ) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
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

  @override
  Future<List<PhrasalLearnItem>> loadLearnItems(
    int level, {
    AssetBundle? bundle,
  }) async {
    final path = batchPath('learn', level);
    final raw = await (bundle ?? rootBundle).loadString(path);
    if (raw.trim().isEmpty) {
      throw FormatException('Empty Learn curriculum file at $path');
    }
    final items = parseLearnBatch(raw, level);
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
    final path = batchPath('practice', level);
    final raw = await (bundle ?? rootBundle).loadString(path);
    if (raw.trim().isEmpty) {
      throw FormatException('Empty Practice curriculum file at $path');
    }
    final exercises = parsePracticeBatch(raw, level);
    if (exercises.isEmpty) {
      throw StateError('No Practice exercises found for level $level in $path');
    }
    return exercises;
  }
}
