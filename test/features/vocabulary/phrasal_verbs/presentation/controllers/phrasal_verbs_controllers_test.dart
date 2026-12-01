import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_models.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/controllers/phrasal_verbs_learn_controller.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/controllers/phrasal_verbs_mastery_controller.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/controllers/phrasal_verbs_practice_controller.dart';

void main() {
  group('PhrasalVerbsLearnController', () {
    final sampleItems = [
      const PhrasalLearnItem(
        id: 'L1_Q1',
        level: 1,
        cefr: 'A2',
        topicEmoji: '⏰',
        verb: 'WAKE',
        targetParticle: 'UP',
        word: 'WAKE UP',
        pronunciationTip: 'wake UP',
        formalEquivalent: 'awaken',
        separable: true,
        timelineParticles: [
          TimelineParticleOption(
            particle: 'OUT',
            phrase: 'WAKE OUT',
            isTarget: false,
            beforeEmoji: '🤔',
            beforeLabel: 'Before',
            afterEmoji: '🚫',
            afterLabel: 'After',
            meaning: 'Unused',
            example: 'Unused',
            textToSpeak: 'Unused',
          ),
          TimelineParticleOption(
            particle: 'UP',
            phrase: 'WAKE UP',
            isTarget: true,
            beforeEmoji: '😴',
            beforeLabel: 'Asleep',
            afterEmoji: '👀',
            afterLabel: 'Alert',
            meaning: 'Stop sleeping',
            example: 'Wake up early.',
            textToSpeak: 'Wake up. Wake up early.',
          ),
        ],
        physicalVsIdiom: PhysicalVsIdiomBridge(
          physical: 'Open eyes',
          idiom: 'Realize truth',
        ),
        splitDemo: SeparabilityDemo(
          nounLabel: 'your brother',
          pronounLabel: 'him',
          nounSplit: 'Wake your brother up.',
          nounTogether: 'Wake up your brother.',
          pronounValid: 'Wake him up.',
          pronounInvalid: 'Wake up him.',
          rule: 'Pronouns split.',
        ),
        commonMistake: CommonMistakeNote(
          wrong: 'Wake up him',
          right: 'Wake him up',
          why: 'Split pronouns',
        ),
      ),
      const PhrasalLearnItem(
        id: 'L1_Q2',
        level: 1,
        cefr: 'A2',
        topicEmoji: '🧥',
        verb: 'PUT',
        targetParticle: 'ON',
        word: 'PUT ON',
        pronunciationTip: 'put ON',
        formalEquivalent: 'wear',
        separable: true,
        timelineParticles: [
          TimelineParticleOption(
            particle: 'ON',
            phrase: 'PUT ON',
            isTarget: true,
            beforeEmoji: '🥶',
            beforeLabel: 'Cold',
            afterEmoji: '🧥',
            afterLabel: 'Warm',
            meaning: 'Wear clothes',
            example: 'Put it on.',
            textToSpeak: 'Put it on.',
          ),
        ],
        physicalVsIdiom: PhysicalVsIdiomBridge(
          physical: 'Put clothes on',
          idiom: 'Put on a show',
        ),
        splitDemo: SeparabilityDemo(
          nounLabel: 'your coat',
          pronounLabel: 'it',
          nounSplit: 'Put your coat on.',
          nounTogether: 'Put on your coat.',
          pronounValid: 'Put it on.',
          pronounInvalid: 'Put on it.',
          rule: 'Split it',
        ),
        commonMistake: CommonMistakeNote(
          wrong: 'Put on it',
          right: 'Put it on',
          why: 'Split pronouns',
        ),
      ),
    ];

    test(
      'loads items, defaults to target particle, speaks on scrub, navigates',
      () async {
        final spoken = <String>[];
        final controller = PhrasalVerbsLearnController(
          customLoader: (_) async => sampleItems,
          customSpeak: spoken.add,
        );

        await controller.load(1);

        expect(controller.isLoading.value, isFalse);
        expect(controller.errorMessage.value, isNull);
        expect(controller.selectedParticleIndex.value, 1);

        controller.selectParticle(0);
        expect(controller.selectedParticleIndex.value, 0);
        expect(spoken, ['Unused']);

        controller.toggleIdiomMode(true);
        expect(controller.showIdiomMode.value, isTrue);

        controller.setSplitMode(LearnSplitMode.pronoun);
        expect(controller.splitMode.value, LearnSplitMode.pronoun);

        controller.togglePronounTrap();
        expect(controller.showPronounTrap.value, isTrue);

        expect(controller.nextVerb(), isTrue);
        expect(controller.currentIndex.value, 1);
        expect(controller.showIdiomMode.value, isFalse);

        expect(controller.nextVerb(), isFalse);
        controller.previousVerb();
        expect(controller.currentIndex.value, 0);

        controller.dispose();
      },
    );

    test('sets user-friendly error message when loader throws', () async {
      final controller = PhrasalVerbsLearnController(
        customLoader: (_) async => throw Exception('missing'),
      );
      await controller.load(5);
      expect(controller.isLoading.value, isFalse);
      expect(controller.errorMessage.value, isNotNull);
      controller.dispose();
    });
  });

  group('PhrasalVerbsPracticeController', () {
    const domino = ActionDominoExercise(
      id: 'P1',
      level: 1,
      cefr: 'A2',
      word: 'WAKE UP',
      hint: 'Rise from sleep',
      triggerEmoji: '⏰',
      trigger: 'Alarm rings',
      outcome: 'Alert',
      verb: 'WAKE',
      candidates: [
        DominoCandidate(
          particle: 'OUT',
          phrase: 'WAKE OUT',
          isCorrect: false,
          feedback: 'Wrong particle',
        ),
        DominoCandidate(
          particle: 'UP',
          phrase: 'WAKE UP',
          isCorrect: true,
          feedback: 'Great!',
        ),
      ],
      textToSpeak: 'Wake up early.',
    );

    const nounSplit = SplitOrStickExercise(
      id: 'P2',
      level: 2,
      cefr: 'A2',
      word: 'TURN ON',
      hint: 'Both tracks work',
      pill: 'the lamp',
      isPronoun: false,
      sentencePrefix: 'Please',
      verb: 'turn',
      particle: 'on',
      sentenceSuffix: 'now.',
      validTracks: {'split', 'together'},
      splitFeedback: 'Split works!',
      togetherFeedback: 'Together works!',
    );

    const inseparable = SplitOrStickExercise(
      id: 'P3',
      level: 8,
      cefr: 'A2',
      word: 'LOOK AFTER',
      hint: 'Inseparable',
      pill: 'it',
      isPronoun: true,
      sentencePrefix: 'Please',
      verb: 'look',
      particle: 'after',
      sentenceSuffix: 'today.',
      validTracks: {'together'},
      splitFeedback: 'Never split look after!',
      togetherFeedback: 'Correct!',
    );

    const pair = DailyPairExercise(
      id: 'P4',
      level: 1,
      cefr: 'A2',
      word: 'WAKE UP / GET UP',
      hint: 'Both use UP',
      title: 'Morning',
      step1Cue: 'Eyes open',
      step1Verb: 'WAKE',
      step1Target: 'UP',
      step1Options: ['UP', 'OFF'],
      step2Cue: 'Leave bed',
      step2Verb: 'GET',
      step2Target: 'UP',
      step2Options: ['UP', 'ON'],
      explanation: 'Done!',
    );

    test(
      'handles domino, 2/2 noun split, 1/1 inseparable, and dailyPair',
      () async {
        final spoken = <String>[];
        final controller = PhrasalVerbsPracticeController(
          customLoader: (_) async => [domino, nounSplit, inseparable, pair],
          customSpeak: spoken.add,
        );

        await controller.load(1);

        // 1. Domino
        controller.selectDominoCandidate(domino.candidates[0]);
        expect(controller.isSolved.value, isFalse);
        expect(controller.shakeCount.value, 1);

        controller.selectDominoCandidate(domino.candidates[1]);
        expect(controller.isSolved.value, isTrue);
        expect(spoken.last, 'Wake up early.');

        // 2. Noun split requires BOTH tracks (2/2)
        expect(controller.nextExercise(), isTrue);
        controller.trySplitTrack('split');
        expect(controller.foundSplitTracks.value, {'split'});
        expect(controller.isSolved.value, isFalse);
        controller.trySplitTrack('together');
        expect(controller.foundSplitTracks.value, {'split', 'together'});
        expect(controller.isSolved.value, isTrue);

        // 3. Inseparable rejects split and accepts together (1/1)
        expect(controller.nextExercise(), isTrue);
        controller.trySplitTrack('split');
        expect(controller.isSolved.value, isFalse);
        expect(controller.lastRejectedTrack.value, 'split');
        expect(controller.shakeCount.value, 2);

        controller.trySplitTrack('together');
        expect(controller.isSolved.value, isTrue);

        // 4. Daily Pair requires both steps
        expect(controller.nextExercise(), isTrue);
        controller.selectPairStep(1, 'OFF');
        expect(controller.step1Choice.value, isNull);
        expect(controller.shakeCount.value, 3);

        controller.selectPairStep(1, 'UP');
        expect(controller.isSolved.value, isFalse);
        controller.selectPairStep(2, 'UP');
        expect(controller.isSolved.value, isTrue);
        expect(controller.nextExercise(), isFalse);

        controller.dispose();
      },
    );
  });

  group('PhrasalVerbsMasteryController', () {
    test(
      'prepares Stage 2 once, alternates opposite for Q2, and supports fallback',
      () {
        final controller = PhrasalVerbsMasteryController(random: Random(42));

        const q1 = VocabularyQuest(
          id: 'VOC_PHRASALVERBS_L1_Q1',
          type: QuestType.vocabulary,
          subtype: GameSubtype.phrasalVerbs,
          instruction: 'Snap',
          difficulty: 1,
          word: 'WAKE',
          correctAnswer: 'UP',
          options: ['UP', 'ON', 'OUT', 'OVER'],
          correctAnswerIndex: 0,
          collocations: ['wake me up'],
          wrongCollocations: ['wake up me'],
          antonyms: ['stay asleep'],
        );

        controller.prepareForQuest(q1);
        final initialOrder = List<String>.from(controller.stage2Options.value);
        expect(controller.stage2CorrectOption.value, 'wake me up');
        expect(initialOrder, containsAll(['wake me up', 'wake up me']));

        // Repeated call for same quest ID does not reshuffle
        controller.prepareForQuest(q1);
        expect(controller.stage2Options.value, initialOrder);

        // Q2 prefers opposite reverse
        const q2 = VocabularyQuest(
          id: 'VOC_PHRASALVERBS_L1_Q2',
          type: QuestType.vocabulary,
          subtype: GameSubtype.phrasalVerbs,
          instruction: 'Snap',
          difficulty: 1,
          word: 'TURN',
          correctAnswer: 'OFF',
          options: ['OFF', 'ON', 'UP', 'DOWN'],
          correctAnswerIndex: 0,
          antonyms: ['turn on'],
        );

        controller.prepareForQuest(q2);
        expect(controller.stage2CorrectOption.value, 'turn on');
        expect(
          controller.stage2Options.value,
          containsAll(['turn on', 'turn off']),
        );

        controller.recordStage2Win('turn on');
        expect(controller.comboStreak.value, 1);
        controller.recordMistake();
        expect(controller.comboStreak.value, 0);

        // Fallback when collocations and antonyms are missing
        const q3 = VocabularyQuest(
          id: 'VOC_PHRASALVERBS_L1_Q3',
          type: QuestType.vocabulary,
          subtype: GameSubtype.phrasalVerbs,
          instruction: 'Snap',
          difficulty: 1,
          word: 'PUT',
          correctAnswer: 'ON',
        );
        controller.prepareForQuest(q3);
        expect(controller.stage2CorrectOption.value, 'put it on');
        expect(
          controller.stage2Options.value,
          containsAll(['put it on', 'put on it']),
        );

        controller.dispose();
      },
    );
  });
}
