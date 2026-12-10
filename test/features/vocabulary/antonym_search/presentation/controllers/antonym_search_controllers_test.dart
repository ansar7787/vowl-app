import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/antonym_search/data/datasources/antonym_phase_data_source.dart';
import 'package:vowl/features/vocabulary/antonym_search/data/datasources/antonym_weak_pair_vault.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_learn_controller.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_mastery_controller.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_practice_controller.dart';
import 'package:vowl/features/vocabulary/data/models/vocabulary_quest_model.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

class _MockSoundService extends Mock implements SoundService {}

class _MockTtsService extends Mock implements TtsService {}

class _FakeDataSource implements AntonymPhaseDataSource {
  @override
  Future<List<AntonymLearnPair>> loadLearnPairs(
    int level, {
    AssetBundle? bundle,
  }) async => const [
    AntonymLearnPair(
      id: 'CUSTOM_1',
      level: 1,
      cefr: 'A2',
      topicEmoji: '🔆',
      sceneContext: 'Injected Source',
      leftSide: LearnSideData(
        word: 'Bright',
        ipa: '/braɪt/',
        partOfSpeech: 'adjective',
        headline: 'Full of light',
        sentence: 'The room is bright.',
        outcome: 'Clear visibility',
      ),
      rightSide: LearnSideData(
        word: 'Dim',
        ipa: '/dɪm/',
        partOfSpeech: 'adjective',
        headline: 'Low light',
        sentence: 'The hallway is dim.',
        outcome: 'Hard to see',
      ),
      confusableWord: '',
      confusableNote: '',
      nativeTip: '',
    ),
  ];

  @override
  Future<List<PracticeExerciseItem>> loadPracticeExercises(
    int level, {
    AssetBundle? bundle,
  }) async => const [];
}

