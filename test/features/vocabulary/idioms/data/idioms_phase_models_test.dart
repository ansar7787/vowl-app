import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';
import 'package:vowl/features/vocabulary/idioms/data/idioms_phase_models.dart';
import 'package:vowl/features/vocabulary/idioms/data/idioms_repository.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/controllers/idioms_mastery_controller.dart';

void main() {
  group('Idiom JSON Models & Curriculum Validation', () {
    test('parseIdiomsLearnBatch parses level items cleanly', () {
      const raw = '''
      {
        "gameType": "idioms",
        "phase": "learn",
        "batchIndex": 1,
        "levels": "1-10",
        "cefr": "A2",
        "difficulty": 1,
        "quests": [
          {
            "id": "L1_Q1",
            "level": 1,
            "cefr": "A2",
            "difficulty": 1,
            "word": "PIECE OF CAKE",
            "topicTag": "Daily Life",
            "visualMotif": "dessert",
            "formulaParts": ["PIECE", "OF", "CAKE"],
            "literalImage": "A slice of dessert.",
            "figurativeMeaning": "Very easy.",
            "plainEnglish": "effortless",
            "register": "Casual",
            "origin": "1930s US slang.",
            "commonMistake": "Never say 'slice of cake'.",
            "avoidWhen": "Skip in formal reports.",
            "contextSentence": "The quiz was a piece of cake.",
            "reactionPrompt": "How was it?",
            "reactionChoices": ["Very easy", "Difficult"],
            "reactionAnswer": "Very easy"
          },
          {
            "id": "L2_Q1",
            "level": 2,
            "word": "BREAK A LEG"
          }
        ]
      }
      ''';

      final items = parseIdiomsLearnBatch(raw, 1);
      expect(items, hasLength(1));
      expect(items.first.word, 'PIECE OF CAKE');
      expect(items.first.cefr, 'A2');
      expect(items.first.visualMotif, 'dessert');
      expect(items.first.commonMistake, "Never say 'slice of cake'.");
      expect(items.first.formulaParts, ['PIECE', 'OF', 'CAKE']);
      expect(items.first.reactionAnswer, 'Very easy');
    });

    test(
      'parseIdiomsPracticeBatch interleaves drills round-robin across idioms',
      () {
        const raw = '''
      {
        "quests": [
          {
            "id": "P_Q1",
            "level": 1,
            "cefr": "A2",
            "difficulty": 1,
            "word": "PIECE OF CAKE",
            "exercises": [
              {"exerciseType": "phraseTumbler", "question": "Q1"},
              {"exerciseType": "sceneFit", "question": "Q1b"}
            ]
          },
          {
            "id": "P_Q2",
            "level": 1,
            "cefr": "A2",
            "difficulty": 1,
            "word": "HIT THE SACK",
            "exercises": [
              {"exerciseType": "phraseTumbler", "question": "Q2"},
              {"exerciseType": "sceneFit", "question": "Q2b"}
            ]
          }
        ]
      }
      ''';

        final drills = parseIdiomsPracticeBatch(raw, 1);
        expect(drills.map((d) => d.word).toList(), [
          'PIECE OF CAKE',
          'HIT THE SACK',
          'PIECE OF CAKE',
          'HIT THE SACK',
        ]);
        expect(drills[0].isPhraseTumbler, isTrue);
        expect(drills[1].isPhraseTumbler, isTrue);
        expect(drills[2].isPhraseTumbler, isFalse);
        expect(drills[3].isPhraseTumbler, isFalse);
      },
    );

    test(
      'all 60 idioms JSON files exist with accurate CEFR, difficulty, and Mastery compatibility',
      () {
        final dir = Directory('assets/curriculum/vocabulary');
        if (!dir.existsSync()) return;

        for (var batch = 1; batch <= 20; batch++) {
          final start = (batch - 1) * 10 + 1;
          final end = batch * 10;
          final expectedCefr = start <= 40
              ? 'A2'
              : (start <= 80
                    ? 'B1'
                    : (start <= 120 ? 'B2' : (start <= 160 ? 'C1' : 'C2')));
          final expectedDiff = ((start - 1) ~/ 40) + 1;

          for (final phase in ['learn', 'practice', 'mastery']) {
            final file = File(
              'assets/curriculum/vocabulary/idioms_${phase}_${start}_$end.json',
            );
            expect(file.existsSync(), isTrue, reason: 'Missing ${file.path}');

            final data =
                jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
            expect(data['cefr'], expectedCefr);
            expect(data['difficulty'], expectedDiff);

            final quests = data['quests'] as List<dynamic>;
            expect(quests, hasLength(30));

            if (phase == 'learn') {
              for (final q in quests.cast<Map<String, dynamic>>()) {
                expect(q['cefr'], expectedCefr);
                expect(q['difficulty'], expectedDiff);
                expect((q['commonMistake'] as String?)?.isNotEmpty, isTrue);
                expect((q['visualMotif'] as String?)?.isNotEmpty, isTrue);
              }
            }
            if (phase == 'practice') {
              for (final q in quests.cast<Map<String, dynamic>>()) {
                final ex = (q['exercises'] as List<dynamic>)
                    .cast<Map<String, dynamic>>();
                expect(ex.length, 3);
                expect(ex[2]['exerciseType'], 'blindRecall');
              }
            }
            if (phase == 'mastery') {
              for (final q in quests.cast<Map<String, dynamic>>()) {
                expect(q['cefr'], expectedCefr);
                expect(q['difficulty'], expectedDiff);
                expect((q['instruction'] as String).contains('___'), isTrue);
                final opts = (q['options'] as List<dynamic>).cast<String>();
                expect(opts.toSet().length, 4);
                expect(opts.contains(q['correctAnswer']), isTrue);
              }
            }
          }
        }
      },
    );

    test('AssetIdiomsRepository resolves batch paths cleanly', () async {
      expect(
        AssetIdiomsRepository.batchPath(phase: 'learn', level: 105),
        'assets/curriculum/vocabulary/idioms_learn_101_110.json',
      );
      String? capturedPath;
      final repo = AssetIdiomsRepository(
        assetLoader: (path) async {
          capturedPath = path;
          return '{"quests":[{"id":"Q1","level":12,"word":"TEST"}]}';
        },
      );
      final items = await repo.loadLearnItems(12);
      expect(
        capturedPath,
        'assets/curriculum/vocabulary/idioms_learn_11_20.json',
      );
      expect(items, hasLength(1));
    });

    test('evaluateBlindIdiomAnswer handles casing, spacing & word diffs', () {
      final (ok, _) = evaluateBlindIdiomAnswer(
        '  Piece   of cake! ',
        'PIECE OF CAKE',
      );
      expect(ok, isTrue);

      final (wrongCount, msg1) = evaluateBlindIdiomAnswer(
        'piece cake',
        'PIECE OF CAKE',
      );
      expect(wrongCount, isFalse);
      expect(msg1, contains('3 words'));

      final (partial, msg2) = evaluateBlindIdiomAnswer(
        'slice of cake',
        'PIECE OF CAKE',
      );
      expect(partial, isFalse);
      expect(msg2, contains('2/3 words match'));
    });
  });

  group('IdiomsMasteryController', () {
    const quest = VocabularyQuest(
      id: 'Q1',
      type: QuestType.vocabulary,
      subtype: GameSubtype.idioms,
      instruction: 'It will be a ___.',
      difficulty: 1,
      word: 'PIECE OF CAKE',
      options: ['HIT THE ROAD', 'PIECE OF CAKE', 'BREAK THE ICE', 'TIME FLIES'],
      correctAnswer: 'PIECE OF CAKE',
      correctAnswerIndex: 1,
      hint: 'Means effortless.',
    );

    test(
      'swipeLeftPass advances past distractor and triggers anti-guess on target',
      () {
        final ctrl = IdiomsMasteryController(shuffleCards: false);
        ctrl.loadQuest(quest);

        var misses = 0;
        // Card 0 is distractor -> passes cleanly
        ctrl.swipeLeftPass(quest, onWrongMiss: () => misses++);
        expect(ctrl.currentCardIndex.value, 1);
        expect(misses, 0);

        // Card 1 is target -> passing triggers anti-guess miss
        ctrl.swipeLeftPass(quest, onWrongMiss: () => misses++);
        expect(misses, 1);
        expect(ctrl.comboStreak.value, 0);
        ctrl.dispose();
      },
    );

    test(
      'swipeRightLock increments streak on match and resets on wrong card',
      () {
        final ctrl = IdiomsMasteryController(shuffleCards: false);
        ctrl.loadQuest(quest);

        var locks = 0;
        var misses = 0;
        ctrl.swipeLeftPass(quest, onWrongMiss: () => misses++);
        ctrl.swipeRightLock(
          quest,
          onCorrectLock: () => locks++,
          onWrongMiss: () => misses++,
        );
        expect(locks, 1);
        expect(misses, 0);
        expect(ctrl.comboStreak.value, 1);
        expect(ctrl.bestStreak.value, 1);

        ctrl.dispose();
      },
    );

    test('activateHint reveals clue banner without deleting cards', () {
      final ctrl = IdiomsMasteryController(shuffleCards: false);
      ctrl.loadQuest(quest);
      expect(ctrl.remainingCount(quest), 4);

      ctrl.activateHint(quest);
      expect(ctrl.showHintBanner.value, isTrue);
      expect(ctrl.eliminatedIndices.value, isEmpty);
      expect(ctrl.remainingCount(quest), 4);
      ctrl.dispose();
    });

    test('isRecallQuest triggers on final multi-quest item and evaluates recall', () {
      final ctrl = IdiomsMasteryController();
      expect(
        ctrl.isRecallQuest(currentIndex: 0, totalQuests: 3, quest: quest),
        isFalse,
      );
      expect(
        ctrl.isRecallQuest(currentIndex: 2, totalQuests: 3, quest: quest),
        isTrue,
      );
      expect(
        ctrl.isRecallQuest(currentIndex: 0, totalQuests: 1, quest: quest),
        isFalse,
      );

      ctrl.loadQuest(quest);
      var correctCalls = 0;
      var wrongCalls = 0;
      ctrl.setTypedAnswer('piece of cake');
      ctrl.submitRecallAnswer(
        quest,
        onCorrect: () => correctCalls++,
        onWrong: () => wrongCalls++,
      );
      expect(correctCalls, 1);
      expect(wrongCalls, 0);
      expect(ctrl.comboStreak.value, 1);

      ctrl.loadQuest(quest, forceReset: true);
      ctrl.setTypedAnswer('wrong phrase');
      ctrl.submitRecallAnswer(
        quest,
        onCorrect: () => correctCalls++,
        onWrong: () => wrongCalls++,
      );
      expect(wrongCalls, 1);
      expect(ctrl.comboStreak.value, 0);
      ctrl.dispose();
    });

    test(
      'isRecallQuest triggers on final multi-quest item and evaluates recall',
      () {
        final ctrl = IdiomsMasteryController();
        expect(
          ctrl.isRecallQuest(currentIndex: 0, totalQuests: 3, quest: quest),
          isFalse,
        );
        expect(
          ctrl.isRecallQuest(currentIndex: 2, totalQuests: 3, quest: quest),
          isTrue,
        );
        expect(
          ctrl.isRecallQuest(currentIndex: 0, totalQuests: 1, quest: quest),
          isFalse,
        );

        ctrl.loadQuest(quest);
        var correctCalls = 0;
        var wrongCalls = 0;
        ctrl.setTypedAnswer('piece of cake');
        ctrl.submitRecallAnswer(
          quest,
          onCorrect: () => correctCalls++,
          onWrong: () => wrongCalls++,
        );
        expect(correctCalls, 1);
        expect(wrongCalls, 0);
        expect(ctrl.comboStreak.value, 1);

        ctrl.loadQuest(quest, forceReset: true);
        ctrl.setTypedAnswer('wrong phrase');
        ctrl.submitRecallAnswer(
          quest,
          onCorrect: () => correctCalls++,
          onWrong: () => wrongCalls++,
        );
        expect(wrongCalls, 1);
        expect(ctrl.comboStreak.value, 0);
        ctrl.dispose();
      },
    );

    test(
      'default shuffled deck prevents card-0 exploit on correctAnswerIndex: 0 quests',
      () {
        const zeroIndexQuest = VocabularyQuest(
          id: 'Q_ZERO',
          type: QuestType.vocabulary,
          subtype: GameSubtype.idioms,
          instruction: 'It will be a ___.',
          difficulty: 1,
          word: 'PIECE OF CAKE',
          options: [
            'PIECE OF CAKE',
            'HIT THE ROAD',
            'BREAK THE ICE',
            'TIME FLIES',
          ],
          correctAnswer: 'PIECE OF CAKE',
          correctAnswerIndex: 0,
          hint: 'Means effortless.',
        );

        final firstCards = <int>{};
        for (var seed = 0; seed < 16; seed++) {
          final ctrl = IdiomsMasteryController(random: Random(seed));
          ctrl.loadQuest(zeroIndexQuest);
          firstCards.add(ctrl.currentCardIndex.value);
          expect(ctrl.cardOrder.length, 4);
          expect(ctrl.cardOrder.toSet(), {0, 1, 2, 3});
          ctrl.dispose();
        }
        expect(firstCards.length, greaterThan(1));
      },
    );
  });
}
