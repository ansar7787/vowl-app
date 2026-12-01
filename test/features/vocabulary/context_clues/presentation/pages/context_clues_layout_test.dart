import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/analytics_service.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/audio_recording_service.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/speech_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/vocabulary/context_clues/data/datasources/context_clues_phase_data_source.dart';
import 'package:vowl/features/vocabulary/context_clues/data/datasources/context_clues_weak_vault.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/controllers/context_clues_learn_controller.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/controllers/context_clues_mastery_controller.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/controllers/context_clues_practice_controller.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/pages/context_clues_learn_screen.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/pages/context_clues_mastery_screen.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/pages/context_clues_practice_screen.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/context_clues_translatable_area.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/context_clues_vault_sheet.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/mastery_sentence_card.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';
import 'package:vowl/features/vocabulary/presentation/bloc/vocabulary_bloc.dart';

class _MockVocabularyBloc extends MockBloc<VocabularyEvent, VocabularyState>
    implements VocabularyBloc {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockEconomyBloc extends MockBloc<EconomyEvent, EconomyState>
    implements EconomyBloc {}

class _MockHapticService extends Mock implements HapticService {}

class _MockSoundService extends Mock implements SoundService {}

class _MockTtsService extends Mock implements TtsService {}

class _MockAudioRecordingService extends Mock
    implements AudioRecordingService {}

class _MockSpeechService extends Mock implements SpeechService {}

class _MockLocaleService extends Mock implements LocaleService {}

class _MockAppLogger extends Mock implements AppLogger {}

class _MockAnalyticsService extends Mock implements AnalyticsService {}

class _MockAdService extends Mock implements AdService {}

class _MockNetworkInfo extends Mock implements NetworkInfo {}

class _StaticAssetBundle extends CachingAssetBundle {
  final String payload;

  _StaticAssetBundle(this.payload);

  @override
  Future<String> loadString(String key, {bool cache = true}) async => payload;

  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(Uint8List.fromList(utf8.encode(payload)));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ContextClues Controllers Unit Tests', () {
    test('MasteryController handles duplicate letters by rack index', () {
      final controller = ContextCluesMasteryController();
      const quest = VocabularyQuest(
        id: 'DUP_TEST',
        type: QuestType.vocabulary,
        subtype: GameSubtype.contextClues,
        instruction: 'Spell meaning',
        difficulty: 1,
        word: 'decrease',
        contextSentence: 'Prices began to decrease after winter.',
        correctAnswer: 'REDUCE',
        wrongCollocations: ['M', 'P', 'T', 'S'],
      );

      controller.syncQuest(quest);
      expect(controller.answerChars.value, ['R', 'E', 'D', 'U', 'C', 'E']);
      expect(controller.rackLetters.value.length, 10);

      // Find both E rack indices and place REDUCE
      final rack = controller.rackLetters.value;
      final usedIndices = <int>{};
      for (final ch in ['R', 'E', 'D', 'U', 'C', 'E']) {
        final idx = List.generate(
          rack.length,
          (i) => i,
        ).firstWhere((i) => rack[i] == ch && !usedIndices.contains(i));
        usedIndices.add(idx);
        controller.tapRackTile(idx);
      }

      expect(controller.isGuessComplete, isTrue);
      expect(controller.currentGuess, 'REDUCE');

      controller.backspace();
      expect(controller.isGuessComplete, isFalse);
      expect(controller.currentGuess, 'REDUC');

      final lastRackIdx = usedIndices.last;
      controller.tapRackTile(lastRackIdx);
      expect(controller.isGuessComplete, isTrue);
      expect(controller.evaluateGuess(), isTrue);
      expect(controller.streakNotifier.value, 1);

      controller.dispose();
    });

    test(
      'MasteryController sanitizes long or symbol placeholder answers safely',
      () {
        final controller = ContextCluesMasteryController();
        const quest = VocabularyQuest(
          id: 'PLACEHOLDER_11',
          type: QuestType.vocabulary,
          subtype: GameSubtype.contextClues,
          instruction: 'Spell meaning',
          difficulty: 1,
          word: 'sample1',
          correctAnswer: 'PLACEHOLDER_11_LONG',
        );

        controller.syncQuest(quest);
        expect(controller.answerChars.value.length, 8);
        expect(controller.rackLetters.value.length, 10);
        controller.applyHintLockFirstLetter();
        expect(controller.placedRackIndices.value.first, isNotNull);

        controller.dispose();
      },
    );

    test('LearnController & PracticeController load batch 1 cleanly', () async {
      final learnRaw = File(
        'assets/curriculum/vocabulary/contextClues_learn_1_10.json',
      ).readAsStringSync();
      final pracRaw = File(
        'assets/curriculum/vocabulary/contextClues_practice_1_10.json',
      ).readAsStringSync();

      final learnCtrl = ContextCluesLearnController();
      await learnCtrl.loadLevel(1, bundle: _StaticAssetBundle(learnRaw));
      expect(learnCtrl.items.value.length, 3);
      expect(learnCtrl.items.value.first.cefr, 'A2');

      final pracCtrl = ContextCluesPracticeController();
      await pracCtrl.loadLevel(1, bundle: _StaticAssetBundle(pracRaw));
      expect(pracCtrl.items.value.length, 3);
      expect(pracCtrl.items.value[0].isClueWire, isTrue);
      expect(pracCtrl.items.value[1].isClueWire, isFalse);

      // Data source throws ContextCluesDataException and controllers expose errorMessage
      const dataSource = AssetContextCluesPhaseDataSource();
      await expectLater(
        () => dataSource.loadLearnItems(
          1,
          bundle: _StaticAssetBundle('{invalid json'),
        ),
        throwsA(isA<ContextCluesDataException>()),
      );

      await learnCtrl.loadLevel(1, bundle: _StaticAssetBundle('{invalid json'));
      expect(learnCtrl.errorMessage.value, isNotNull);
      expect(learnCtrl.items.value, isEmpty);

      await pracCtrl.loadLevel(99, bundle: _StaticAssetBundle('{"quests":[]}'));
      expect(pracCtrl.errorMessage.value, isNotNull);
      expect(pracCtrl.items.value, isEmpty);

      learnCtrl.dispose();
      pracCtrl.dispose();
    });

    test(
      'WeakVault tracks missed words + clue-type stats and accepts equal-length synonyms',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final vault = ContextCluesWeakVault(prefs: prefs);

        await vault.recordAttempt(
          word: 'reluctant',
          meaning: 'unwilling',
          clueType: 'contrast',
          isCorrect: false,
        );
        final entries = await vault.loadWeakEntries();
        final stats = await vault.loadClueStats();
        expect(entries.length, 1);
        expect(entries.first.word, 'reluctant');
        expect(entries.first.clueType, 'Contrast');
        expect(stats.first.clueType, 'Contrast');
        expect(stats.first.hits, 0);

        await vault.recordAttempt(
          word: 'reluctant',
          meaning: 'unwilling',
          clueType: 'contrast',
          isCorrect: true,
        );
        expect(await vault.loadWeakEntries(), isEmpty);
        final updatedStats = await vault.loadClueStats();
        expect(updatedStats.first.attempts, 2);
        expect(updatedStats.first.hits, 1);

        final controller = ContextCluesMasteryController(vault: vault);
        const synQuest = VocabularyQuest(
          id: 'SYN_TEST',
          type: QuestType.vocabulary,
          subtype: GameSubtype.contextClues,
          instruction: 'Decode',
          difficulty: 1,
          word: 'peaceful',
          correctAnswer: 'CALM',
          synonyms: ['mild', 'longword'],
          wrongCollocations: ['I', 'D'],
        );
        controller.syncQuest(synQuest);
        expect(controller.acceptedAnswers, containsAll(['CALM', 'MILD']));
        expect(controller.acceptedAnswers, isNot(contains('LONGWORD')));
        controller.dispose();
      },
    );

    test(
      'PracticeController auto-injects 1 spaced review item when WeakVault has an earlier miss',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final vault = ContextCluesWeakVault(prefs: prefs);
        await vault.recordAttempt(
          word: 'crowded',
          meaning: 'full of people',
          clueType: 'Contrast',
          isCorrect: false,
        );
        await vault.recordAttempt(
          word: 'polite',
          meaning: 'kind and respectful',
          clueType: 'Restatement',
          isCorrect: true,
        );

        final stats = await vault.loadClueStats();
        final tip = ContextCluesWeakVault.buildStrategyTip(stats);
        expect(tip, contains('Strongest: Restatement'));
        expect(tip, contains('Practice: Contrast'));

        final pracRaw = File(
          'assets/curriculum/vocabulary/contextClues_practice_1_10.json',
        ).readAsStringSync();
        final pracCtrl = ContextCluesPracticeController(vault: vault);
        await pracCtrl.loadLevel(2, bundle: _StaticAssetBundle(pracRaw));

        expect(pracCtrl.items.value.length, 4);
        expect(pracCtrl.items.value.last.isReviewFlashback, isTrue);
        pracCtrl.dispose();
      },
    );

    testWidgets(
      'MasterySentenceCard masks target word in Target-Cloze mode when word == correctAnswer',
      (tester) async {
        const clozeQuest = VocabularyQuest(
          id: 'CLOZE_TEST',
          type: QuestType.vocabulary,
          subtype: GameSubtype.contextClues,
          instruction: 'Fill blank',
          difficulty: 2,
          word: 'crowded',
          contextSentence:
              'The morning train was so crowded that no seats remained.',
          definition: 'full of people',
          correctAnswer: 'CROWDED',
        );

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(390, 844),
            minTextAdapt: true,
            builder: (_, _) => MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: MasterySentenceCard(
                  quest: clozeQuest,
                  primaryColor: Colors.indigo,
                  highlightClues: false,
                  answerLength: 7,
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('_______'), findsOneWidget);
        expect(
          find.text('Fill the 7-letter word meaning "full of people":'),
          findsOneWidget,
        );
        final ttsButton = tester.widget<TtsSpeakerButtonWidget>(
          find.byType(TtsSpeakerButtonWidget),
        );
        expect(
          ttsButton.text,
          'The morning train was so blank that no seats remained.',
        );
      },
    );
  });

  group('ContextClues Responsive Layout Tests', () {
    late _MockVocabularyBloc mockVocabularyBloc;
    late _MockAuthBloc mockAuthBloc;
    late _MockEconomyBloc mockEconomyBloc;

    setUp(() async {
      VowlMotion.lowAnimationModeOverride.value = true;
      SharedPreferences.setMockInitialValues({
        'has_seen_briefing_contextClues': true,
      });
      await di.sl.reset();

      mockVocabularyBloc = _MockVocabularyBloc();
      mockAuthBloc = _MockAuthBloc();
      mockEconomyBloc = _MockEconomyBloc();
      final mockHaptic = _MockHapticService();
      final mockSound = _MockSoundService();
      final mockTts = _MockTtsService();
      final mockAudio = _MockAudioRecordingService();
      final mockSpeech = _MockSpeechService();
      final mockLocale = _MockLocaleService();
      final mockLogger = _MockAppLogger();
      final mockAnalytics = _MockAnalyticsService();
      final mockAd = _MockAdService();
      final mockNet = _MockNetworkInfo();

      const quest = VocabularyQuest(
        id: 'VOC_CONTEXTCLUES_L8_Q1',
        type: QuestType.vocabulary,
        subtype: GameSubtype.contextClues,
        instruction: 'Spell meaning',
        difficulty: 1,
        word: 'honest',
        meaningBreakdown: 'adj. • Daily Life',
        topicEmoji: '💎',
        contextSentence:
            'Tariq was completely honest about the scratch on the bike, telling the clerk the truth right away.',
        definition: 'truthful and sincere',
        correctAnswer: 'TRUTHFUL',
        options: ['Truthful', 'Fake', 'Secret', 'Angry'],
        wrongCollocations: ['M', 'P'],
        evidenceWords: ['telling', 'truth'],
      );
      const loaded = VocabularyLoaded(
        quests: [quest],
        currentIndex: 0,
        livesRemaining: 3,
      );

      when(() => mockVocabularyBloc.state).thenReturn(loaded);
      whenListen(
        mockVocabularyBloc,
        const Stream<VocabularyState>.empty(),
        initialState: loaded,
      );
      when(() => mockAuthBloc.state).thenReturn(
        AuthState.authenticated(
          const UserEntity(
            id: 'u1',
            email: 'u1@vowl.app',
            displayName: 'Learner',
          ),
        ),
      );
      when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream.empty());
      when(() => mockEconomyBloc.state).thenReturn(const EconomyState());
      when(
        () => mockEconomyBloc.stream,
      ).thenAnswer((_) => const Stream.empty());

      when(() => mockHaptic.selection()).thenAnswer((_) async {});
      when(() => mockHaptic.success()).thenAnswer((_) async {});
      when(() => mockHaptic.error()).thenAnswer((_) async {});
      when(() => mockSound.stopTts()).thenAnswer((_) async {});
      when(() => mockSound.stopAudio()).thenAnswer((_) async {});
      when(
        () => mockTts.isSpeakingNotifier,
      ).thenReturn(ValueNotifier<bool>(false));
      when(() => mockTts.isSpeaking).thenReturn(false);
      when(() => mockTts.engineStatus).thenReturn(TtsEngineStatus.ready);
      when(() => mockTts.stop()).thenAnswer((_) async {});
      when(
        () => mockTts.preWarm(
          locale: any(named: 'locale'),
          preset: any(named: 'preset'),
        ),
      ).thenAnswer((_) async {});
      when(
        () => mockTts.speak(
          any(),
          rate: any(named: 'rate'),
          locale: any(named: 'locale'),
        ),
      ).thenAnswer((_) async {});
      when(() => mockNet.isConnected).thenAnswer((_) async => true);
      when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));

      di.sl.registerSingleton<HapticService>(mockHaptic);
      di.sl.registerSingleton<SoundService>(mockSound);
      di.sl.registerSingleton<TtsService>(mockTts);
      di.sl.registerSingleton<AudioRecordingService>(mockAudio);
      di.sl.registerSingleton<SpeechService>(mockSpeech);
      di.sl.registerSingleton<LocaleService>(mockLocale);
      di.sl.registerSingleton<AppLogger>(mockLogger);
      di.sl.registerSingleton<AnalyticsService>(mockAnalytics);
      di.sl.registerSingleton<AdService>(mockAd);
      di.sl.registerSingleton<NetworkInfo>(mockNet);
    });

    tearDown(() async {
      VowlMotion.lowAnimationModeOverride.value = false;
      await di.sl.reset();
    });

    for (final size in [
      const Size(320, 568),
      const Size(360, 640),
      const Size(430, 932),
    ]) {
      testWidgets(
        'all 3 screens render without overflow at ${size.width.toInt()}x${size.height.toInt()} with 1.35x text scale',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final learnRaw = File(
            'assets/curriculum/vocabulary/contextClues_learn_1_10.json',
          ).readAsStringSync();
          final pracRaw = File(
            'assets/curriculum/vocabulary/contextClues_practice_1_10.json',
          ).readAsStringSync();

          // Learn
          await tester.pumpWidget(
            ScreenUtilInit(
              designSize: const Size(390, 844),
              minTextAdapt: true,
              builder: (_, _) => MaterialApp(
                theme: AppTheme.lightTheme,
                builder: (ctx, child) => MediaQuery(
                  data: MediaQuery.of(
                    ctx,
                  ).copyWith(textScaler: const TextScaler.linear(1.35)),
                  child: child ?? const SizedBox.shrink(),
                ),
                home: ContextCluesLearnScreen(
                  level: 1,
                  assetBundle: _StaticAssetBundle(learnRaw),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // Practice
          await tester.pumpWidget(
            ScreenUtilInit(
              designSize: const Size(390, 844),
              minTextAdapt: true,
              builder: (_, _) => MaterialApp(
                theme: AppTheme.lightTheme,
                builder: (ctx, child) => MediaQuery(
                  data: MediaQuery.of(
                    ctx,
                  ).copyWith(textScaler: const TextScaler.linear(1.35)),
                  child: child ?? const SizedBox.shrink(),
                ),
                home: ContextCluesPracticeScreen(
                  level: 1,
                  assetBundle: _StaticAssetBundle(pracRaw),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // Mastery (8-letter TRUTHFUL at 320dp!)
          await tester.pumpWidget(
            MultiBlocProvider(
              providers: [
                BlocProvider<VocabularyBloc>.value(value: mockVocabularyBloc),
                BlocProvider<AuthBloc>.value(value: mockAuthBloc),
                BlocProvider<EconomyBloc>.value(value: mockEconomyBloc),
              ],
              child: ScreenUtilInit(
                designSize: const Size(390, 844),
                minTextAdapt: true,
                builder: (_, _) => MaterialApp(
                  theme: AppTheme.lightTheme,
                  builder: (ctx, child) => MediaQuery(
                    data: MediaQuery.of(
                      ctx,
                    ).copyWith(textScaler: const TextScaler.linear(1.35)),
                    child: child ?? const SizedBox.shrink(),
                  ),
                  home: const ContextCluesMasteryScreen(level: 8),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'ContextCluesTranslatableArea translates, speaks native audio with pre-warm, and toggles back to English',
      (tester) async {
        final mockTts = di.sl<TtsService>() as _MockTtsService;
        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(390, 844),
            minTextAdapt: true,
            builder: (_, _) => MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: ContextCluesTranslatableArea(
                  textToTranslate: 'Hello world',
                  primaryColor: Colors.indigo,
                  translationRunnerOverride: (_) async =>
                      (text: 'Hola mundo', languageCode: 'es-ES'),
                  builder: (_, translateAction, translatedBanner) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [translateAction, ?translatedBanner],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.translate_rounded));
        await tester.pumpAndSettle();

        expect(find.text('Hola mundo'), findsOneWidget);
        expect(find.text('EN'), findsOneWidget);
        expect(find.text('Original (EN)'), findsOneWidget);
        verify(() => mockTts.preWarm(locale: 'es-ES')).called(1);

        await tester.tap(find.byType(TtsSpeakerButtonWidget));
        await tester.pump();
        verify(
          () => mockTts.speak(
            'Hola mundo',
            rate: any(named: 'rate'),
            locale: 'es-ES',
          ),
        ).called(1);

        await tester.tap(find.text('Original (EN)'));
        await tester.pumpAndSettle();

        expect(find.text('Hola mundo'), findsNothing);
        expect(find.text('Translated'), findsOneWidget);
        verify(() => mockTts.preWarm()).called(1);

        await tester.tap(find.text('Translated'));
        await tester.pumpAndSettle();
        expect(find.text('Hola mundo'), findsOneWidget);
        verify(() => mockTts.preWarm(locale: 'es-ES')).called(1);
      },
    );

    testWidgets(
      'bottom buttons and ContextCluesVaultSheet stay clear of 48dp 3-button nav and 24dp gesture bar',
      (tester) async {
        final learnRaw = File(
          'assets/curriculum/vocabulary/contextClues_learn_1_10.json',
        ).readAsStringSync();
        final pracRaw = File(
          'assets/curriculum/vocabulary/contextClues_practice_1_10.json',
        ).readAsStringSync();

        for (final navBottom in [48.0, 24.0]) {
          tester.view.physicalSize = const Size(360, 640);
          tester.view.devicePixelRatio = 1.0;
          tester.view.viewPadding = FakeViewPadding(bottom: navBottom);
          tester.view.padding = FakeViewPadding(bottom: navBottom);
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
            tester.view.resetViewPadding();
            tester.view.resetPadding();
          });

          // Learn bottom CTA clears system nav bar
          await tester.pumpWidget(
            ScreenUtilInit(
              designSize: const Size(390, 844),
              minTextAdapt: true,
              builder: (_, _) => MaterialApp(
                theme: AppTheme.lightTheme,
                home: ContextCluesLearnScreen(
                  level: 1,
                  assetBundle: _StaticAssetBundle(learnRaw),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final learnCtaRect = tester.getRect(
            find.widgetWithText(ElevatedButton, 'Next Word'),
          );
          expect(learnCtaRect.bottom, lessThanOrEqualTo(640.0 - navBottom));

          // Practice bottom CTA clears system nav bar
          await tester.pumpWidget(
            ScreenUtilInit(
              designSize: const Size(390, 844),
              minTextAdapt: true,
              builder: (_, _) => MaterialApp(
                theme: AppTheme.lightTheme,
                home: ContextCluesPracticeScreen(
                  level: 1,
                  assetBundle: _StaticAssetBundle(pracRaw),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final practiceCtaRect = tester.getRect(
            find.widgetWithText(ElevatedButton, 'Next Exercise'),
          );
          expect(practiceCtaRect.bottom, lessThanOrEqualTo(640.0 - navBottom));

          // Mastery action row clears system nav bar
          await tester.pumpWidget(
            MultiBlocProvider(
              providers: [
                BlocProvider<VocabularyBloc>.value(value: mockVocabularyBloc),
                BlocProvider<AuthBloc>.value(value: mockAuthBloc),
                BlocProvider<EconomyBloc>.value(value: mockEconomyBloc),
              ],
              child: ScreenUtilInit(
                designSize: const Size(390, 844),
                minTextAdapt: true,
                builder: (_, _) => MaterialApp(
                  key: ValueKey<String>('mastery_$navBottom'),
                  theme: AppTheme.lightTheme,
                  home: const ContextCluesMasteryScreen(level: 8),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          await tester.ensureVisible(find.text('Check Answer'));
          await tester.pump();
          final masteryCtaRect = tester.getRect(find.text('Check Answer'));
          expect(masteryCtaRect.bottom, lessThanOrEqualTo(640.0 - navBottom));

          // ContextCluesVaultSheet extends background to bottom edge while keeping items above nav bar
          await tester.pumpWidget(
            ScreenUtilInit(
              designSize: const Size(390, 844),
              minTextAdapt: true,
              builder: (_, _) => MaterialApp(
                key: ValueKey<String>('vault_$navBottom'),
                theme: AppTheme.lightTheme,
                home: Scaffold(
                  body: Builder(
                    builder: (ctx) => Center(
                      child: ElevatedButton(
                        onPressed: () => showModalBottomSheet<void>(
                          context: ctx,
                          useRootNavigator: true,
                          useSafeArea: true,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (_) => ContextCluesVaultSheet(
                            entries: const [
                              WeakClueEntry(
                                word: 'reluctant',
                                meaning: 'unwilling',
                                clueType: 'Contrast',
                                missCount: 1,
                              ),
                            ],
                            clueStats: const [
                              ClueTypeAccuracy(
                                clueType: 'Contrast',
                                attempts: 2,
                                hits: 1,
                              ),
                            ],
                            accentColor: Colors.indigo,
                            onClearVault: () {},
                          ),
                        ),
                        child: const Text('Open Vault'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.tap(find.text('Open Vault'));
          await tester.pumpAndSettle();

          final sheetRect = tester.getRect(find.byType(ContextCluesVaultSheet));
          expect(sheetRect.bottom, 640.0);
          final entryRect = tester.getRect(find.text('reluctant • Contrast'));
          expect(entryRect.bottom, lessThanOrEqualTo(640.0 - navBottom));

          Navigator.of(
            tester.element(find.byType(ContextCluesVaultSheet)),
          ).pop();
          await tester.pumpAndSettle();
        }
      },
    );
  });
}
