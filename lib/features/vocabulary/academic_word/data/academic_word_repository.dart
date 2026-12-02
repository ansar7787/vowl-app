import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:vowl/features/vocabulary/academic_word/academic_word_constants.dart';
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_models.dart';
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_parser.dart';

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
  final AcademicAssetLoader _assetLoader;

  AssetAcademicWordRepository({AcademicAssetLoader? assetLoader})
    : _assetLoader = assetLoader ?? rootBundle.loadString;

  @override
  Future<List<AcademicLearnItem>> loadLearnItems(int level) async {
    final path = AcademicWordConstants.learnAssetPath(level);
    final raw = await _assetLoader(path);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return AcademicWordPhaseParser.parseLearnBatch(decoded, level);
  }

  @override
  Future<List<AcademicPracticeExercise>> loadPracticeExercises(
    int level,
  ) async {
    final path = AcademicWordConstants.practiceAssetPath(level);
    final raw = await _assetLoader(path);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return AcademicWordPhaseParser.parsePracticeBatch(decoded, level);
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
