import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/features/elite_mastery/domain/entities/elite_mastery_quest.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/controllers/idiom_learn_controller.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/controllers/idiom_mastery_controller.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/controllers/idiom_practice_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('IdiomLearnController', () {
    const learnJson = '''
    {
      "gameType": "idiomMatch",
      "phase": "learn",
      "batchIndex": 1,
      "levels": "1-10",
      "cefr": "A2",
      "quests": [
        {
          "id": "ELT_IDIOMMATCH_L1_LEARN_Q1",
          "level": 1,
          "cefr": "A2",
          "phase": "learn",
          "idiom": "under the weather",
          "registerTag": "Casual & Workplace",
          "naturalQuote": "I'm feeling under the weather today.",
          "wordBreakdown": [
            {"word": "under", "role": "Grammar Lock", "note": "Always under."},
            {"word": "the", "role": "Linking Beat", "note": "Quick article."},
            {"word": "weather", "role": "Figurative Shift", "note": "Means unwell."}
          ],
          "realMeaning": "Slightly sick.",
          "literalTrap": "In rain.",
          "wrongVariant": "below the weather",
          "whyWrong": "Always use under.",
          "sayItTip": "Stress WEA-."
        },
        {
          "id": "ELT_IDIOMMATCH_L1_LEARN_Q2",
          "level": 1,
          "cefr": "A2",
          "phase": "learn",
          "idiom": "a piece of cake",
          "registerTag": "Informal",
          "naturalQuote": "The quiz was a piece of cake.",
          "wordBreakdown": [
            {"word": "a", "role": "Article", "note": "Keep a."}
          ],
          "realMeaning": "Very easy.",
          "literalTrap": "Dessert.",
          "wrongVariant": "a slice of cake",
          "whyWrong": "Always piece.",
          "sayItTip": "Short of."
        }
      ]
    }
    ''';

    test(
      'loads items, toggles speed, reveals X-Ray tokens, and busts misuse',
      () async {
        final ctrl = IdiomLearnController(
          level: 1,
          assetLoader: (_) async => learnJson,
        );
        await ctrl.load();

        expect(ctrl.isLoading.value, isFalse);
        expect(ctrl.errorMessage.value, isNull);
        expect(ctrl.items.value.length, 2);
        expect(ctrl.currentItem?.cefr, 'A2');
        expect(ctrl.revealedTokenIndices.value, const {0});
        expect(ctrl.isActionEnabled, isFalse);

        ctrl.toggleSpeed();
        expect(ctrl.isSlowSpeed.value, isTrue);

        ctrl.tapWordToken(2);
        expect(ctrl.revealedTokenIndices.value, const {0, 2});
        expect(ctrl.activeTokenIndex.value, 2);

        ctrl.tapVariantOption(isBrokenVariant: false);
        expect(ctrl.misuseBusted.value, isFalse);
        expect(ctrl.busterShakeCount.value, 1);

        ctrl.tapVariantOption(isBrokenVariant: true);
        expect(ctrl.misuseBusted.value, isTrue);
        expect(ctrl.isActionEnabled, isTrue);

        var completed = false;
        ctrl.nextItem(onComplete: () => completed = true);
        expect(completed, isFalse);
        expect(ctrl.currentIndex.value, 1);
        expect(ctrl.misuseBusted.value, isFalse);

        ctrl.previousItem();
        expect(ctrl.currentIndex.value, 0);

        ctrl.tapVariantOption(isBrokenVariant: true);
        ctrl.nextItem(onComplete: () => completed = true);
        ctrl.tapVariantOption(isBrokenVariant: true);
        ctrl.nextItem(onComplete: () => completed = true);
        expect(completed, isTrue);

        ctrl.dispose();
      },
    );

    test('sets errorMessage on failure or empty quests', () async {
      final errCtrl = IdiomLearnController(
        level: 1,
        assetLoader: (_) async => throw Exception('missing'),
      );
      await errCtrl.load();
      expect(errCtrl.isLoading.value, isFalse);
      expect(errCtrl.errorMessage.value, isNotNull);
      errCtrl.dispose();
    });
  });

  group('IdiomPracticeController', () {
    const practiceJson = '''
    {
      "gameType": "idiomMatch",
      "phase": "practice",
      "batchIndex": 1,
      "levels": "1-10",
      "cefr": "A2",
      "quests": [
        {
          "id": "ELT_IDIOMMATCH_L1_PRACTICE_Q1",
          "level": 1,
          "cefr": "A2",
          "phase": "practice",
          "boardTitle": "Check-Ins",
          "pairs": [
            {
              "situation": "Sick mildly",
              "idiom": "under the weather",
              "completedSentence": "I am under the weather.",
              "trapNote": "Means mildly ill."
            },
            {
              "situation": "Easy quiz",
              "idiom": "a piece of cake",
              "completedSentence": "It was a piece of cake.",
              "trapNote": "Means effortless."
            },
            {
              "situation": "Start chatting",
              "idiom": "break the ice",
              "completedSentence": "Let us break the ice.",
              "trapNote": "Means easing tension."
            }
          ],
          "decoyIdiom": "on thin ice",
          "decoyTrapNote": "Means risking trouble.",
          "repairSentenceWords": ["It", "was", "a", "slice", "of", "cake."],
          "brokenWordIndex": 99,
          "fixedWord": "piece",
          "repairExplanation": "Use piece, not slice.",
          "hint": "Check the dessert noun."
        }
      ]
    }
    ''';

    test(
      'clamps brokenWordIndex, tracks pair matches/mismatches, and gates CTA',
      () async {
        final ctrl = IdiomPracticeController(
          level: 1,
          assetLoader: (_) async => practiceJson,
          random: Random(0),
        );
        await ctrl.load();

        final board = ctrl.currentBoard!;
        expect(board.brokenWordIndex, 5); // Clamped safely from 99
        expect(ctrl.isActionEnabled, isFalse);
        expect(ctrl.actionLabel, 'Match Pairs (0/3)');

        // Force a mismatch with decoy
        final decoyIdx = ctrl.idiomChoices.value.indexWhere(
          (c) => c.pairIndex == -1,
        );
        ctrl.selectSituation(0);
        ctrl.selectIdiomChoice(decoyIdx);
        expect(ctrl.boardShakeCount.value, 1);
        expect(ctrl.boardMistakes.value, 1);
        expect(ctrl.trippedPairIndices.value, contains(0));
        expect(ctrl.lastFeedbackWasMatch.value, isFalse);
        expect(ctrl.boardFeedback.value, 'Means risking trouble.');

        // Match all 3 pairs
        for (int p = 0; p < 3; p++) {
          final choiceIdx = ctrl.idiomChoices.value.indexWhere(
            (c) => c.pairIndex == p,
          );
          ctrl.selectSituation(p);
          ctrl.selectIdiomChoice(choiceIdx);
        }
        expect(ctrl.allPairsMatched, isTrue);
        expect(ctrl.actionLabel, 'Tap the Broken Word');
        expect(ctrl.isActionEnabled, isFalse);

        // Tap wrong word then clamped broken word
        ctrl.tapRepairWord(0);
        expect(ctrl.repairShakeCount.value, 1);
        expect(ctrl.isRepairSolved.value, isFalse);

        ctrl.tapRepairWord(5);
        expect(ctrl.isRepairSolved.value, isTrue);
        expect(ctrl.isActionEnabled, isTrue);
        expect(ctrl.actionLabel, 'Start Mastery');

        var completed = false;
        ctrl.advanceBoard(onComplete: () => completed = true);
        expect(completed, isTrue);
        ctrl.dispose();
      },
    );
  });

  group('IdiomMasteryController', () {
    const quest = EliteMasteryQuest(
      id: 'ELT_IDIOMMATCH_L1_MASTERY_Q1',
      subtype: GameSubtype.idiomMatch,
      instruction: 'Connect halves',
      difficulty: 1,
      question: 'Sick mildly?',
      idiom: 'under the weather',
      correctAnswer: 'under the weather',
      sentences: ['under the', 'weather', 'on thin', 'ice', 'over', 'moon'],
      correctOrder: [0, 1],
      speedMultiplier: 1.2,
    );

    test(
      'matches exact halves, updates streak, resets on mismatch/timeout',
      () {
        final ctrl = IdiomMasteryController(random: Random(1));
        ctrl.loadQuest(quest);

        expect(ctrl.durationSeconds.value, 20); // 24 / 1.2 = 20
        expect(ctrl.shuffledHalves.value.length, 6);

        final leftIdx = ctrl.originalIndices.value.indexOf(0);
        final rightIdx = ctrl.originalIndices.value.indexOf(1);
        final decoyIdx = ctrl.originalIndices.value.indexOf(2);

        // Select then deselect first slot
        expect(ctrl.tapHalfTile(leftIdx), LinkEvalOutcome.none);
        expect(ctrl.firstSlotShuffledIdx.value, leftIdx);
        expect(ctrl.tapHalfTile(leftIdx), LinkEvalOutcome.none);
        expect(ctrl.firstSlotShuffledIdx.value, isNull);

        // Wrong pairing
        ctrl.tapHalfTile(leftIdx);
        expect(ctrl.tapHalfTile(decoyIdx), LinkEvalOutcome.mismatched);
        expect(ctrl.comboStreak.value, 0);
        expect(ctrl.shakeCount.value, 1);

        ctrl.clearSlotsForRetry();

        // Correct pairing
        ctrl.tapHalfTile(leftIdx);
        expect(ctrl.tapHalfTile(rightIdx), LinkEvalOutcome.matched);
        expect(ctrl.isStage1Locked.value, isTrue);
        expect(ctrl.comboStreak.value, 1);
        expect(ctrl.lastSolveMs.value, isNotNull);
        expect(ctrl.isFastSolve.value, isTrue);
        expect(ctrl.bestSolveMs.value, ctrl.lastSolveMs.value);

        ctrl.markTimeout();
        expect(ctrl.comboStreak.value, 0);
        ctrl.dispose();
      },
    );

    test(
      'builds safe halves when sentences is null and pauses attempt clock',
      () {
        const minimal = EliteMasteryQuest(
          id: 'FALLBACK_Q1',
          instruction: 'Link',
          difficulty: 1,
          idiom: 'break the ice',
        );
        final ctrl = IdiomMasteryController(random: Random(0));
        ctrl.loadQuest(minimal);
        expect(ctrl.shuffledHalves.value.length, 2);
        ctrl.pauseAttemptClock();
        ctrl.resumeAttemptClock();
        ctrl.dispose();
      },
    );
  });

  group('IdiomWeakMemoryStore', () {
    test(
      'records weak idioms, excludes current board, and marks mastered',
      () async {
        await IdiomWeakMemoryStore.recordWeak(
          const WeakIdiomEntry(
            idiom: 'cut corners',
            sentence: 'Never cut corners on safety.',
            note: 'Avoid shortcuts that risk quality.',
            fromLevel: 7,
          ),
        );
        await IdiomWeakMemoryStore.recordWeak(
          const WeakIdiomEntry(
            idiom: 'under the weather',
            sentence: 'Feeling under the weather.',
            note: 'Mildly sick.',
            fromLevel: 1,
          ),
        );

        final picked = await IdiomWeakMemoryStore.pickNextReview(
          excludeIdioms: {'under the weather'},
        );
        expect(picked?.idiom, 'cut corners');
        expect(picked?.fromLevel, 7);

        await IdiomWeakMemoryStore.markMastered('CUT CORNERS');
        final afterMastery = await IdiomWeakMemoryStore.pickNextReview(
          excludeIdioms: {'under the weather'},
        );
        expect(afterMastery, isNull);
      },
    );
  });

  group('Curriculum JSON Integrity (All 60 Files)', () {
    test('validates Batch 1 real content and Batches 2-20 CEFR schemas', () {
      final dir = Directory('assets/curriculum/elite_mastery');
      final files = dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.contains('idiomMatch_'))
          .toList();
      expect(files.length, 60);

      for (final file in files) {
        final decoded =
            jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
        final batch = decoded['batchIndex'] as int;
        final cefr = decoded['cefr'] as String;
        final expectedCefr = batch <= 4
            ? 'A2'
            : (batch <= 8
                  ? 'B1'
                  : (batch <= 12 ? 'B2' : (batch <= 16 ? 'C1' : 'C2')));
        expect(cefr, expectedCefr, reason: 'Bad CEFR in ${file.path}');

        final quests = decoded['quests'] as List<dynamic>;
        expect(quests, isNotEmpty);
        if (decoded['phase'] == 'practice') {
          expect(quests.length, 20);
        } else {
          expect(quests.length, 30);
        }

        if (batch == 1 && decoded['phase'] == 'mastery') {
          for (final rawQ in quests) {
            final q = rawQ as Map<String, dynamic>;
            final halves = (q['sentences'] as List<dynamic>)
                .map((e) => e.toString())
                .toList();
            final order = (q['correctOrder'] as List<dynamic>)
                .map((e) => (e as num).toInt())
                .toList();
            expect(
              halves.map((s) => s.toLowerCase()).toSet().length,
              6,
              reason: 'Duplicate half in ${q['id']}',
            );
            expect(
              '${halves[order[0]]} ${halves[order[1]]}'.toLowerCase(),
              (q['idiom'] as String).toLowerCase(),
              reason: 'Combined halves mismatch idiom in ${q['id']}',
            );
          }
        }
      }
    });
  });
}
