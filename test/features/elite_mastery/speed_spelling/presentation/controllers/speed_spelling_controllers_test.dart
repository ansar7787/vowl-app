import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/features/elite_mastery/data/models/elite_mastery_quest_model.dart';
import 'package:vowl/features/elite_mastery/domain/entities/elite_mastery_quest.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/controllers/speed_spelling_learn_controller.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/controllers/speed_spelling_mastery_controller.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/controllers/speed_spelling_practice_controller.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/controllers/speed_spelling_stats_store.dart';

void main() {
  group('60-File Curriculum JSON & CEFR Integrity', () {
    String expectedCefrForBatch(int batch) {
      if (batch <= 4) return 'A2';
      if (batch <= 8) return 'B1';
      if (batch <= 12) return 'B2';
      if (batch <= 16) return 'C1';
      return 'C2';
    }

    test(
      'all 60 speedSpelling JSON files exist with exact CEFR and 30 quests',
      () {
        const phases = ['learn', 'practice', 'mastery'];
        for (final phase in phases) {
          for (var batch = 1; batch <= 20; batch++) {
            final start = (batch - 1) * 10 + 1;
            final end = batch * 10;
            final file = File(
              'assets/curriculum/elite_mastery/speedSpelling_${phase}_${start}_$end.json',
            );
            expect(file.existsSync(), isTrue, reason: 'Missing ${file.path}');
            final decoded =
                jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
            final expectedCefr = expectedCefrForBatch(batch);
            expect(decoded['cefr'], expectedCefr);
            expect(decoded['phase'], phase);
            final quests = (decoded['quests'] as List)
                .cast<Map<String, dynamic>>();
            expect(quests.length, 30);

            for (final q in quests) {
              expect(q['cefr'], expectedCefr);
              if (phase == 'mastery') {
                final model = EliteMasteryQuestModel.fromJson(q);
                expect(model.subtype, GameSubtype.speedSpelling);
                expect(model.interactionType, InteractionType.typing);
                expect(model.word, isNotNull);
                expect(RegExp(r'^[a-zA-Z]+$').hasMatch(model.word!), isTrue);
              }
            }
          }
        }
      },
    );

    test('real 1_10 JSONs pass pedagogical & structural invariants', () {
      final learnMap =
          jsonDecode(
                File(
                  'assets/curriculum/elite_mastery/speedSpelling_learn_1_10.json',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>;
      for (final raw
          in (learnMap['quests'] as List).cast<Map<String, dynamic>>()) {
        final item = SpeedSpellingLearnItem.fromJson(raw, fallbackLevel: 1);
        final joined = item.patternGroups.map((g) => g.letters).join();
        expect(joined, item.word);
        expect(item.partOfSpeech, isNotEmpty);
        expect(item.syllables.join(), item.word);
        expect(item.shutterPrompt.choices, contains(item.shutterPrompt.answer));
        expect(
          item.shutterPrompt.choices.toSet().length,
          item.shutterPrompt.choices.length,
        );
      }

      final practiceMap =
          jsonDecode(
                File(
                  'assets/curriculum/elite_mastery/speedSpelling_practice_1_10.json',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>;
      for (final raw
          in (practiceMap['quests'] as List).cast<Map<String, dynamic>>()) {
        final item = SpeedSpellingPracticeItem.fromJson(raw, fallbackLevel: 1);
        final joined = item.soundBeats.map((b) => b.targetChunk).join();
        expect(joined, item.word);
        final remainingPool = List<String>.from(item.chunkPool);
        for (final beat in item.soundBeats) {
          expect(beat.soundExample, isNotEmpty);
          expect(beat.soundExample.toLowerCase(), isNot(item.word));
          final matchIdx = remainingPool.indexOf(beat.targetChunk);
          expect(
            matchIdx,
            isNonNegative,
            reason:
                'Chunk "${beat.targetChunk}" missing/exhausted in ${item.id}',
          );
          remainingPool.removeAt(matchIdx);
        }
      }
    });
  });

  group('SpeedSpellingLearnController', () {
    late SpeedSpellingLearnController controller;

    setUp(() {
      controller = SpeedSpellingLearnController();
    });

    tearDown(() {
      controller.dispose();
    });

    test(
      'loads curriculum, toggles shutter, and tracks recall check',
      () async {
        final rawJson = File(
          'assets/curriculum/elite_mastery/speedSpelling_learn_1_10.json',
        ).readAsStringSync();

        await controller.loadCurriculum(
          level: 1,
          assetLoader: (_) async => rawJson,
        );

        expect(controller.isLoading.value, isFalse);
        expect(controller.items.value.length, 3);
        expect(controller.currentItem!.word, 'pen');
        expect(controller.currentItem!.relatedWords, isNotEmpty);

        controller.toggleAudioSpeed();
        expect(controller.isSlowAudio.value, isTrue);

        controller.toggleShutter();
        expect(controller.isShutterClosed.value, isTrue);

        controller.answerShutterPrompt('a');
        expect(controller.isShutterCorrect.value, isFalse);
        expect(controller.shutterShakeCount.value, 1);

        controller.answerShutterPrompt('e');
        expect(controller.isShutterCorrect.value, isTrue);
        expect(controller.isShutterClosed.value, isFalse);
        expect(
          controller.recalledIds.value,
          contains(controller.currentItem!.id),
        );

        var finished = false;
        controller.next(() => finished = true);
        expect(finished, isFalse);
        expect(controller.currentIndex.value, 1);
        controller.previous();
        expect(controller.currentIndex.value, 0);
      },
    );

    test('sets errorMessage when asset load throws', () async {
      await controller.loadCurriculum(
        level: 1,
        assetLoader: (_) async => throw Exception('missing'),
      );
      expect(controller.isLoading.value, isFalse);
      expect(controller.errorMessage.value, isNotNull);
    });
  });

  group('SpeedSpellingPracticeController', () {
    late SpeedSpellingPracticeController controller;

    setUp(() {
      controller = SpeedSpellingPracticeController();
    });

    tearDown(() {
      controller.dispose();
    });

    test(
      'locks correct beats and bounces only mismatched beat with coaching',
      () async {
        final rawJson = File(
          'assets/curriculum/elite_mastery/speedSpelling_practice_1_10.json',
        ).readAsStringSync();

        await controller.loadCurriculum(
          level: 1,
          assetLoader: (_) async => rawJson,
        );

        final item = controller.currentItem!;
        expect(item.word, 'pen');
        expect(item.confusableTrap, 'pan vs. pen');
        expect(item.completedSentence, 'Sign your name with a black pen.');

        // Find indices in chunkPool: 'p', 'e', 'n', trap 'a'
        final pIdx = item.chunkPool.indexOf('p');
        final aIdx = item.chunkPool.indexOf('a');
        final eIdx = item.chunkPool.indexOf('e');
        final nIdx = item.chunkPool.indexOf('n');

        controller.tapPoolChunk(pIdx);
        controller.tapPoolChunk(aIdx); // wrong middle vowel
        controller.tapPoolChunk(nIdx);
        expect(controller.isAllBeatsFilled, isTrue);

        controller.checkAnswer();
        expect(controller.isVerifiedCorrect.value, isFalse);
        expect(controller.shakeCount.value, 1);
        expect(controller.lockedCorrectBeats.value, containsAll([0, 2]));
        expect(controller.highlightedWrongBeats.value, equals({1}));
        expect(controller.placedPoolIndices.value[1], isNull);
        expect(controller.coachingNote.value, isNotEmpty);

        // Repair beat 1 with 'e'
        controller.tapPoolChunk(eIdx);
        controller.checkAnswer();
        expect(controller.isVerifiedCorrect.value, isTrue);
        expect(controller.coachingNote.value, isNull);
      },
    );
  });

  group('SpeedSpellingMasteryController', () {
    late SpeedSpellingMasteryController controller;

    setUp(() {
      controller = SpeedSpellingMasteryController();
    });

    tearDown(() {
      controller.dispose();
    });

    test('supports reusable double letters, undo, hint lock, and streaks', () {
      const quest = EliteMasteryQuest(
        id: 'Q_MISS',
        instruction: 'Listen and spell fast.',
        difficulty: 1,
        subtype: GameSubtype.speedSpelling,
        interactionType: InteractionType.typing,
        word: 'miss',
        correctAnswer: 'miss',
        options: ['z', 'c'],
        speedMultiplier: 1.2,
      );

      controller.configureForQuest(quest);
      expect(controller.slots.value.length, 4);
      expect(controller.durationForQuest(quest).inMilliseconds, 8500);
      expect(
        controller
            .durationForQuest(
              const EliteMasteryQuest(
                id: 'Q_LONG',
                instruction: 'Spell',
                difficulty: 3,
                word: 'accommodation',
                speedMultiplier: 1.0,
              ),
            )
            .inSeconds,
        greaterThanOrEqualTo(18),
      );
      expect(controller.consonantKeys.value, containsAll(['m', 's', 'z', 'c']));

      // Reusable 's' key can be tapped twice cleanly
      expect(controller.tapKey('m'), isNull);
      expect(controller.tapKey('i'), isNull);
      expect(controller.tapKey('s'), isNull);
      final guess = controller.tapKey('s');
      expect(guess, 'miss');

      controller.recordCorrect(isFast: true);
      expect(controller.comboStreak.value, 1);
      expect(controller.lastSolveWasFast.value, isTrue);

      controller.toggleIpaClue();
      expect(controller.showIpaClue.value, isTrue);

      // Tap slot 1 to clear, then backspace removes last filled slot (3)
      controller.tapSlot(1);
      expect(controller.slots.value[1], '');
      controller.backspace();
      expect(controller.slots.value[3], '');
      controller.clear();
      expect(controller.hasUnlockedInput, isFalse);

      // Hint lock targets doubled letter (index 3 's' in 'miss') and persists across clear
      controller.applyHintReveal();
      expect(controller.lockedHintIndices.value.length, 1);
      final lockedIdx = controller.lockedHintIndices.value.first;
      expect(lockedIdx, 3);
      expect(controller.slots.value[lockedIdx], 'miss'[lockedIdx]);
      controller.clear();
      expect(controller.slots.value[lockedIdx], 'miss'[lockedIdx]);

      controller.recordWrong();
      expect(controller.comboStreak.value, 0);
      expect(controller.lastSolveWasFast.value, isFalse);
      expect(controller.shakeCount.value, 1);

      expect(
        SpeedSpellingMasteryController.buildSpellingBeeSpeech(
          const EliteMasteryQuest(
            id: 'Q_PEN',
            instruction: 'Spell',
            difficulty: 1,
            word: 'pen',
            textToSpeak: 'pen',
            usageContext: 'Could I borrow a pen? (Office essential.)',
          ),
        ),
        'pen. Could I borrow a pen? pen.',
      );
    });

    test(
      'persists trouble words and personal best clear times locally',
      () async {
        SharedPreferences.setMockInitialValues({});
        final store = SpeedSpellingStatsStore();

        await store.recordTroubleWord(
          const SpeedSpellingTroubleWord(word: 'miss', ipa: '/mɪs/'),
        );
        expect((await store.loadTroubleWords()).first.word, 'miss');

        await store.clearTroubleWord('miss');
        expect(await store.loadTroubleWords(), isEmpty);

        final first = await store.recordLevelClearTime(1, 9500);
        expect(first.isNewRecord, isTrue);
        expect(first.bestMs, 9500);

        final slower = await store.recordLevelClearTime(1, 12000);
        expect(slower.isNewRecord, isFalse);
        expect(slower.bestMs, 9500);

        final faster = await store.recordLevelClearTime(1, 7800);
        expect(faster.isNewRecord, isTrue);
        expect(faster.bestMs, 7800);
      },
    );
  });
}
