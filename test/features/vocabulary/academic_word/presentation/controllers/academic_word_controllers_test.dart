import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/features/vocabulary/academic_word/data/academic_word_progress_store.dart';
import 'package:vowl/features/vocabulary/academic_word/data/academic_word_repository.dart';
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_models.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/controllers/academic_word_learn_controller.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/controllers/academic_word_mastery_controller.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/controllers/academic_word_practice_controller.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

void main() {
  group('AcademicWordLearnController', () {
    final sampleItems = [
      const AcademicLearnItem(
        id: 'L1_1',
        level: 1,
        cefr: 'A2',
        word: 'METHOD',
        phonetic: '/ˈmeθ.əd/',
        partOfSpeech: 'noun',
        syllables: ['METH', 'od'],
        stressIndex: 0,
        academicField: 'Science',
        definition: 'A planned way of doing something.',
        logicStrip: AcademicLogicStrip(
          subject: 'Chemists',
          action: 'used a METHOD',
          target: 'for testing water',
          subjectRole: 'Actor',
          actionRole: 'Procedure',
          targetRole: 'Goal',
        ),
        grammarFrame: 'method for + -ing',
        exampleSentence: 'Chemists used a clear method for testing water.',
        familyWords: ['methodical (adj.)'],
        lookalikeContrast: AcademicLookalikeContrast(
          confusableWord: 'RESULT',
          differenceSummary: 'Steps vs outcome.',
          quickCheckQuestion: 'Which names the steps?',
          quickCheckOptions: ['METHOD', 'RESULT'],
          quickCheckAnswerIndex: 0,
          quickCheckExplanation: 'Steps = METHOD.',
        ),
        commonMistake: 'Avoid method to doing.',
        nativeTip: 'Common in lab reports.',
      ),
      const AcademicLearnItem(
        id: 'L1_2',
        level: 1,
        cefr: 'A2',
        word: 'RESULT',
        phonetic: '/rɪˈzʌlt/',
        partOfSpeech: 'noun',
        syllables: ['re', 'SULT'],
        stressIndex: 1,
        academicField: 'Education',
        definition: 'An outcome caused by an earlier action.',
        logicStrip: AcademicLogicStrip(
          subject: 'Scores',
          action: 'were the RESULT',
          target: 'of practice',
          subjectRole: 'Outcome',
          actionRole: 'Link',
          targetRole: 'Cause',
        ),
        grammarFrame: 'result of + noun',
        exampleSentence: 'Higher scores were the result of daily reading.',
        familyWords: ['resulting (adj.)'],
        lookalikeContrast: AcademicLookalikeContrast(
          confusableWord: 'REASON',
          differenceSummary: 'Outcome vs cause.',
          quickCheckQuestion: 'Which is the final score?',
          quickCheckOptions: ['REASON', 'RESULT'],
          quickCheckAnswerIndex: 1,
          quickCheckExplanation: 'Final score = RESULT.',
        ),
        commonMistake: 'Use result IN for effects.',
        nativeTip: 'Great for summaries.',
      ),
    ];

    test('loads items, manages strip/tab/check state, and navigates', () async {
      final controller = AcademicWordLearnController(
        loader: (_) async => sampleItems,
      );
      addTearDown(controller.dispose);

      await controller.load(1);
      expect(controller.isLoading.value, isFalse);
      expect(controller.errorMessage.value, isNull);
      expect(controller.currentItem?.word, 'METHOD');

      controller.selectStripSlot(0);
      expect(controller.activeStripSlot.value, 0);

      controller.selectLensTab(1);
      expect(controller.activeLensTab.value, 1);

      controller.submitQuickCheck(0);
      expect(controller.quickCheckSelected.value, 0);

      controller.nextWord();
      expect(controller.currentIndex.value, 1);
      expect(controller.currentItem?.word, 'RESULT');
      expect(controller.activeLensTab.value, 0);
      expect(controller.quickCheckSelected.value, isNull);

      controller.previousWord();
      expect(controller.currentIndex.value, 0);
    });

    test('sets errorMessage when loader throws', () async {
      final controller = AcademicWordLearnController(
        loader: (_) async => throw Exception('missing'),
      );
      addTearDown(controller.dispose);

      await controller.load(1);
      expect(controller.isLoading.value, isFalse);
      expect(controller.errorMessage.value, isNotNull);
    });
  });

  group('AcademicWordPracticeController', () {
    final exercises = <AcademicPracticeExercise>[
      const CasePairingExercise(
        word: 'METHOD',
        academicField: 'Science',
        phonetic: '/ˈmeθ.əd/',
        question: 'Match each noun:',
        hint: 'Steps vs outcome',
        scenarioA: 'Five numbered steps.',
        scenarioB: 'Total loaves sold.',
        wordChips: ['METHOD', 'RESULT'],
        correctMapping: {'A': 'METHOD', 'B': 'RESULT'},
        feedbackCorrect: 'Great match!',
        feedbackWrong: 'Swap them.',
      ),
      const ClauseSkeletonExercise(
        word: 'RESULT',
        academicField: 'Education',
        phonetic: '/rɪˈzʌlt/',
        question: 'Build the sentence:',
        hint: 'Start with outcome.',
        anchorConnector: 'as a result of',
        orderedChunks: ['Scores rose', 'as a result of', 'daily', 'reading.'],
        targetChunkIndex: 1,
        explanation: 'Clean cause-effect.',
      ),
      const LogicRadarExercise(
        word: 'COMPARE',
        academicField: 'Business',
        phonetic: '/kəmˈpeər/',
        question: 'Spot and fix:',
        hint: 'Find the contradictory verb.',
        tokens: [
          RadarToken(text: 'Managers', isAcademic: false, isFlawed: false),
          RadarToken(text: 'HIDE', isAcademic: true, isFlawed: true),
          RadarToken(text: 'prices.', isAcademic: false, isFlawed: false),
        ],
        flawedWord: 'HIDE',
        repairOptions: ['COMPARE', 'REPEAT'],
        correctRepair: 'COMPARE',
        feedbackPerOption: ['Fixed!', 'Not repeat.'],
      ),
    ];

    test(
      'runs CasePairing, ClauseSkeleton, and LogicRadar end-to-end',
      () async {
        final controller = AcademicWordPracticeController(
          loader: (_) async => exercises,
        );
        addTearDown(controller.dispose);

        await controller.load(1);
        expect(controller.currentExercise, isA<CasePairingExercise>());

        // Wrong pairing first
        controller.selectChip('RESULT');
        controller.assignScenario('A');
        controller.selectChip('METHOD');
        controller.assignScenario('B');
        expect(controller.canCheckCurrent, isTrue);
        expect(controller.checkAnswer(), isFalse);
        expect(controller.feedbackMessage.value, 'Swap them.');

        // Retry & solve pairing
        controller.retryCurrentExercise();
        controller.selectChip('METHOD');
        controller.assignScenario('A');
        controller.selectChip('RESULT');
        controller.assignScenario('B');
        expect(controller.checkAnswer(), isTrue);

        // Advance to ClauseSkeleton
        controller.nextExercise();
        final skeleton = controller.currentExercise as ClauseSkeletonExercise;
        expect(
          controller.shuffledChunks.value,
          isNot(equals(skeleton.orderedChunks)),
        );

        for (final expectedChunk in skeleton.orderedChunks) {
          final shuffledIdx = controller.shuffledChunks.value.indexOf(
            expectedChunk,
          );
          controller.tapAvailableChunk(shuffledIdx);
        }
        expect(controller.checkAnswer(), isTrue);

        // Advance to LogicRadar
        controller.nextExercise();
        expect(controller.tapRadarToken(0), isFalse);
        expect(controller.wrongTokenNudge.value, isTrue);
        expect(controller.tapRadarToken(1), isTrue);
        expect(controller.flawSpotted.value, isTrue);
        controller.selectRepairOption('COMPARE');
        expect(controller.checkAnswer(), isTrue);
      },
    );
  });

  group('AcademicWordMasteryController', () {
    const quest = VocabularyQuest(
      id: 'M_Q1',
      type: QuestType.vocabulary,
      subtype: GameSubtype.academicWord,
      instruction: 'Snap & review',
      difficulty: 1,
      word: 'METHOD',
      passage: 'A faster [TARGET] helps.',
      options: ['METHOD', 'RUMOR', 'ACCIDENT', 'EXCUSE'],
      correctAnswer: 'METHOD',
      correctAnswerIndex: 0,
      wrongCollocations: [
        'Follow a method to forgetting rules.',
        'FLAWED',
        'Use method for + -ing.',
      ],
    );

    test(
      'handles hint elimination, Stage 1 lock, Stage 2 verdict & streak',
      () {
        final controller = AcademicWordMasteryController();
        addTearDown(controller.dispose);

        controller.applyHintElimination(quest);
        expect(controller.eliminatedOptionIndex.value, 1);

        // Stage 1 miss resets streak
        expect(controller.submitStage1Option(2, quest), isFalse);
        expect(controller.stage1Locked.value, isFalse);
        expect(controller.comboStreak.value, 0);

        // Stage 1 hit locks & opens Stage 2
        expect(controller.submitStage1Option(0, quest), isTrue);
        expect(controller.stage1Locked.value, isTrue);

        // Stage 2 flawed claim -> choosing false (Flag Flaw) passes
        expect(controller.submitStage2Verdict(false, quest), isTrue);
        expect(controller.answeredInStage2.value, isTrue);
        expect(controller.comboStreak.value, 1);
        expect(controller.multiplier, 1);

        controller.resetForQuestion();
        expect(controller.stage1Locked.value, isFalse);
        expect(controller.comboStreak.value, 1);

        // Increment streak to tier 2 & tier 3
        controller.submitStage1Option(0, quest);
        controller.submitStage2Verdict(false, quest);
        expect(controller.multiplier, 2);

        controller.resetForQuestion();
        controller.submitStage1Option(0, quest);
        controller.submitStage2Verdict(false, quest);
        expect(controller.multiplier, 3);

        controller.resetForQuestion();
        controller.toggleBlindRecall();
        expect(controller.blindRecallMode.value, isTrue);
        expect(controller.submitStage1Word('RUMOR', quest), isFalse);
        expect(controller.submitStage1Word('method', quest), isTrue);
        expect(controller.stage1Locked.value, isTrue);

        controller.resetForQuestion();
        controller.applyAdaptiveStage1Defaults(quest, isWeakTarget: true);
        expect(controller.blindRecallMode.value, isTrue);
        controller.toggleListenOnly();
        expect(controller.listenOnlyMode.value, isTrue);
      },
    );
  });

  group('AcademicWordProgressStore & cross-level SRS', () {
    test(
      'persists weak-word SRS schedule and advances EditorialRank on clean verdicts',
      () async {
        SharedPreferences.setMockInitialValues({});
        final store = AcademicWordProgressStore();
        await store.load();

        expect(store.rank, EditorialRank.deskIntern);
        expect(store.isWeakWord('METHOD'), isFalse);

        await store.recordMiss('METHOD', 1, nowMs: 1000);
        expect(store.isWeakWord('METHOD'), isTrue);
        await store.recordMiss('METHOD', 1, nowMs: 2000);
        expect(store.dueWeakWords(2000).single.word, 'METHOD');

        // Auto-injects due weak word from Level 1 into Level 2 Learn & Practice
        final repo = AssetAcademicWordRepository(
          assetLoader: (p) async => File(p).readAsStringSync(),
        );
        final learnCtrl = AcademicWordLearnController(repository: repo);
        final practiceCtrl = AcademicWordPracticeController(repository: repo);
        await learnCtrl.load(2, progressStore: store);
        await practiceCtrl.load(2, progressStore: store);

        expect(learnCtrl.items.value.length, 4);
        expect(learnCtrl.items.value.first.word, 'METHOD');
        expect(learnCtrl.items.value.first.isReviewTarget, isTrue);

        expect(practiceCtrl.exercises.value.length, 4);
        expect(practiceCtrl.exercises.value.first.word, 'METHOD');
        expect(practiceCtrl.reviewWords.value.contains('method'), isTrue);
        learnCtrl.dispose();
        practiceCtrl.dispose();

        // 10 clean clears -> Builder rank
        for (var i = 1; i <= 10; i++) {
          await store.recordCleanVerdict('DATA', i);
        }
        expect(store.rank, EditorialRank.juniorReviewer);
        expect(store.bestStreak.value, 10);

        final reloaded = AcademicWordProgressStore();
        await reloaded.load();
        expect(reloaded.rank, EditorialRank.juniorReviewer);
        expect(reloaded.isWeakWord('METHOD'), isTrue);
        store.dispose();
        reloaded.dispose();
      },
    );

    test('AcademicWordProgressStore recovers cleanly from corrupt weak JSON', () async {
      SharedPreferences.setMockInitialValues({
        'academic_word_weak_srs_v1': '{broken-json',
        'academic_word_clean_clears_v1': 4,
        'academic_word_best_streak_v1': 2,
      });
      final corruptStore = AcademicWordProgressStore();
      await corruptStore.load();
      expect(corruptStore.weakWords.value, isEmpty);
      expect(corruptStore.totalCleanClears.value, 4);
      expect(corruptStore.bestStreak.value, 2);
      corruptStore.dispose();
    });
  });
}
