import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/data/models/phased_quest_model.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/features/vocabulary/academic_word/data/academic_word_repository.dart';
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_models.dart';
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_parser.dart';
import 'package:vowl/features/vocabulary/data/models/vocabulary_quest_model.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

void main() {
  group('AcademicWord curriculum & models', () {
    test(
      'parses all 30 real Learn items from academicWord_learn_1_10.json',
      () {
        final raw = File(
          'assets/curriculum/vocabulary/academicWord_learn_1_10.json',
        ).readAsStringSync();
        final decoded = jsonDecode(raw) as Map<String, dynamic>;

        expect(decoded['cefr'], 'A2');
        expect(decoded['difficulty'], 1);

        for (var level = 1; level <= 10; level++) {
          final items = AcademicWordPhaseParser.parseLearnBatch(decoded, level);
          expect(
            items,
            hasLength(3),
            reason: 'Level $level should have 3 words',
          );
          for (final item in items) {
            expect(item.word, isNotEmpty);
            expect(item.cefr, 'A2');
            expect(item.syllables, isNotEmpty);
            expect(item.definition, isNotEmpty);
            expect(item.lookalikeContrast.quickCheckOptions, hasLength(2));
            expect(item.collocations, isNotEmpty);
          }
        }
      },
    );

    test(
      'parses all 30 Practice exercises across all 3 modes in 1_10.json',
      () {
        final raw = File(
          'assets/curriculum/vocabulary/academicWord_practice_1_10.json',
        ).readAsStringSync();
        final decoded = jsonDecode(raw) as Map<String, dynamic>;

        expect(decoded['cefr'], 'A2');
        expect(decoded['difficulty'], 1);

        var pairingCount = 0;
        var skeletonCount = 0;
        var radarCount = 0;

        for (var level = 1; level <= 10; level++) {
          final exercises = AcademicWordPhaseParser.parsePracticeBatch(
            decoded,
            level,
          );
          expect(exercises, hasLength(3));
          for (final ex in exercises) {
            switch (ex) {
              case CasePairingExercise c:
                pairingCount++;
                expect(c.wordChips, hasLength(2));
                expect(c.correctMapping['A'], isNotEmpty);
                expect(c.correctMapping['B'], isNotEmpty);
              case ClauseSkeletonExercise s:
                skeletonCount++;
                expect(s.orderedChunks, hasLength(4));
              case LogicRadarExercise r:
                radarCount++;
                expect(r.tokens.where((t) => t.isFlawed), hasLength(1));
                expect(r.repairOptions, contains(r.correctRepair));
            }
          }
        }

        expect(pairingCount, 10);
        expect(skeletonCount, 10);
        expect(radarCount, 10);
      },
    );

    test(
      'parses all 30 Mastery quests & Stage-2 Reviewer claims in 1_10.json',
      () {
        final raw = File(
          'assets/curriculum/vocabulary/academicWord_mastery_1_10.json',
        ).readAsStringSync();
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final rawQuests = decoded['quests'] as List<dynamic>;

        expect(rawQuests, hasLength(30));

        var validCount = 0;
        var flawedCount = 0;
        for (var i = 0; i < rawQuests.length; i++) {
          final map = Map<String, dynamic>.from(rawQuests[i] as Map);
          final model = VocabularyQuestModel.fromJson(map, map['id'] as String);
          expect(model.subtype, GameSubtype.academicWord);
          expect(model.passage, contains('[TARGET]'));
          expect(model.options, hasLength(4));
          expect(model.correctAnswerIndex, isNotNull);

          final claim = AcademicReviewClaim.fromQuest(model);
          expect(claim.claimSentence, isNotEmpty);
          expect(claim.verdictExplanation, isNotEmpty);
          if (claim.isValidClaim) {
            validCount++;
          } else {
            flawedCount++;
          }
        }

        expect(validCount, greaterThan(0));
        expect(flawedCount, greaterThan(0));
      },
    );

    test('verifies all 60 batch files carry exact CEFR bands & 30 quests', () {
      String expectedCefr(int start) {
        if (start <= 40) return 'A2';
        if (start <= 80) return 'B1';
        if (start <= 120) return 'B2';
        if (start <= 160) return 'C1';
        return 'C2';
      }

      for (var batch = 1; batch <= 20; batch++) {
        final start = (batch - 1) * 10 + 1;
        final end = batch * 10;
        final cefr = expectedCefr(start);

        for (final phase in ['learn', 'practice', 'mastery']) {
          final file = File(
            'assets/curriculum/vocabulary/academicWord_${phase}_${start}_$end.json',
          );
          expect(file.existsSync(), isTrue, reason: 'Missing ${file.path}');
          final json =
              jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
          expect(json['cefr'], cefr);
          expect((json['quests'] as List).length, 30);
        }
      }
    });

    test('handles missing/malformed Learn & Review fields defensively', () {
      final minimal = PhasedQuest.fromJson(const {
        'id': 'MIN_1',
        'level': 1,
        'word': 'METHOD',
      });
      final learnItem = AcademicLearnItem.fromPhasedQuest(minimal);
      expect(learnItem.word, 'METHOD');
      expect(learnItem.syllables, ['METHOD']);
      expect(learnItem.lookalikeContrast.quickCheckOptions, isNotEmpty);

      const fallbackQuest = VocabularyQuest(
        id: 'FALLBACK_1',
        instruction: 'Choose word',
        difficulty: 1,
        word: 'DATA',
        usageExample: 'Sensors gather accurate data every minute.',
      );
      final claim = AcademicReviewClaim.fromQuest(fallbackQuest);
      expect(claim.isValidClaim, isTrue);
      expect(claim.claimSentence, contains('data'));
    });

    test(
      'AssetAcademicWordRepository loads Learn & Practice batches cleanly',
      () async {
        final seenPaths = <String>[];
        final repo = AssetAcademicWordRepository(
          assetLoader: (path) async {
            seenPaths.add(path);
            return File(path).readAsStringSync();
          },
        );

        final learnItems = await repo.loadLearnItems(1);
        final practiceItems = await repo.loadPracticeExercises(1);
        expect(learnItems.length, 3);
        expect(practiceItems.length, 3);
        expect(seenPaths, [
          'assets/curriculum/vocabulary/academicWord_learn_1_10.json',
          'assets/curriculum/vocabulary/academicWord_practice_1_10.json',
        ]);
      },
    );
  });
}
