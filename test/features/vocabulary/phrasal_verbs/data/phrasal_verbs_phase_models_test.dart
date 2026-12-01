import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/features/vocabulary/data/models/vocabulary_quest_model.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_data_source.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_models.dart';

String _expectedCefrForBatch(int batch) {
  if (batch <= 4) return 'A2';
  if (batch <= 8) return 'B1';
  if (batch <= 12) return 'B2';
  if (batch <= 16) return 'C1';
  return 'C2';
}

void main() {
  group('AssetPhrasalVerbsPhaseDataSource.batchPath', () {
    test('maps level boundaries to expected batch filenames', () {
      expect(
        AssetPhrasalVerbsPhaseDataSource.batchPath('learn', 1),
        'assets/curriculum/vocabulary/phrasalVerbs_learn_1_10.json',
      );
      expect(
        AssetPhrasalVerbsPhaseDataSource.batchPath('learn', 10),
        'assets/curriculum/vocabulary/phrasalVerbs_learn_1_10.json',
      );
      expect(
        AssetPhrasalVerbsPhaseDataSource.batchPath('practice', 11),
        'assets/curriculum/vocabulary/phrasalVerbs_practice_11_20.json',
      );
      expect(
        AssetPhrasalVerbsPhaseDataSource.batchPath('learn', 200),
        'assets/curriculum/vocabulary/phrasalVerbs_learn_191_200.json',
      );
    });
  });

  group('All 60 curriculum JSON files & CEFR bands', () {
    test('batch 1 has rich real content across Learn, Practice, and Mastery', () {
      final learnRaw = File(
        'assets/curriculum/vocabulary/phrasalVerbs_learn_1_10.json',
      ).readAsStringSync();
      final practiceRaw = File(
        'assets/curriculum/vocabulary/phrasalVerbs_practice_1_10.json',
      ).readAsStringSync();
      final masteryRaw = File(
        'assets/curriculum/vocabulary/phrasalVerbs_mastery_1_10.json',
      ).readAsStringSync();

      for (var lvl = 1; lvl <= 10; lvl++) {
        final learnItems = AssetPhrasalVerbsPhaseDataSource.parseLearnBatch(
          learnRaw,
          lvl,
        );
        expect(learnItems, hasLength(3));
        expect(learnItems.every((e) => e.cefr == 'A2'), isTrue);
        expect(
          learnItems.every((e) => !e.word.contains('PLACEHOLDER')),
          isTrue,
        );

        final practiceItems =
            AssetPhrasalVerbsPhaseDataSource.parsePracticeBatch(
              practiceRaw,
              lvl,
            );
        expect(practiceItems, hasLength(3));
        expect(practiceItems.every((e) => e.cefr == 'A2'), isTrue);
      }

      // Verify all 3 Practice mini-game types exist in batch 1
      final allPractice = AssetPhrasalVerbsPhaseDataSource.parsePracticeBatch(
        practiceRaw,
        -1,
      );
      expect(allPractice.whereType<ActionDominoExercise>(), isNotEmpty);
      expect(allPractice.whereType<SplitOrStickExercise>(), isNotEmpty);
      expect(allPractice.whereType<DailyPairExercise>(), isNotEmpty);

      // Verify Mastery batch 1 parses through shared VocabularyQuestModel cleanly
      final masteryJson = jsonDecode(masteryRaw) as Map<String, dynamic>;
      final quests = (masteryJson['quests'] as List)
          .cast<Map<String, dynamic>>();
      expect(quests, hasLength(30));
      for (final q in quests) {
        final model = VocabularyQuestModel.fromJson(q, q['id'] as String);
        expect(model.word, isNotNull);
        expect(model.correctAnswer, isNotNull);
        expect(model.options, isNotNull);
        expect(model.options, hasLength(4));
        expect(model.correctAnswerIndex, isNotNull);
        expect(model.options![model.correctAnswerIndex!], model.correctAnswer);
      }
    });

    test('all 20 batches across all 3 phases exist with matching CEFR tags', () {
      for (var b = 1; b <= 20; b++) {
        final start = (b - 1) * 10 + 1;
        final end = b * 10;
        final expectedCefr = _expectedCefrForBatch(b);

        for (final phase in ['learn', 'practice', 'mastery']) {
          final file = File(
            'assets/curriculum/vocabulary/phrasalVerbs_${phase}_${start}_$end.json',
          );
          expect(file.existsSync(), isTrue, reason: 'Missing ${file.path}');
          final decoded =
              jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
          expect(decoded['cefr'], expectedCefr);
          expect(decoded['phase'], phase);
          final quests = (decoded['quests'] as List)
              .cast<Map<String, dynamic>>();
          expect(quests, hasLength(30));
          for (final q in quests) {
            expect(q['cefr'], expectedCefr);
          }

          if (phase == 'learn') {
            final parsed = AssetPhrasalVerbsPhaseDataSource.parseLearnBatch(
              file.readAsStringSync(),
              start,
            );
            expect(parsed, hasLength(3));
          } else if (phase == 'practice') {
            final parsed = AssetPhrasalVerbsPhaseDataSource.parsePracticeBatch(
              file.readAsStringSync(),
              start,
            );
            expect(parsed, hasLength(3));
          }
        }
      }
    });
  });
}
