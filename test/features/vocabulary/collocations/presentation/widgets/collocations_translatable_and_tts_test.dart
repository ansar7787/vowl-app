import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/widgets/translate_button_widget.dart';
import 'package:vowl/features/vocabulary/collocations/data/collocations_phase_models.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/controllers/collocations_mastery_controller.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/controllers/collocations_tts_helper.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/pages/collocations_learn_screen.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/pages/collocations_practice_screen.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_double_lock_board.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_mastery_feedback.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_translatable_area.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

class _MockTtsService extends Mock implements TtsService {}

class _MockHapticService extends Mock implements HapticService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockTtsService mockTts;
  late _MockHapticService mockHaptic;
  late ValueNotifier<bool> speakingNotifier;

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    await di.sl.reset();
    SharedPreferences.setMockInitialValues({});
    mockTts = _MockTtsService();
    mockHaptic = _MockHapticService();
    speakingNotifier = ValueNotifier<bool>(false);

    when(() => mockTts.engineStatus).thenReturn(TtsEngineStatus.ready);
    when(() => mockTts.isSpeaking).thenReturn(false);
    when(() => mockTts.isSpeakingNotifier).thenReturn(speakingNotifier);
    when(
      () => mockTts.preWarm(locale: any(named: 'locale')),
    ).thenAnswer((_) async {});
    when(() => mockTts.stop()).thenAnswer((_) async {});
    when(() => mockTts.speak(any())).thenAnswer((_) async {});
    when(
      () => mockTts.speak(any(), locale: any(named: 'locale')),
    ).thenAnswer((_) async {});
    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});

    di.sl.registerSingleton<TtsService>(mockTts);
    di.sl.registerSingleton<HapticService>(mockHaptic);
  });

  tearDown(() async {
    VowlMotion.lowAnimationModeOverride.value = false;
    speakingNotifier.dispose();
    await di.sl.reset();
  });

  Widget wrapScreen(Widget child) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      builder: (_, _) => MaterialApp(theme: AppTheme.lightTheme, home: child),
    );
  }

  group('CollocationsTtsHelper & CollocationTranslatableArea', () {
    test(
      'preWarmConfiguredLanguages warms English, configured native locale, then restores English preset',
      () async {
        SharedPreferences.setMockInitialValues({
          'translation_target_lang': 'es',
        });

        await CollocationsTtsHelper.preWarmConfiguredLanguages();

        verifyInOrder([
          () => mockTts.preWarm(),
          () => mockTts.preWarm(locale: 'es'),
          () => mockTts.preWarm(),
        ]);

        CollocationsTtsHelper.speak('Heavy traffic');
        verify(() => mockTts.speak('Heavy traffic')).called(1);

        CollocationsTtsHelper.speak('Tráfico pesado', locale: 'es');
        verify(() => mockTts.speak('Tráfico pesado', locale: 'es')).called(1);
      },
    );

    testWidgets(
      'CollocationTranslatableArea translates, speaks native TTS, toggles back to EN, and resets on text change',
      (tester) async {
        var sourceText = 'We got stuck in heavy traffic on the bridge.';

        await tester.pumpWidget(
          wrapScreen(
            Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) => Column(
                  children: [
                    CollocationTranslatableArea(
                      textToTranslate: sourceText,
                      primaryColor: AppColors.indigo500,
                      translationRunnerOverride: (src) async => (
                        text: 'Nos quedamos atrapados en tráfico pesado.',
                        languageCode: 'es',
                      ),
                      builder: (context, action, banner) => Column(
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(sourceText)),
                              action,
                            ],
                          ),
                          ?banner,
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(
                        () => sourceText = 'Did you set an alarm for six?',
                      ),
                      child: const Text('Next Card'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byIcon(Icons.translate_rounded));
        await tester.pumpAndSettle();

        expect(
          find.text('Nos quedamos atrapados en tráfico pesado.'),
          findsOneWidget,
        );
        expect(find.text('Original (EN)'), findsOneWidget);
        expect(find.text('EN'), findsOneWidget);
        verify(() => mockTts.preWarm(locale: 'es')).called(1);

        // Tap native TTS speaker inside translated banner
        await tester.tap(find.byType(TtsSpeakerButtonWidget));
        await tester.pump();
        verify(
          () => mockTts.speak(
            'Nos quedamos atrapados en tráfico pesado.',
            locale: 'es',
          ),
        ).called(1);

        // Toggle back to English -> hides translation and pre-warms EN preset
        await tester.tap(find.text('Original (EN)'));
        await tester.pumpAndSettle();
        expect(
          find.text('Nos quedamos atrapados en tráfico pesado.'),
          findsNothing,
        );
        expect(find.text('Translated'), findsOneWidget);
        verify(() => mockTts.preWarm()).called(greaterThanOrEqualTo(1));

        // Toggle back to translated cached text cleanly
        await tester.tap(find.text('Translated'));
        await tester.pumpAndSettle();
        expect(
          find.text('Nos quedamos atrapados en tráfico pesado.'),
          findsOneWidget,
        );

        // Switching source text resets translation state
        await tester.tap(find.text('Next Card'));
        await tester.pumpAndSettle();
        expect(
          find.text('Nos quedamos atrapados en tráfico pesado.'),
          findsNothing,
        );
        expect(find.byIcon(Icons.translate_rounded), findsOneWidget);
      },
    );

    testWidgets(
      'CollocationTranslatableArea preserves translation across intra-card text updates when resetKey matches',
      (tester) async {
        var resetId = 'CARD_1';
        var draftText = 'We got stuck in ... traffic.';

        await tester.pumpWidget(
          wrapScreen(
            Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) => Column(
                  children: [
                    CollocationTranslatableArea(
                      textToTranslate: draftText,
                      resetKey: resetId,
                      primaryColor: AppColors.indigo500,
                      translationRunnerOverride: (src) async => (
                        text: 'Nos quedamos en tráfico.',
                        languageCode: 'es',
                      ),
                      builder: (context, action, banner) => Column(
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(draftText)),
                              action,
                            ],
                          ),
                          ?banner,
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(
                        () => draftText = 'We got stuck in heavy traffic.',
                      ),
                      child: const Text('Fill Word'),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        resetId = 'CARD_2';
                        draftText = 'Did you set an alarm?';
                      }),
                      child: const Text('Advance Quest'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byIcon(Icons.translate_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Nos quedamos en tráfico.'), findsOneWidget);

        // Intra-card fill preserves existing translation (no ad/repeat prompt)
        await tester.tap(find.text('Fill Word'));
        await tester.pumpAndSettle();
        expect(find.text('Nos quedamos en tráfico.'), findsOneWidget);

        // Moving to a new card resets cleanly
        await tester.tap(find.text('Advance Quest'));
        await tester.pumpAndSettle();
        expect(find.text('Nos quedamos en tráfico.'), findsNothing);
        expect(find.byIcon(Icons.translate_rounded), findsOneWidget);
      },
    );
  });

  group('Learn, Practice & Mastery integration', () {
    const learnItems = [
      CollocationLearnItem(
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
            feedback: "'Big traffic' is a direct translation trap.",
          ),
          CollocationNaturalnessTest(
            word: 'HEAVY',
            isNatural: true,
            naturalnessScore: 100,
            feedback: 'Right. HEAVY pairs naturally with traffic.',
          ),
        ],
        coreRule: 'Use HEAVY for dense weather and traffic.',
        siblingPairs: [
          CollocationSiblingPair(pair: 'heavy rain', audioText: 'heavy rain'),
        ],
        textToSpeak: 'We got stuck in heavy traffic.',
      ),
    ];

    const practiceItems = [
      CollocationPracticeItem(
        id: 'P1_Q1',
        level: 1,
        cefr: 'A2',
        topicEmoji: '💬',
        senderRole: 'Coworker',
        fullPolishedMessage: 'I made a mistake in my report.',
        hint: 'Always MAKE a mistake.',
        repairs: [
          CollocationRepairTarget(
            flawedPhrase: 'did a mistake',
            prefixText: 'I ',
            suffixText: ' in my report.',
            polishedPhrase: 'made a mistake',
            correctAnchor: 'made',
            anchorChoices: ['made', 'did', 'had'],
            trapFeedback: {'did': "Never 'did a mistake' — say MADE."},
            ruleTip: 'Use MAKE for mistakes.',
          ),
        ],
        textToSpeak: 'I made a mistake in my report.',
      ),
    ];

    testWidgets(
      'CollocationsLearnScreen pre-warms configured languages and surfaces translate controls across cards',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'translation_target_lang': 'es',
        });

        await tester.pumpWidget(
          wrapScreen(
            CollocationsLearnScreen(level: 1, loader: (_) async => learnItems),
          ),
        );
        await tester.pumpAndSettle();

        verify(() => mockTts.preWarm(locale: 'es')).called(1);
        // Sentence card has a translate button before answer
        expect(find.byType(TranslateButtonWidget), findsOneWidget);

        // Unlock reveals feedback + Quick tip + Similar phrases translate buttons
        await tester.tap(find.text('HEAVY'));
        await tester.pumpAndSettle();
        expect(find.byType(TranslateButtonWidget), findsNWidgets(4));
      },
    );

    testWidgets(
      'CollocationsPracticeScreen pre-warms configured languages and surfaces translate on message, hint & coaching',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'translation_target_lang': 'fr',
        });

        await tester.pumpWidget(
          wrapScreen(
            CollocationsPracticeScreen(
              level: 1,
              loader: (_) async => practiceItems,
            ),
          ),
        );
        await tester.pumpAndSettle();

        verify(() => mockTts.preWarm(locale: 'fr')).called(1);
        // Message bubble has a translate button immediately
        expect(find.byType(TranslateButtonWidget), findsOneWidget);

        // Wrong choice coaching + Hint reveal both get translate buttons
        await tester.tap(find.text('did'));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.lightbulb_outline_rounded));
        await tester.pumpAndSettle();
        expect(find.byType(TranslateButtonWidget), findsNWidgets(3));
      },
    );

    testWidgets(
      'Mastery board & feedback card include TranslateButtonWidget controls',
      (tester) async {
        const quest = VocabularyQuest(
          id: 'M1_Q1',
          type: QuestType.vocabulary,
          subtype: GameSubtype.collocations,
          instruction: 'Match pairs',
          difficulty: 1,
          contextSentence: 'We got stuck in ___ ___ today.',
          usageExample: 'I always ___ ___ in the morning.',
          collocations: ['heavy traffic', 'make coffee'],
          evidenceWords: ['heavy', 'make'],
          options: ['heavy', 'traffic', 'make', 'coffee'],
        );

        await tester.pumpWidget(
          wrapScreen(
            Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    CollocationDoubleLockBoard(
                      quest: quest,
                      targetPairs:
                          CollocationsMasteryController.extractTargetPairs(
                            quest,
                          ),
                      poolTiles: const ['heavy', 'traffic'],
                      usedTiles: const {},
                      eliminatedHintTiles: const {},
                      activeSentenceIndex: 0,
                      selectedFirstTile: null,
                      sentence1Locked: false,
                      sentence2Locked: false,
                      comboStreak: 0,
                      flashStatus: null,
                      shakeCount: 0,
                      statusBanner: null,
                      primaryColor: AppColors.indigo500,
                      isCompact: false,
                      onTapTile: (_) {},
                    ),
                    const SizedBox(height: 12),
                    const CollocationMasteryFeedback(
                      quest: quest,
                      primaryColor: AppColors.indigo500,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 2 sentence cards in board + 2 completed sentence rows in feedback
        expect(find.byType(TranslateButtonWidget), findsNWidgets(4));
      },
    );
  });
}