void main() {
  group('Antonym Search Curriculum JSON Integrity (60 files, A2-C2)', () {
    test(
      'all 60 batch files exist with valid cefr tags and matching schemas',
      () {
        const cefrRanges = <List<Object>>[
          [1, 40, 'A2'],
          [41, 80, 'B1'],
          [81, 120, 'B2'],
          [121, 160, 'C1'],
          [161, 200, 'C2'],
        ];

        var totalFiles = 0;
        for (int batch = 1; batch <= 20; batch++) {
          final start = (batch - 1) * 10 + 1;
          final end = batch * 10;
          final expectedCefr =
              cefrRanges.firstWhere(
                    (r) => start >= (r[0] as int) && start <= (r[1] as int),
                  )[2]
                  as String;

          for (final phase in ['learn', 'practice', 'mastery']) {
            final file = File(
              'assets/curriculum/vocabulary/antonymSearch_${phase}_${start}_$end.json',
            );
            expect(file.existsSync(), isTrue, reason: 'Missing ${file.path}');
            totalFiles++;

            final decoded =
                jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
            expect(decoded['gameType'], equals('antonymSearch'));
            expect(decoded['phase'], equals(phase));
            expect(decoded['batchIndex'], equals(batch));
            expect(decoded['cefr'], equals(expectedCefr));

            final quests = decoded['quests'] as List<dynamic>;
            expect(quests.length, equals(30));

            for (final q in quests.cast<Map<String, dynamic>>()) {
              expect(q['cefr'], equals(expectedCefr));
              expect(q.containsKey('difficulty'), isFalse);
            }
          }
        }
        expect(totalFiles, equals(60));
      },
    );

    test('Mastery quests deserialize cleanly via VocabularyQuestModel', () {
      final raw = File(
        'assets/curriculum/vocabulary/antonymSearch_mastery_1_10.json',
      ).readAsStringSync();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final quests = (decoded['quests'] as List<dynamic>)
          .cast<Map<String, dynamic>>();

      final model = VocabularyQuestModel.fromJson(quests.first, 'test_q1');
      expect(model.subtype, equals(GameSubtype.antonymSearch));
      expect(model.word, equals('GENEROUS'));
      expect(model.correctAnswer, equals('STINGY'));
      expect(model.synonyms, hasLength(3));
      expect(model.antonyms, hasLength(3));
      expect(model.options, hasLength(4));
      expect(model.options, contains('STINGY'));
    });

    test('Mastery level 101+ uses 4 opposite pairs (8 tiles)', () {
      final raw = File(
        'assets/curriculum/vocabulary/antonymSearch_mastery_101_110.json',
      ).readAsStringSync();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final quests = (decoded['quests'] as List<dynamic>)
          .cast<Map<String, dynamic>>();
      final model = VocabularyQuestModel.fromJson(quests.first, 'test_q101');
      expect(AntonymMasteryController.extractPairs(model), hasLength(4));
    });
  });

  group('AntonymLearnController', () {
    late AntonymLearnController controller;

    setUp(() {
      controller = AntonymLearnController();
    });

    tearDown(() {
      controller.dispose();
    });

    test('parses 3 real pairs for Level 1 and handles curtain/navigation', () {
      final raw = File(
        'assets/curriculum/vocabulary/antonymSearch_learn_1_10.json',
      ).readAsStringSync();
      final parsed = AntonymLearnController.parseBatchForLevel(raw, 1);

      expect(parsed, hasLength(3));
      expect(parsed.first.leftSide.word, equals('Generous'));
      expect(parsed.first.leftSide.sideEmoji, equals('🎁'));
      expect(parsed.first.rightSide.word, equals('Stingy'));
      expect(parsed.first.rightSide.sideEmoji, equals('✊'));
      expect(parsed.first.confusableWord, equals('Frugal'));

      controller.pairs.value = parsed;
      controller.snapCurtain(showOpposite: true);
      expect(controller.curtainFraction.value, equals(0.0));
      expect(controller.hasExploredOpposite.value, isTrue);

      controller.toggleConfusable();
      expect(controller.showConfusable.value, isTrue);

      expect(controller.nextPair(), isTrue);
      expect(controller.currentIndex.value, equals(1));
      expect(controller.showConfusable.value, isFalse);

      controller.previousPair();
      expect(controller.currentIndex.value, equals(0));
    });
  });

  group('AntonymPracticeController', () {
    late AntonymPracticeController controller;

    setUp(() {
      controller = AntonymPracticeController();
    });

    tearDown(() {
      controller.dispose();
    });

    test('solves Story Reverser and Counter-Dialogue exercises', () {
      final raw = File(
        'assets/curriculum/vocabulary/antonymSearch_practice_1_10.json',
      ).readAsStringSync();
      final parsed = AntonymPracticeController.parseBatchForLevel(raw, 1);
      expect(parsed, hasLength(3));

      controller.exercises.value = parsed;
      controller.currentIndex.value = 0;
      controller.activeSlotId.value = 's1';

      // Wrong pick increments shakeCount and shows diagnostic trap explanation
      controller.pickStoryReplacement('frugal');
      expect(controller.storyShakeCount.value, equals(1));
      expect(controller.isExerciseComplete.value, isFalse);
      expect(
        controller.feedbackMessage.value,
        contains('careful with money (a positive trait)'),
      );

      // Right picks complete Story Reverser
      controller.pickStoryReplacement('generous');
      expect(controller.activeSlotId.value, equals('s2'));
      controller.pickStoryReplacement('happy');
      expect(controller.isExerciseComplete.value, isTrue);
      expect(
        controller.buildCompletedStoryText(parsed[0]),
        contains('generous'),
      );
      expect(controller.buildCompletedStoryText(parsed[0]), contains('happy'));

      // Advance to Counter-Dialogue
      expect(controller.advanceExercise(), isTrue);
      expect(controller.currentIndex.value, equals(1));
      expect(controller.currentExercise!.isStoryReverser, isFalse);

      controller.tapPoolWord('lend');
      controller.tapPoolWord('busy');
      expect(controller.canCheckDialogue, isTrue);

      // Partial check keeps correct slot locked & clears wrong slot
      controller.checkDialogueAnswer();
      expect(controller.lockedDialogueIndices.value, equals({0}));
      expect(controller.placedWords.value[1], isNull);
      expect(controller.dialogueShakeCount.value, equals(1));

      controller.tapPoolWord('rich');
      expect(
        controller.buildCompletedDialogueText(parsed[1]),
        contains('rich'),
      );
      controller.checkDialogueAnswer();
      expect(controller.isExerciseComplete.value, isTrue);

      // Verify out-of-order slot selection helper
      controller.advanceExercise();
      expect(controller.currentIndex.value, equals(2));
    });

    test('supports focusing a specific dialogue slot out of order', () {
      final raw = File(
        'assets/curriculum/vocabulary/antonymSearch_practice_1_10.json',
      ).readAsStringSync();
      final parsed = AntonymPracticeController.parseBatchForLevel(raw, 1);
      controller.exercises.value = parsed;
      controller.currentIndex.value = 1;
      controller.placedWords.value = [null, null];
      controller.activeDialogueSlot.value = 0;

      controller.selectDialogueSlot(1);
      expect(controller.activeDialogueSlot.value, equals(1));
      controller.tapPoolWord('rich');
      expect(controller.placedWords.value, equals([null, 'rich']));

      controller.selectDialogueSlot(1);
      expect(controller.placedWords.value, equals([null, null]));
      expect(controller.activeDialogueSlot.value, equals(1));
    });
  });

  group('AntonymMasteryController', () {
    late AntonymMasteryController controller;

    const quest = VocabularyQuest(
      id: 'VOC_ANTONYMSEARCH_L1_Q1',
      type: QuestType.vocabulary,
      subtype: GameSubtype.antonymSearch,
      instruction: 'Pair opposites',
      difficulty: 1,
      word: 'GENEROUS',
      correctAnswer: 'STINGY',
      synonyms: ['GENEROUS', 'HERE', 'RIGHT'],
      antonyms: ['STINGY', 'THERE', 'LEFT'],
      options: ['KIND', 'STINGY', 'FRUGAL', 'POLITE'],
    );

    setUp(() {
      controller = AntonymMasteryController();
      controller.loadQuest(quest);
    });

    tearDown(() {
      controller.dispose();
    });

    test('O(1) pair matching, deselect, hint, mismatch, and clear', () {
      expect(controller.boardWords.value, hasLength(6));
      expect(controller.totalPairsCount.value, equals(3));

      // Tap same tile twice deselects cleanly
      controller.onTileTapped(
        'GENEROUS',
        onBoardCleared: () {},
        onMismatch: (_, _) {},
      );
      expect(controller.selectedWord.value, equals('GENEROUS'));
      controller.onTileTapped(
        'GENEROUS',
        onBoardCleared: () {},
        onMismatch: (_, _) {},
      );
      expect(controller.selectedWord.value, isNull);

      // Hint highlights an unsolved pair
      controller.activateHint();
      expect(controller.hintHighlightedWords.value, hasLength(2));
      controller.selectedWord.value = null;

      // Clear all 3 pairs
      var cleared = false;
      for (final p in const [
        ['GENEROUS', 'STINGY'],
        ['HERE', 'THERE'],
        ['RIGHT', 'LEFT'],
      ]) {
        controller.onTileTapped(
          p[0],
          onBoardCleared: () => cleared = true,
          onMismatch: (_, _) {},
        );
        controller.onTileTapped(
          p[1],
          onBoardCleared: () => cleared = true,
          onMismatch: (_, _) {},
        );
      }

      expect(cleared, isTrue);
      expect(controller.comboStreak.value, equals(3));
      expect(controller.solvedPairs.value, hasLength(3));
    });

    test('mismatch resets streak and triggers callback', () {
      var mismatchCalled = false;
      controller.comboStreak.value = 2;

      controller.onTileTapped(
        'GENEROUS',
        onBoardCleared: () {},
        onMismatch: (_, _) => mismatchCalled = true,
      );
      controller.onTileTapped(
        'HERE',
        onBoardCleared: () {},
        onMismatch: (_, _) => mismatchCalled = true,
      );

      expect(mismatchCalled, isTrue);
      expect(controller.comboStreak.value, equals(0));
      expect(controller.shakeCount.value, equals(1));
    });
  });

  group('Clean Architecture DataSource & SoundService SFX', () {
    late _MockSoundService mockSound;

    setUp(() async {
      await di.sl.reset();
      mockSound = _MockSoundService();
      when(() => mockSound.playClick()).thenAnswer((_) async {});
      when(() => mockSound.playHint()).thenAnswer((_) async {});
      when(
        () => mockSound.playCorrect(comboStep: any(named: 'comboStep')),
      ).thenAnswer((_) async {});
      when(() => mockSound.playSoftWrong()).thenAnswer((_) async {});
      di.sl.registerSingleton<SoundService>(mockSound);
    });

    tearDown(() async {
      await di.sl.reset();
    });

    test(
      'injects custom AntonymPhaseDataSource and triggers Learn SFX',
      () async {
        final learnController = AntonymLearnController(
          dataSource: _FakeDataSource(),
        );
        await learnController.loadLevel(1);
        expect(
          learnController.pairs.value.single.leftSide.word,
          equals('Bright'),
        );

        learnController.snapCurtain(showOpposite: true);
        verify(() => mockSound.playClick()).called(1);
        learnController.dispose();
      },
    );

    test(
      'triggers Practice SFX for hint, correct pick, and soft wrong',
      () async {
        final raw = File(
          'assets/curriculum/vocabulary/antonymSearch_practice_1_10.json',
        ).readAsStringSync();
        final parsed = AssetAntonymPhaseDataSource.parsePracticeBatch(raw, 1);

        final practiceController = AntonymPracticeController(
          dataSource: _FakeDataSource(),
        );
        practiceController.exercises.value = parsed;
        practiceController.currentIndex.value = 0;
        practiceController.activeSlotId.value = 's1';

        practiceController.toggleHint();
        verify(() => mockSound.playHint()).called(1);

        practiceController.pickStoryReplacement('frugal');
        verify(() => mockSound.playSoftWrong()).called(1);

        practiceController.pickStoryReplacement('generous');
        verify(() => mockSound.playCorrect(comboStep: 1)).called(1);

        practiceController.dispose();
      },
    );
  });

  group('Polysemy Cues, Tap-to-Hear TTS, Localized Notes & Weak Vault', () {
    test('detects polysemous pair context cues and localized Learn notes', () {
      const polyQuest = VocabularyQuest(
        id: 'POLY_1',
        type: QuestType.vocabulary,
        subtype: GameSubtype.antonymSearch,
        instruction: 'Pair opposites',
        difficulty: 2,
        word: 'LIGHT',
        correctAnswer: 'HEAVY',
        synonyms: ['LIGHT', 'HARD'],
        antonyms: ['HEAVY', 'SOFT'],
        options: ['HEAVY', 'DARK'],
      );
      final pairs = AntonymMasteryController.extractPairs(polyQuest);
      expect(pairs[0].leftCue, equals('weight'));
      expect(pairs[1].leftCue, equals('texture'));

      final localizedPair = AntonymLearnPair.fromJson(const {
        'id': 'LOC_1',
        'level': 1,
        'cefr': 'A2',
        'leftSide': {'word': 'Fast', 'sideEmoji': '🐆'},
        'rightSide': {'word': 'Slow', 'sideEmoji': '🐢'},
        'confusableNote': 'English note',
        'confusableNotesLocalized': {'es': 'Nota en español'},
        'nativeTip': 'English tip',
        'nativeTipsLocalized': {'es': 'Consejo en español'},
      });
      expect(localizedPair.localizedConfusableNote('es'), 'Nota en español');
      expect(localizedPair.localizedNativeTip('es'), 'Consejo en español');
      expect(localizedPair.localizedNativeTip('fr'), isNull);
    });

    test(
      'Weak-Pair Vault persists misses, speaks tiles, and clears matches',
      () async {
        SharedPreferences.setMockInitialValues({});
        await di.sl.reset();
        final mockTts = _MockTtsService();
        when(() => mockTts.stop()).thenAnswer((_) async {});
        when(() => mockTts.speak(any())).thenAnswer((_) async {});
        di.sl.registerSingleton<TtsService>(mockTts);
        addTearDown(() async => di.sl.reset());

        final prefs = await SharedPreferences.getInstance();
        final vault = AntonymWeakPairVault(prefs: prefs);
        final mastery = AntonymMasteryController(weakPairVault: vault);

        const quest = VocabularyQuest(
          id: 'V_Q1',
          type: QuestType.vocabulary,
          subtype: GameSubtype.antonymSearch,
          instruction: 'Pair',
          difficulty: 1,
          word: 'GENEROUS',
          correctAnswer: 'STINGY',
          synonyms: ['GENEROUS', 'HERE'],
          antonyms: ['STINGY', 'THERE'],
          options: ['STINGY', 'KIND'],
        );
        mastery.loadQuest(quest);

        // Selecting speaks tile and rapid second tap interrupts prior TTS
        mastery.onTileTapped(
          'GENEROUS',
          onBoardCleared: () {},
          onMismatch: (_, _) {},
        );
        verify(() => mockTts.speak('GENEROUS')).called(1);
        mastery.onTileTapped(
          'HERE',
          onBoardCleared: () {},
          onMismatch: (_, _) {},
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(mastery.weakPairs.value, hasLength(1));

        // Muting voice stops active speech and disables tap TTS; matching clears vault
        mastery.toggleTileVoice();
        verify(() => mockTts.stop()).called(1);
        expect(mastery.isTileVoiceEnabled.value, isFalse);
        mastery.loadQuest(quest, forceReset: true);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(mastery.reviewHighlightWords.value, contains('GENEROUS'));

        mastery.onTileTapped(
          'GENEROUS',
          onBoardCleared: () {},
          onMismatch: (_, _) {},
        );
        mastery.onTileTapped(
          'STINGY',
          onBoardCleared: () {},
          onMismatch: (_, _) {},
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        verifyNever(() => mockTts.speak('GENEROUS'));
        expect(mastery.weakPairs.value, isEmpty);

        // Counter-Dialogue mismatch also feeds into Weak-Pair Vault
        final pracRaw = File(
          'assets/curriculum/vocabulary/antonymSearch_practice_1_10.json',
        ).readAsStringSync();
        final pracItems = AssetAntonymPhaseDataSource.parsePracticeBatch(
          pracRaw,
          1,
        );
        final practice = AntonymPracticeController(weakPairVault: vault);
        practice.exercises.value = pracItems;
        practice.currentIndex.value = 1;
        practice.placedWords.value = ['lend', 'busy'];
        practice.checkDialogueAnswer();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        final recorded = await vault.loadWeakPairs();
        expect(
          recorded.any((e) => e.left == 'RICH' || e.right == 'RICH'),
          isTrue,
        );

        practice.dispose();
        mastery.dispose();
      },
    );
  });
}
