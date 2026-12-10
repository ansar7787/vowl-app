import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/features/vocabulary/collocations/data/collocation_mistake_vault.dart';
import 'package:vowl/features/vocabulary/collocations/data/collocations_phase_models.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/controllers/collocations_learn_controller.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/controllers/collocations_mastery_controller.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/controllers/collocations_practice_controller.dart';
import 'package:vowl/features/vocabulary/data/models/vocabulary_quest_model.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const learnSample = CollocationLearnItem(
    id: 'L1_Q1',
    level: 1,
    cefr: 'A2',
    topicEmoji: '🚗',
    sceneLabel: 'Morning Commute',
    anchor: 'HEAVY',
    partner: 'TRAFFIC',
    pair: 'heavy traffic',
    sentenceWithSlot: 'We got stuck in ___ traffic.',
    naturalnessTests: [
      CollocationNaturalnessTest(
        word: 'BIG',
        isNatural: false,
        naturalnessScore: 20,
        feedback: 'Clunky translation.',
      ),
      CollocationNaturalnessTest(
        word: 'HEAVY',
        isNatural: true,
        naturalnessScore: 100,
        feedback: '100% natural!',
      ),
    ],
    coreRule: 'Use HEAVY for traffic.',
    siblingPairs: [
      CollocationSiblingPair(pair: 'heavy rain', audioText: 'heavy rain'),
    ],
    textToSpeak: 'We got stuck in heavy traffic.',
  );

  const learnSample2 = CollocationLearnItem(
    id: 'L1_Q2',
    level: 1,
    cefr: 'A2',
    topicEmoji: '⏰',
    sceneLabel: 'Morning Routine',
    anchor: 'SET',
    partner: 'AN ALARM',
    pair: 'set an alarm',
    sentenceWithSlot: 'Did you ___ an alarm?',
    naturalnessTests: [
      CollocationNaturalnessTest(
        word: 'PUT',
        isNatural: false,
        naturalnessScore: 20,
        feedback: 'Use SET for clocks.',
      ),
      CollocationNaturalnessTest(
        word: 'SET',
        isNatural: true,
        naturalnessScore: 100,
        feedback: 'Natural!',
      ),
    ],
    coreRule: 'Use SET for alarms.',
    siblingPairs: [],
    textToSpeak: 'Did you set an alarm?',
  );

  const practiceSample = CollocationPracticeItem(
    id: 'P1_Q1',
    level: 1,
    cefr: 'A2',
    topicEmoji: '💬',
    senderRole: 'Coworker',
    fullPolishedMessage: 'I made a mistake and hit heavy traffic.',
    hint: 'MAKE a mistake + HEAVY traffic.',
    repairs: [
      CollocationRepairTarget(
        flawedPhrase: 'did a mistake',
        prefixText: 'I ',
        suffixText: ' and hit ',
        polishedPhrase: 'made a mistake',
        correctAnchor: 'made',
        anchorChoices: ['made', 'did', 'had'],
        trapFeedback: {'did': 'Mistakes take MADE.'},
        ruleTip: 'Always MAKE a mistake.',
      ),
      CollocationRepairTarget(
        flawedPhrase: 'big traffic',
        prefixText: '',
        suffixText: '.',
        polishedPhrase: 'heavy traffic',
        correctAnchor: 'heavy',
        anchorChoices: ['heavy', 'big', 'strong'],
        trapFeedback: {'big': 'Traffic takes HEAVY.'},
        ruleTip: 'Traffic is HEAVY.',
      ),
    ],
    textToSpeak: 'I made a mistake and hit heavy traffic.',
  );

  const masteryQuest = VocabularyQuest(
    id: 'M1_Q1',
    type: QuestType.vocabulary,
    subtype: GameSubtype.collocations,
    instruction: 'Lock both pairs.',
    difficulty: 1,
    word: 'HEAVY / SET',
    correctAnswer: 'heavy traffic',
    contextSentence: 'We hit ___ ___ on the bridge.',
    usageExample: 'Did you ___ ___ for six?',
    collocations: ['heavy traffic', 'set an alarm'],
    evidenceWords: ['heavy', 'set'],
    options: ['heavy', 'set', 'big', 'traffic', 'an alarm', 'put'],
    hint: 'Traffic = HEAVY; Alarm = SET.',
    nuanceDifference: 'Use HEAVY for congestion and SET for alarms.',
  );

  group('Curriculum JSON & CEFR Verification', () {
    test('batchAssetPath resolves expected 10-level asset paths', () {
      expect(
        CollocationsCurriculumLoader.batchAssetPath('learn', 1),
        'assets/curriculum/vocabulary/collocations_learn_1_10.json',
      );
      expect(
        CollocationsCurriculumLoader.batchAssetPath('practice', 45),
        'assets/curriculum/vocabulary/collocations_practice_41_50.json',
      );
      expect(
        CollocationsCurriculumLoader.batchAssetPath('mastery', 100),
        'assets/curriculum/vocabulary/collocations_mastery_91_100.json',
      );
    });

    test(
      'real Level 1 assets load across Learn, Practice, and Mastery',
      () async {
        final learnItems = await CollocationsCurriculumLoader.loadLearnItems(1);
        expect(learnItems.length, 3);
        expect(learnItems.first.cefr, 'A2');
        expect(learnItems.first.register, 'Travel');
        expect(learnItems.last.register, 'Everyday');
        expect(
          learnItems.first.naturalnessTests.last.alternativePairs,
          isNotEmpty,
        );

        final academicLearn = await CollocationsCurriculumLoader.loadLearnItems(
          5,
        );
        expect(academicLearn.first.register, 'Academic');
        final travelLearn = await CollocationsCurriculumLoader.loadLearnItems(
          8,
        );
        expect(travelLearn.first.register, 'Travel');

        final practiceItems =
            await CollocationsCurriculumLoader.loadPracticeItems(1);
        expect(practiceItems.length, 3);
        expect(practiceItems.first.repairs.length, 2);

        final practiceL5 = await CollocationsCurriculumLoader.loadPracticeItems(
          5,
        );
        expect(practiceL5.first.repairs[1].correctAnchor, 'pass');
        final practiceL6 = await CollocationsCurriculumLoader.loadPracticeItems(
          6,
        );
        expect(practiceL6.first.repairs[0].correctAnchor, 'make');
        final practiceL7 = await CollocationsCurriculumLoader.loadPracticeItems(
          7,
        );
        expect(practiceL7[1].repairs[0].correctAnchor, 'water');

        final masteryRaw = await rootBundle.loadString(
          'assets/curriculum/vocabulary/collocations_mastery_1_10.json',
        );
        final masteryJson = jsonDecode(masteryRaw) as Map<String, dynamic>;
        expect(masteryJson['cefr'], 'A2');
        final firstQuestJson =
            (masteryJson['quests'] as List).first as Map<String, dynamic>;
        final parsed = VocabularyQuestModel.fromJson(firstQuestJson, 'q1');
        expect(parsed.subtype, GameSubtype.collocations);
        expect(parsed.collocations?.length, 2);
        expect(parsed.evidenceWords?.length, 2);
        expect(parsed.options?.length, 6);
      },
    );

    test('placeholder CEFR tags match A2, B1, B2, C1, C2 batches', () async {
      final checks = {
        'collocations_learn_41_50.json': 'B1',
        'collocations_practice_81_90.json': 'B2',
        'collocations_mastery_121_130.json': 'C1',
        'collocations_mastery_191_200.json': 'C2',
      };
      for (final entry in checks.entries) {
        final raw = await rootBundle.loadString(
          'assets/curriculum/vocabulary/${entry.key}',
        );
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        expect(decoded['cefr'], entry.value);
      }
    });
  });

  group('CollocationsLearnController', () {
    test(
      'loads items, handles clunky vs natural tests, and navigates',
      () async {
        final controller = CollocationsLearnController(
          loader: (_) async => [learnSample, learnSample2],
        );
        await controller.load(1);

        expect(controller.isLoading.value, isFalse);
        expect(controller.errorMessage.value, isNull);
        expect(controller.isUnlocked.value, isFalse);

        // Clunky test shakes and stays locked
        controller.testCandidate(learnSample.naturalnessTests.first);
        expect(controller.naturalnessScore.value, 20);
        expect(controller.shakeCount.value, 1);
        expect(controller.isUnlocked.value, isFalse);

        // Natural test unlocks card
        controller.testCandidate(learnSample.naturalnessTests.last);
        expect(controller.naturalnessScore.value, 100);
        expect(controller.isUnlocked.value, isTrue);

        var completed = false;
        controller.nextOrComplete(() => completed = true);
        expect(completed, isFalse);
        expect(controller.currentIndex.value, 1);
        expect(controller.isUnlocked.value, isFalse);

        controller.previous();
        expect(controller.currentIndex.value, 0);

        controller.testCandidate(learnSample.naturalnessTests.last);
        controller.nextOrComplete(() => completed = true);
        controller.testCandidate(learnSample2.naturalnessTests.last);
        controller.nextOrComplete(() => completed = true);
        expect(completed, isTrue);

        controller.dispose();
      },
    );

    test('sets errorMessage when loader throws', () async {
      final controller = CollocationsLearnController(
        loader: (_) async => throw Exception('missing'),
      );
      await controller.load(1);
      expect(controller.isLoading.value, isFalse);
      expect(controller.errorMessage.value, isNotNull);
      controller.dispose();
    });
  });

  group('CollocationsPracticeController', () {
    test('repairs both slots, shows trap coaching, and completes', () async {
      final controller = CollocationsPracticeController(
        loader: (_) async => [practiceSample],
      );
      await controller.load(1);

      expect(controller.activeRepairIndex.value, 0);
      expect(controller.isDrillComplete.value, isFalse);

      controller.chooseAnchor('did');
      expect(controller.trapFeedback.value, 'Mistakes take MADE.');
      expect(controller.shakeCount.value, 1);

      controller.chooseAnchor('made');
      expect(controller.repairedSlots.value, {0});
      expect(controller.activeRepairIndex.value, 1);

      controller.revealHint();
      expect(controller.hintVisible.value, isTrue);

      controller.chooseAnchor('heavy');
      expect(controller.isDrillComplete.value, isTrue);

      var completed = false;
      controller.nextOrComplete(() => completed = true);
      expect(completed, isTrue);

      controller.dispose();
    });
  });

  group('CollocationsMasteryController', () {
    test('locks both sentences in any tile order and increments combo', () {
      final controller = CollocationsMasteryController(random: Random(7));
      controller.loadQuest(masteryQuest);

      expect(controller.poolTiles.value.length, 6);
      expect(controller.targetPairs.length, 2);

      var allLocked = false;
      var mismatchCount = 0;

      // Tap partner then anchor (reverse order) + verify tap-again deselect
      controller.onTileTapped(
        'traffic',
        quest: masteryQuest,
        onAllLocked: () => allLocked = true,
        onMismatch: (_) => mismatchCount++,
      );
      expect(controller.selectedFirstTile.value, 'traffic');
      controller.onTileTapped(
        'traffic',
        quest: masteryQuest,
        onAllLocked: () => allLocked = true,
        onMismatch: (_) => mismatchCount++,
      );
      expect(controller.selectedFirstTile.value, isNull);

      controller.onTileTapped(
        'traffic',
        quest: masteryQuest,
        onAllLocked: () => allLocked = true,
        onMismatch: (_) => mismatchCount++,
      );
      controller.onTileTapped(
        'heavy',
        quest: masteryQuest,
        onAllLocked: () => allLocked = true,
        onMismatch: (_) => mismatchCount++,
      );
      expect(controller.sentence1Locked.value, isTrue);
      expect(controller.activeSentenceIndex.value, 1);
      expect(controller.comboStreak.value, 1);
      expect(allLocked, isFalse);

      // Sentence 2 lock
      controller.onTileTapped(
        'set',
        quest: masteryQuest,
        onAllLocked: () => allLocked = true,
        onMismatch: (_) => mismatchCount++,
      );
      controller.onTileTapped(
        'an alarm',
        quest: masteryQuest,
        onAllLocked: () => allLocked = true,
        onMismatch: (_) => mismatchCount++,
      );
      expect(controller.sentence2Locked.value, isTrue);
      expect(controller.comboStreak.value, 2);
      expect(controller.bestStreak.value, 2);
      expect(controller.sessionXpBonus.value, 30);
      expect(allLocked, isTrue);
      expect(mismatchCount, 0);

      controller.dispose();
    });

    test(
      'mismatch delays 220ms for shake, preserves bestStreak, and eliminates hint trap',
      () async {
        final controller = CollocationsMasteryController(random: Random(1));
        controller.loadQuest(masteryQuest);

        // Build streak x1 first so bestStreak = 1
        controller.onTileTapped(
          'heavy',
          quest: masteryQuest,
          onAllLocked: () {},
          onMismatch: (_) {},
        );
        controller.onTileTapped(
          'traffic',
          quest: masteryQuest,
          onAllLocked: () {},
          onMismatch: (_) {},
        );
        expect(controller.bestStreak.value, 1);

        controller.activateHint(masteryQuest);
        expect(controller.eliminatedHintTiles.value.length, 1);
        expect(controller.statusBanner.value, masteryQuest.nuanceDifference);

        final remainingTrap = [
          'big',
          'put',
        ].firstWhere((t) => !controller.eliminatedHintTiles.value.contains(t));

        String? capturedAttempt;
        controller.onTileTapped(
          'set',
          quest: masteryQuest,
          onAllLocked: () {},
          onMismatch: (a) => capturedAttempt = a,
        );
        controller.onTileTapped(
          remainingTrap,
          quest: masteryQuest,
          onAllLocked: () {},
          onMismatch: (a) => capturedAttempt = a,
        );
        expect(capturedAttempt, isNull);
        expect(controller.isBoardLocked.value, isTrue);
        expect(controller.shakeCount.value, 1);
        expect(controller.comboStreak.value, 0);
        expect(controller.bestStreak.value, 1);

        await Future<void>.delayed(const Duration(milliseconds: 240));
        expect(capturedAttempt, 'set + $remainingTrap');

        const fallbackQuest = VocabularyQuest(
          id: 'FALLBACK',
          type: QuestType.vocabulary,
          subtype: GameSubtype.collocations,
          instruction: 'Pair words',
          difficulty: 1,
          word: 'MAKE',
          correctAnswer: 'make coffee',
          collocations: ['make coffee'],
        );
        final extracted = CollocationsMasteryController.extractTargetPairs(
          fallbackQuest,
        );
        expect(extracted.length, 1);
        expect(extracted.first.anchor, 'make');
        expect(extracted.first.partner, 'coffee');

        controller.dispose();
      },
    );
  });

  group('CollocationMistakeVault', () {
    test(
      'records deduplicated pairs, infers pattern family, and graduates on 2 clean recalls',
      () async {
        final vault = CollocationMistakeVault();
        expect(await vault.loadTrickyPairs(), isEmpty);

        await vault.recordDetailedMistake(
          pair: 'make a decision',
          wrongAttempt: 'did a decision',
        );
        await vault.recordDetailedMistake(
          pair: 'do the dishes',
          wrongAttempt: 'make the dishes',
        );
        var entries = await vault.loadEntries();
        expect(entries.length, 2);
        expect(entries.first.trap, 'make the dishes');
        expect(entries.first.family, 'make vs do');
        expect(CollocationMistakeVault.topWeakFamily(entries), 'make vs do');

        // 1st clean recall keeps entry with streak=1; 2nd clean recall graduates it
        await vault.recordCleanRecall('do the dishes');
        entries = await vault.loadEntries();
        expect(entries.length, 2);
        expect(entries.first.streak, 1);

        await vault.recordCleanRecall('do the dishes');
        entries = await vault.loadEntries();
        expect(entries.length, 1);
        expect(entries.first.pair, 'make a decision');

        await vault.recordMistakes(['set an alarm', 'heavy traffic']);
        for (int i = 0; i < 25; i++) {
          await vault.recordMistake('pair_$i');
        }
        final stored = await vault.loadTrickyPairs();
        expect(stored.length, CollocationMistakeVault.maxStoredPairs);
        expect(stored.first, 'pair_24');

        final afterClear = await vault.clearPair('PAIR_24');
        expect(afterClear.contains('pair_24'), isFalse);
      },
    );
  });

  group('Competitor-Killer Mechanics', () {
    test(
      'Practice spotFirst hides errors until tapped, and spell recall completes without MCQ',
      () async {
        const spotRecallItem = CollocationPracticeItem(
          id: 'SPOT_Q3',
          level: 4,
          cefr: 'A2',
          topicEmoji: '💼',
          senderRole: 'Manager',
          fullPolishedMessage: 'Please take notes and make progress.',
          hint: 'Take notes + make progress.',
          spotFirst: true,
          repairs: [
            CollocationRepairTarget(
              flawedPhrase: 'do notes',
              prefixText: 'Please ',
              suffixText: ' and ',
              polishedPhrase: 'take notes',
              correctAnchor: 'take',
              anchorChoices: ['take', 'do', 'write'],
              trapFeedback: {'do': 'Say TAKE notes.'},
              ruleTip: 'Meetings take notes.',
            ),
            CollocationRepairTarget(
              flawedPhrase: 'do progress',
              prefixText: '',
              suffixText: '.',
              polishedPhrase: 'make progress',
              correctAnchor: 'make',
              anchorChoices: ['make', 'do', 'get'],
              trapFeedback: {'do': 'Advancement takes MAKE.'},
              ruleTip: 'MAKE progress.',
              isRecallSlot: true,
            ),
          ],
          textToSpeak: 'Please take notes and make progress.',
        );

        final controller = CollocationsPracticeController(
          loader: (_) async => [spotRecallItem],
          random: Random(2),
        );
        await controller.load(4);

        expect(controller.activeRepairIndex.value, isNull);
        expect(controller.spottedSlots.value, isEmpty);

        controller.tapNaturalSegment();
        expect(controller.shakeCount.value, 1);
        expect(
          controller.trapFeedback.value,
          contains('already sounds natural'),
        );

        controller.selectRepairSlot(0);
        expect(controller.spottedSlots.value, {0});
        expect(controller.activeRepairIndex.value, 0);
        controller.chooseAnchor('take');

        controller.selectRepairSlot(1);
        expect(controller.recallDraft.value, 'm');
        expect(controller.recallLetterBank.value, containsAll(['a', 'k', 'e']));

        controller.tapRecallLetter('a');
        controller.tapRecallLetter('k');
        controller.tapRecallLetter('e');
        expect(controller.isDrillComplete.value, isTrue);

        controller.dispose();
      },
    );

    test(
      'Mastery L5-10 loads 8-tile pool and supports solving Sentence 2 before Sentence 1',
      () async {
        final raw = await rootBundle.loadString(
          'assets/curriculum/vocabulary/collocations_mastery_1_10.json',
        );
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final quests = decoded['quests'] as List<dynamic>;
        final l5Json = Map<String, dynamic>.from(quests[12] as Map);
        final q5 = VocabularyQuestModel.fromJson(
          l5Json,
          l5Json['id'] as String,
        );
        expect(q5.options?.length, 8);

        final controller = CollocationsMasteryController(random: Random(3));
        controller.loadQuest(q5);
        controller.selectSentence(1);
        expect(controller.activeSentenceIndex.value, 1);

        final p2 = controller.targetPairs[1];
        var locked = false;
        controller.onTileTapped(
          p2.anchor,
          quest: q5,
          onAllLocked: () => locked = true,
          onMismatch: (_) {},
        );
        controller.onTileTapped(
          p2.partner,
          quest: q5,
          onAllLocked: () => locked = true,
          onMismatch: (_) {},
        );
        expect(controller.sentence2Locked.value, isTrue);
        expect(controller.sentence1Locked.value, isFalse);
        expect(controller.activeSentenceIndex.value, 0);
        expect(locked, isFalse);

        final p1 = controller.targetPairs[0];
        controller.onTileTapped(
          p1.anchor,
          quest: q5,
          onAllLocked: () => locked = true,
          onMismatch: (_) {},
        );
        controller.onTileTapped(
          p1.partner,
          quest: q5,
          onAllLocked: () => locked = true,
          onMismatch: (_) {},
        );
        expect(locked, isTrue);
        controller.dispose();
      },
    );
  });
}
