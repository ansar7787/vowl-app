import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/controllers/contextual_usage_phase_controller.dart';
import 'package:vowl/features/vocabulary/data/models/vocabulary_quest_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ContextualUsagePhaseController & Curriculum Schemas', () {
    test('parses Learn batch 1 JSON with CEFR and 3 scenes per item', () async {
      final raw = File(
        'assets/curriculum/vocabulary/contextualUsage_learn_1_10.json',
      ).readAsStringSync();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      expect(decoded['cefr'], 'A2');

      final quests = (decoded['quests'] as List<dynamic>)
          .cast<Map<String, dynamic>>();
      expect(quests.length, 20);

      final level1 = quests
          .where((q) => q['level'] == 1)
          .map((q) => ContextualUsageLearnItem.fromJson(q))
          .toList();
      expect(level1.length, 2);
      expect(level1.first.cefr, 'A2');
      expect(level1.first.scenes.length, 3);
      expect(level1.first.scenes.last.isTrap, isTrue);
      expect(level1.first.scenes.first.grammarCue, isNotEmpty);
      expect(level1.first.collocations, isNotEmpty);
    });

    test(
      'parses Practice batch 1 JSON with O(1) bucket map and seam challenge',
      () {
        final raw = File(
          'assets/curriculum/vocabulary/contextualUsage_practice_1_10.json',
        ).readAsStringSync();
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        expect(decoded['cefr'], 'A2');

        final quests = (decoded['quests'] as List<dynamic>)
            .cast<Map<String, dynamic>>();
        expect(quests.length, 20);

        final first = ContextualUsagePracticeItem.fromJson(quests.first);
        expect(first.buckets.length, 2);
        expect(first.bucketById['A']?.word, 'DAMAGE');
        expect(first.sortCards.length, 3);
        expect(first.seamChallenge.options, ['damage', 'injure']);
        expect(first.register, isNotEmpty);

        final l10Q2 = ContextualUsagePracticeItem.fromJson(quests.last);
        expect(l10Q2.seamChallenge.requireRecall, isTrue);
      },
    );

    test(
      'Mastery batch 1 JSON parses cleanly through VocabularyQuestModel',
      () {
        final raw = File(
          'assets/curriculum/vocabulary/contextualUsage_mastery_1_10.json',
        ).readAsStringSync();
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        expect(decoded['cefr'], 'A2');

        final quests = (decoded['quests'] as List<dynamic>)
            .cast<Map<String, dynamic>>();
        expect(quests.length, 30);

        final model = VocabularyQuestModel.fromJson(
          quests.first,
          quests.first['id'] as String,
        );
        expect(model.options, ['DAMAGE', 'INJURE']);
        expect(model.correctAnswer, 'DAMAGE');
        expect(model.clueType, 'INJURE');
        expect(model.usageExample, isNotEmpty);
        expect(model.evidenceWords, isNotEmpty);
      },
    );

    test('learn stop exploration gates until all 3 stops visited', () async {
      final ctrl = ContextualUsagePhaseController(level: 1);
      final item = ContextualUsageLearnItem(
        id: 'L1',
        level: 1,
        cefr: 'A2',
        difficulty: 1,
        wordPair: const ['DAMAGE', 'INJURE'],
        headlineRule: 'Rule',
        scenes: const [
          ContextSceneStop(
            sceneLabel: 'S1',
            contextTag: 'T1',
            sentenceBefore: 'A ',
            activeWord: 'damage',
            sentenceAfter: ' B.',
            meaningShift: 'M1',
            whyItWorks: 'W1',
            isTrap: false,
            audioSentence: 'A damage B.',
          ),
          ContextSceneStop(
            sceneLabel: 'S2',
            contextTag: 'T2',
            sentenceBefore: 'C ',
            activeWord: 'injure',
            sentenceAfter: ' D.',
            meaningShift: 'M2',
            whyItWorks: 'W2',
            isTrap: false,
            audioSentence: 'C injure D.',
          ),
          ContextSceneStop(
            sceneLabel: 'Trap',
            contextTag: 'Watch',
            sentenceBefore: 'E ',
            activeWord: 'damage',
            sentenceAfter: ' F.',
            meaningShift: 'M3',
            whyItWorks: 'W3',
            isTrap: true,
            audioSentence: 'E injure F.',
          ),
        ],
        quickMemoryHook: 'Hook',
      );

      await ctrl.loadLearn(initialItems: [item]);
      expect(ctrl.isLearnItemExplored(item), isFalse);

      ctrl.selectStop(1, 3);
      expect(ctrl.isLearnItemExplored(item), isFalse);

      ctrl.selectStop(2, 3);
      expect(ctrl.isLearnItemExplored(item), isTrue);
      ctrl.dispose();
    });

    test(
      'practice sort & seam evaluation triggers coaching and shake',
      () async {
        final ctrl = ContextualUsagePhaseController(level: 1);
        final item = ContextualUsagePracticeItem(
          id: 'P1',
          level: 1,
          cefr: 'A2',
          difficulty: 1,
          wordPair: const ['DAMAGE', 'INJURE'],
          buckets: const [
            ContextBucketRule(id: 'A', word: 'DAMAGE', ruleLabel: 'Objects'),
            ContextBucketRule(id: 'B', word: 'INJURE', ruleLabel: 'People'),
          ],
          sortCards: const [
            ContextSortCard(
              id: 'S1',
              sentence: 'Salt can _____ a bike.',
              correctBucket: 'A',
              clueWord: 'bike',
              wrongBucketCoach: 'Bike is an object.',
            ),
          ],
          seamChallenge: const ContextSeamChallenge(
            beforeBlank: 'Do not ',
            afterBlank: ' yourself.',
            options: ['damage', 'injure'],
            correctWord: 'injure',
            hint: 'Yourself is a person.',
            explanation: 'People get injured.',
          ),
          audioSentence: 'Do not injure yourself.',
        );

        await ctrl.loadPractice(initialItems: [item]);
        expect(ctrl.submitSortBucket(item, 'B'), isFalse);
        expect(ctrl.shakeCount.value, 1);
        expect(ctrl.coachFeedback.value, 'Bike is an object.');
        expect(ctrl.activeSortCards.value.length, 2);
        expect(ctrl.activeSortCards.value.last.isRematch, isTrue);

        expect(ctrl.submitSortBucket(item, 'A'), isTrue);
        expect(ctrl.submitSortBucket(item, 'A'), isTrue);
        expect(ctrl.sortCardIndex.value, 2);

        ctrl.toggleRecallMode();
        expect(ctrl.isRecallMode.value, isTrue);

        expect(ctrl.submitSeamOption(item, 'damage'), isFalse);
        expect(ctrl.shakeCount.value, 2);
        expect(ctrl.isSeamCompleted.value, isFalse);

        expect(ctrl.submitSeamOption(item, 'INJURE'), isTrue);
        expect(ctrl.isSeamCompleted.value, isTrue);
        ctrl.dispose();
      },
    );

    test(
      'weak pairs store records mistakes, reloads ordered list, and clears on review',
      () async {
        SharedPreferences.setMockInitialValues({});
        final store = ContextualUsageWeakPairsStore();
        expect(await store.loadWeakPairs(), isEmpty);

        await store.recordMistake(
          wordPair: const ['DAMAGE', 'INJURE'],
          tip: 'Objects vs bodies',
          exampleSentence: 'Hail can damage roofs.',
        );
        await store.recordMistake(
          wordPair: const ['ROB', 'STEAL'],
          tip: 'Places vs items',
          exampleSentence: 'Someone stole my bag.',
        );
        await store.recordMistake(
          wordPair: const ['ROB', 'STEAL'],
          tip: 'Places vs items',
        );

        final loaded = await store.loadWeakPairs();
        expect(loaded.length, 2);
        expect(loaded.first.pairKey, 'ROB|STEAL');
        expect(loaded.first.missCount, 2);

        await store.markReviewed('DAMAGE|INJURE');
        final afterFirstClear = await store.loadWeakPairs();
        expect(afterFirstClear.length, 1);
        expect(afterFirstClear.first.pairKey, 'ROB|STEAL');

        await store.markReviewed('ROB|STEAL');
        expect(await store.loadWeakPairs(), isEmpty);

        final sceneWithAudio = ContextSceneStop.fromJson(const {
          'sceneLabel': 'Clip',
          'audioAsset': 'audio/sample.mp3',
        });
        expect(sceneWithAudio.audioAsset, 'audio/sample.mp3');
      },
    );

    test(
      'weak pairs store retains high-miss older pairs when capped at 15 entries',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final store = ContextualUsageWeakPairsStore(prefs: prefs);
        final t0 = DateTime.utc(2026, 1, 1);

        for (var i = 0; i < 3; i++) {
          await store.recordMistake(
            wordPair: const ['CHRONIC', 'FREQUENT'],
            tip: 'Persistent vs repeated',
            now: t0.add(Duration(minutes: i)),
          );
        }
        for (var i = 0; i < 16; i++) {
          await store.recordMistake(
            wordPair: ['WORD$i', 'OTHER$i'],
            tip: 'Tip $i',
            now: t0.add(Duration(hours: 1 + i)),
          );
        }

        final retained = await store.loadWeakPairs();
        expect(retained.length, 15);
        expect(retained.first.pairKey, 'CHRONIC|FREQUENT');
        expect(retained.first.missCount, 3);
      },
    );
  });
}
