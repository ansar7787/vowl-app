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
}
