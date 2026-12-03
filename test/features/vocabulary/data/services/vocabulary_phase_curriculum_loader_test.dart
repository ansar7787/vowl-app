import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/features/vocabulary/data/services/vocabulary_json_prefs_helper.dart';
import 'package:vowl/features/vocabulary/data/services/vocabulary_phase_curriculum_loader.dart';
import 'package:vowl/features/vocabulary/domain/utils/vocabulary_parse_utils.dart';
import 'package:vowl/features/vocabulary/prefix_suffix/data/prefix_suffix_phase_models.dart';

class _RecordingAssetBundle extends CachingAssetBundle {
  final Map<String, String> files;
  final List<String> loadedPaths = [];

  _RecordingAssetBundle(this.files);

  @override
  Future<ByteData> load(String key) async {
    final content = files[key];
    if (content == null) {
      throw FlutterError('Unable to load asset: $key');
    }
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(content)));
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    loadedPaths.add(key);
    final content = files[key];
    if (content == null) {
      throw FlutterError('Unable to load asset: $key');
    }
    return content;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(VocabularyPhaseCurriculumLoader.clearCache);

  group('VocabularyPhaseCurriculumLoader', () {
    test('clamps non-positive levels to 1 and resolves 10-level ranges', () {
      expect(VocabularyPhaseCurriculumLoader.clampLevel(-3), 1);
      expect(VocabularyPhaseCurriculumLoader.clampLevel(0), 1);
      expect(VocabularyPhaseCurriculumLoader.clampLevel(11), 11);

      expect(
        VocabularyPhaseCurriculumLoader.batchAssetPath(
          gameType: 'topicVocab',
          phase: 'learn',
          level: 0,
        ),
        'assets/curriculum/vocabulary/topicVocab_learn_1_10.json',
      );
      expect(
        VocabularyPhaseCurriculumLoader.batchAssetPath(
          gameType: 'collocations',
          phase: 'practice',
          level: 14,
        ),
        'assets/curriculum/vocabulary/collocations_practice_11_20.json',
      );
    });

    test('applies explicit EmptyLevelPolicy variants without silent drift', () {
      const all = ['q1', 'q2', 'q3', 'q4'];
      expect(
        VocabularyPhaseCurriculumLoader.applyEmptyPolicy<String>(
          matched: const [],
          allInBatch: all,
          policy: EmptyLevelPolicy.returnEmpty,
        ),
        isEmpty,
      );
      expect(
        VocabularyPhaseCurriculumLoader.applyEmptyPolicy<String>(
          matched: const [],
          allInBatch: all,
          policy: EmptyLevelPolicy.fallbackToAllInBatch,
        ),
        all,
      );
      expect(
        VocabularyPhaseCurriculumLoader.applyEmptyPolicy<String>(
          matched: const [],
          allInBatch: all,
          policy: EmptyLevelPolicy.fallbackToFirstN,
          firstN: 3,
        ),
        const ['q1', 'q2', 'q3'],
      );
      expect(
        VocabularyPhaseCurriculumLoader.applyEmptyPolicy<String>(
          matched: const [],
          allInBatch: all,
          policy: EmptyLevelPolicy.customFallback,
          customFallback: () => const ['fallback'],
        ),
        const ['fallback'],
      );
      expect(
        () => VocabularyPhaseCurriculumLoader.applyEmptyPolicy<String>(
          matched: const [],
          allInBatch: all,
          policy: EmptyLevelPolicy.throwError,
          emptyErrorMessage: 'missing',
        ),
        throwsStateError,
      );
    });

    test('isolates decoded cache by bundle identity and evicts LRU > 5', () async {
      final bundleA = _RecordingAssetBundle({
        'assets/curriculum/vocabulary/topicVocab_learn_1_10.json':
            '{"quests":[{"id":"A1","level":1}]}',
        'assets/curriculum/vocabulary/topicVocab_learn_11_20.json':
            '{"quests":[{"id":"A11","level":11}]}',
        'assets/curriculum/vocabulary/topicVocab_learn_21_30.json':
            '{"quests":[{"id":"A21","level":21}]}',
        'assets/curriculum/vocabulary/topicVocab_learn_31_40.json':
            '{"quests":[{"id":"A31","level":31}]}',
        'assets/curriculum/vocabulary/topicVocab_learn_41_50.json':
            '{"quests":[{"id":"A41","level":41}]}',
        'assets/curriculum/vocabulary/topicVocab_learn_51_60.json':
            '{"quests":[{"id":"A51","level":51}]}',
      });
      final bundleB = _RecordingAssetBundle({
        'assets/curriculum/vocabulary/topicVocab_learn_1_10.json':
            '{"quests":[{"id":"B1","level":1}]}',
      });

      final a1 = await VocabularyPhaseCurriculumLoader.loadRawLevelQuests(
        gameType: 'topicVocab',
        phase: 'learn',
        level: 1,
        bundle: bundleA,
      );
      final b1 = await VocabularyPhaseCurriculumLoader.loadRawLevelQuests(
        gameType: 'topicVocab',
        phase: 'learn',
        level: 1,
        bundle: bundleB,
      );
      expect(a1.single['id'], 'A1');
      expect(b1.single['id'], 'B1');

      // Re-reading cached level 1 from bundleA should hit cache cleanly.
      await VocabularyPhaseCurriculumLoader.loadRawLevelQuests(
        gameType: 'topicVocab',
        phase: 'learn',
        level: 1,
        bundle: bundleA,
      );
      expect(
        bundleA.loadedPaths.where((p) => p.endsWith('1_10.json')).length,
        1,
      );

      // Push 5 more distinct bundleA batches to evict 1_10 (total 6 -> LRU max 5).
      for (final lvl in [11, 21, 31, 41, 51]) {
        await VocabularyPhaseCurriculumLoader.loadRawLevelQuests(
          gameType: 'topicVocab',
          phase: 'learn',
          level: lvl,
          bundle: bundleA,
        );
      }

      // Now bundleA 1_10 was evicted and reloads from bundleA.
      await VocabularyPhaseCurriculumLoader.loadRawLevelQuests(
        gameType: 'topicVocab',
        phase: 'learn',
        level: 1,
        bundle: bundleA,
      );
      expect(
        bundleA.loadedPaths.where((p) => p.endsWith('1_10.json')).length,
        2,
      );
    });
  });

  group('VocabularyParseUtils & PrefixSuffix models', () {
    test('maps levels to exact CEFR tiers and coerces fields safely', () {
      expect(VocabularyParseUtils.cefrForLevel(1), 'A2');
      expect(VocabularyParseUtils.cefrForLevel(40), 'A2');
      expect(VocabularyParseUtils.cefrForLevel(41), 'B1');
      expect(VocabularyParseUtils.cefrForLevel(81), 'B2');
      expect(VocabularyParseUtils.cefrForLevel(121), 'C1');
      expect(VocabularyParseUtils.cefrForLevel(161), 'C2');

      expect(VocabularyParseUtils.asInt('42'), 42);
      expect(VocabularyParseUtils.asInt(7.0), 7);
      expect(VocabularyParseUtils.asInt('bad', fallback: 3), 3);
      expect(VocabularyParseUtils.asStringList(['a', null, 9]), ['a', '9']);
      expect(VocabularyParseUtils.asLocalizedMap({'en': 'hi', 'n': 2}), {
        'en': 'hi',
        'n': '2',
      });

      final learn = PrefixSuffixLearnQuest.fromJson({
        'id': 'PS1',
        'level': '12',
        'rootWord': 'VIEW',
        'dialCombinations': [
          {'prefix': 'PRE-', 'combinedWord': 'PREVIEW'},
        ],
      });
      expect(learn.level, 12);
      expect(learn.cefr, 'A2');
      expect(learn.combinations.single.affix, 'PRE-');

      final practice = PrefixSuffixPracticeQuest.fromJson({
        'id': 'PSP1',
        'level': 45,
        'rootWord': 'VIEW',
        'targetAffix': 'RE-',
        'tumblerWheelOptions': ['PRE-', 'RE-'],
      });
      expect(practice.cefr, 'B1');
      expect(practice.correctAnswer, 'RE-');
      expect(practice.options, ['PRE-', 'RE-']);
    });
  });

  group('VocabularyJsonPrefsHelper', () {
    test('recovers safely from corrupted JSON strings and list entries', () async {
      SharedPreferences.setMockInitialValues({
        'corrupt_map': '{not valid json',
        'not_a_map': '[1,2,3]',
        'mixed_list': ['{"ok":1}', '{corrupt', '[]'],
      });
      final prefs = await SharedPreferences.getInstance();
      expect(VocabularyJsonPrefsHelper.readJsonMap(prefs, 'corrupt_map'), isNull);
      expect(VocabularyJsonPrefsHelper.readJsonMap(prefs, 'not_a_map'), isNull);
      expect(
        VocabularyJsonPrefsHelper.readJsonMapList(prefs, 'mixed_list'),
        [
          {'ok': 1},
        ],
      );
    });
  });
}
