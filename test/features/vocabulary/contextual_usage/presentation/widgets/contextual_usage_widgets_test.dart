import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/widgets/translate_button_widget.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/controllers/contextual_usage_phase_controller.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/context_translate_bar.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/learn_context_scrubber_bar.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/practice_seam_recall_input.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/weak_pairs_review_card.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/learn_scene_lens_card.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/mastery_pole_header_bar.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/mastery_swipe_stack_deck.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/practice_bucket_sorter.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/practice_seam_pin_card.dart';

class _MockHapticService extends Mock implements HapticService {}

class _MockTtsService extends Mock implements TtsService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockTtsService mockTts;

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    await di.sl.reset();
    final haptic = _MockHapticService();
    when(() => haptic.selection()).thenAnswer((_) async {});
    when(() => haptic.light()).thenAnswer((_) async {});
    di.sl.registerSingleton<HapticService>(haptic);

    mockTts = _MockTtsService();
    when(
      () => mockTts.preWarm(locale: any(named: 'locale')),
    ).thenAnswer((_) async {});
    when(() => mockTts.stop()).thenAnswer((_) async {});
    when(() => mockTts.isSpeaking).thenReturn(false);
    when(
      () => mockTts.isSpeakingNotifier,
    ).thenReturn(ValueNotifier<bool>(false));
    di.sl.registerSingleton<TtsService>(mockTts);
  });

  tearDown(() async {
    VowlMotion.lowAnimationModeOverride.value = false;
    await di.sl.reset();
  });

  Widget wrap(
    Widget child, {
    Size size = const Size(390, 844),
    double scale = 1.0,
  }) {
    return MediaQuery(
      data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        minTextAdapt: true,
        builder: (_, _) => MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    );
  }

  testWidgets('LearnContextScrubberBar & LearnSceneLensCard interact cleanly', (
    tester,
  ) async {
    const scenes = [
      ContextSceneStop(
        sceneLabel: 'Car Insurance',
        contextTag: 'Object',
        sentenceBefore: 'Branches can ',
        activeWord: 'damage',
        sentenceAfter: ' roofs.',
        meaningShift: 'Harm to objects.',
        whyItWorks: 'Roof is property.',
        isTrap: false,
        audioSentence: 'Branches can damage roofs.',
      ),
      ContextSceneStop(
        sceneLabel: 'Sports Clinic',
        contextTag: 'Body',
        sentenceBefore: 'Falls can ',
        activeWord: 'injure',
        sentenceAfter: ' knees.',
        meaningShift: 'Harm to bodies.',
        whyItWorks: 'Knee is body.',
        isTrap: false,
        audioSentence: 'Falls can injure knees.',
      ),
      ContextSceneStop(
        sceneLabel: 'Common Trap',
        contextTag: 'Watch Out',
        sentenceBefore: 'Do not ',
        activeWord: 'damage',
        sentenceAfter: ' drivers.',
        meaningShift: 'Use injure for drivers.',
        whyItWorks: 'People get injured.',
        isTrap: true,
        audioSentence: 'Use injure for drivers.',
        grammarCue: 'Fix common trap',
      ),
    ];

    int selected = 0;
    bool spoke = false;
    bool slowToggled = false;
    await tester.pumpWidget(
      wrap(
        Column(
          children: [
            LearnContextScrubberBar(
              scenes: scenes,
              activeIndex: 2,
              visitedIndices: const {0, 1, 2},
              onStopSelected: (i) => selected = i,
              isDark: false,
            ),
            LearnSceneLensCard(
              scene: scenes[2],
              memoryHook: 'Things = DAMAGE; Bodies = INJURE.',
              collocations: const ['damage a car roof', 'injure a driver'],
              stopIndex: 2,
              allExplored: true,
              isSlowSpeech: false,
              onToggleSlowSpeech: () => slowToggled = true,
              onSpeak: () => spoke = true,
              isDark: false,
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('learn_memory_hook_card')), findsOneWidget);
    expect(find.byKey(const Key('learn_grammar_cue_pill')), findsOneWidget);
    expect(find.byKey(const Key('learn_collocations_box')), findsOneWidget);
    expect(find.text('All 3 viewed ✓'), findsOneWidget);
    expect(find.text('Listen'), findsOneWidget);
    expect(find.text('Slow'), findsOneWidget);
    await tester.tap(find.byKey(const Key('learn_scrubber_stop_1')));
    await tester.pump();
    expect(selected, 1);

    await tester.tap(find.byKey(const Key('learn_slow_tts_btn')));
    await tester.pump();
    expect(slowToggled, isTrue);

    await tester.tap(find.byKey(const Key('learn_tts_button')));
    await tester.pump();
    expect(spoke, isTrue);
  });

  testWidgets(
    'PracticeBucketSorter & PracticeSeamPinCard handle taps and hints',
    (tester) async {
      String? chosenBucket;
      String? chosenSeam;
      await tester.pumpWidget(
        wrap(
          Column(
            children: [
              PracticeBucketSorter(
                buckets: const [
                  ContextBucketRule(
                    id: 'A',
                    word: 'DAMAGE',
                    ruleLabel: 'Objects',
                  ),
                  ContextBucketRule(
                    id: 'B',
                    word: 'INJURE',
                    ruleLabel: 'People',
                  ),
                ],
                sortCards: const [
                  ContextSortCard(
                    id: 'S1',
                    sentence: 'Salt can _____ the bike chain.',
                    correctBucket: 'A',
                    clueWord: 'bike chain',
                    wrongBucketCoach: 'Metal equipment takes damage.',
                  ),
                ],
                activeCardIndex: 0,
                hintActive: true,
                shakeCount: 0,
                onBucketSelected: (id) => chosenBucket = id,
                isDark: false,
              ),
              PracticeSeamPinCard(
                seam: const ContextSeamChallenge(
                  beforeBlank: "Wear guards so you don't ",
                  afterBlank: ' yourself.',
                  options: ['damage', 'injure'],
                  correctWord: 'injure',
                  hint: 'Notice yourself.',
                  explanation: 'Bodies get injured.',
                ),
                selectedWord: null,
                isCompleted: false,
                hintActive: true,
                shakeCount: 0,
                onOptionSelected: (w) => chosenSeam = w,
                onSpeak: () {},
                isDark: false,
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('practice_seam_hint_banner')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('practice_bucket_A')));
      await tester.pump();
      expect(chosenBucket, 'A');

      final seamPin = find.byKey(const Key('practice_seam_pin_injure'));
      await tester.ensureVisible(seamPin);
      await tester.tap(seamPin);
      await tester.pump();
      expect(chosenSeam, 'injure');

      await tester.pumpWidget(
        wrap(
          PracticeBucketSorter(
            buckets: const [
              ContextBucketRule(id: 'A', word: 'DAMAGE', ruleLabel: 'Objects'),
              ContextBucketRule(id: 'B', word: 'INJURE', ruleLabel: 'People'),
            ],
            sortCards: const [
              ContextSortCard(
                id: 'S1',
                sentence: 'Salt can _____ the bike chain.',
                correctBucket: 'A',
                clueWord: 'bike chain',
                wrongBucketCoach: 'Metal equipment takes damage.',
              ),
            ],
            activeCardIndex: 1,
            hintActive: false,
            shakeCount: 0,
            onBucketSelected: (_) {},
            isDark: false,
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('practice_step1_summary')), findsOneWidget);
    },
  );

  testWidgets(
    'MasteryPoleHeaderBar & MasterySwipeStackDeck support swipe and pole taps on 320px at 1.5x',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final choices = <String>[];
      await tester.pumpWidget(
        wrap(
          Column(
            children: [
              MasteryPoleHeaderBar(
                timerKey: GlobalKey(),
                primaryColor: Colors.indigo,
                comboStreak: 3,
                cardIndex: 0,
                totalCards: 2,
                leftPole: 'DAMAGE',
                rightPole: 'INJURE',
                isInteractive: true,
                onTimeUp: () {},
                onPoleTapped: choices.add,
                isDark: false,
              ),
              MasterySwipeStackDeck(
                sentence: 'Hailstones could _____ the solar panels.',
                hasNextCard: true,
                leftPole: 'DAMAGE',
                rightPole: 'INJURE',
                evidenceWords: const ['solar panels'],
                hintUsed: true,
                isLocked: false,
                shakeCount: 0,
                primaryColor: Colors.indigo,
                onSwiped: choices.add,
                isDark: false,
                cardKeyId: 'Q1_0',
              ),
            ],
          ),
          size: const Size(320, 568),
          scale: 1.5,
        ),
      );
      await tester.pump();

      expect(find.text('2x'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.fling(
        find.byKey(const Key('mastery_swipe_card_Q1_0')),
        const Offset(-250, 0),
        1000,
      );
      await tester.pump();
      expect(choices, ['DAMAGE']);

      await tester.tap(find.byKey(const Key('mastery_right_pole_btn')));
      await tester.pump();
      expect(choices, ['DAMAGE', 'INJURE']);
    },
  );

  testWidgets(
    'ContextTranslateBar handles translation, Back to English toggle, and translated TTS preWarm',
    (tester) async {
      await tester.pumpWidget(
        wrap(
          const ContextTranslateBar(originalText: 'Use damage for things.'),
          size: const Size(320, 568),
          scale: 1.5,
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(TranslateButtonWidget), findsOneWidget);
      expect(find.text('Translate'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(TranslateButtonWidget),
          matching: find.text('Translate'),
        ),
        findsOneWidget,
      );

      final translateBtn = tester.widget<TranslateButtonWidget>(
        find.byType(TranslateButtonWidget),
      );
      translateBtn.onTranslationWithLanguage?.call(
        'Usa daño para cosas.',
        'es-ES',
      );
      await tester.pump();

      expect(find.text('Back to English'), findsOneWidget);
      expect(find.text('Usa daño para cosas.'), findsOneWidget);
      expect(find.byType(TtsSpeakerButtonWidget), findsOneWidget);
      verify(() => mockTts.preWarm(locale: 'es-ES')).called(1);

      await tester.tap(find.text('Back to English'));
      await tester.pump();

      expect(find.text('Show translation'), findsOneWidget);
      expect(find.text('Usa daño para cosas.'), findsNothing);
    },
  );

  testWidgets(
    'LearnContextScrubberBar renders long scene labels cleanly at 320px 1.5x',
    (tester) async {
      int selected = 0;
      const longScenes = [
        ContextSceneStop(
          sceneLabel: 'Classroom / Meeting Room',
          contextTag: 'Formal Speech & Group Discussion',
          sentenceBefore: 'Please ',
          activeWord: 'speak',
          sentenceAfter: ' clearly.',
          meaningShift: 'General clarity.',
          whyItWorks: 'Refers to clarity.',
          isTrap: false,
          audioSentence: 'Please speak clearly.',
        ),
        ContextSceneStop(
          sceneLabel: 'Workplace Reputation',
          contextTag: 'Professional Correspondence',
          sentenceBefore: 'Never ',
          activeWord: 'damage',
          sentenceAfter: ' trust.',
          meaningShift: 'Harm to reputation.',
          whyItWorks: 'Trust takes damage.',
          isTrap: false,
          audioSentence: 'Never damage trust.',
        ),
        ContextSceneStop(
          sceneLabel: 'Common Trap',
          contextTag: 'Watch Out',
          sentenceBefore: 'Do not ',
          activeWord: 'injure',
          sentenceAfter: ' equipment.',
          meaningShift: 'Use damage for equipment.',
          whyItWorks: 'Equipment is not alive.',
          isTrap: true,
          audioSentence: 'Do not damage equipment.',
        ),
      ];

      await tester.pumpWidget(
        wrap(
          LearnContextScrubberBar(
            scenes: longScenes,
            activeIndex: 0,
            visitedIndices: const {0},
            onStopSelected: (i) => selected = i,
            isDark: false,
          ),
          size: const Size(320, 568),
          scale: 1.5,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('learn_scrubber_stop_1')));
      await tester.pump();
      expect(selected, 1);
    },
  );

  testWidgets(
    'PracticeSeamRecallInput renders in-app QWERTY keyboard smoothly at 320px 1.5x',
    (tester) async {
      String? submitted;
      await tester.pumpWidget(
        wrap(
          PracticeSeamRecallInput(
            firstLetter: 'i',
            isDark: false,
            onSubmit: (value) => submitted = value,
          ),
          size: const Size(320, 568),
          scale: 1.5,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('q'), findsOneWidget);
      expect(find.text('Q'), findsNothing);
      await tester.tap(find.byKey(const Key('qwerty_key_i')));
      await tester.tap(find.byKey(const Key('qwerty_key_n')));
      await tester.tap(find.byKey(const Key('qwerty_key_backspace')));
      await tester.tap(find.byKey(const Key('qwerty_key_n')));
      await tester.tap(find.byKey(const Key('qwerty_key_j')));
      await tester.tap(find.byKey(const Key('qwerty_key_u')));
      await tester.tap(find.byKey(const Key('qwerty_key_r')));
      await tester.tap(find.byKey(const Key('qwerty_key_e')));
      await tester.pump();

      await tester.tap(find.byKey(const Key('qwerty_key_submit')));
      await tester.pump();
      expect(submitted, 'injure');
    },
  );

  testWidgets(
    'WeakPairsReviewCard stays slim collapsed and expands on tap for tip, translate, and listen',
    (tester) async {
      String? clearedKey;
      String? spokenSentence;
      const entries = [
        WeakPairEntry(
          pairKey: 'DAMAGE|INJURE',
          wordPair: ['DAMAGE', 'INJURE'],
          tip: 'Use damage for things and injure for living bodies.',
          exampleSentence: 'Hail can damage your roof.',
          missCount: 3,
          lastMissedMs: 1000,
        ),
      ];

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        wrap(
          WeakPairsReviewCard(
            entries: entries,
            isDark: false,
            onMarkReviewed: (k) => clearedKey = k,
            onSpeakExample: (s) => spokenSentence = s,
          ),
          size: const Size(390, 844),
          scale: 1.0,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final collapsedHeight = tester
          .getSize(find.byKey(const Key('weak_pairs_review_card')))
          .height;
      expect(collapsedHeight, lessThan(130));
      expect(find.byKey(const Key('weak_pair_listen_btn')), findsNothing);

      await tester.tap(find.byKey(const Key('weak_pair_expand_toggle')));
      await tester.pumpAndSettle();

      final expandedHeight = tester
          .getSize(find.byKey(const Key('weak_pairs_review_card')))
          .height;
      expect(expandedHeight, greaterThan(collapsedHeight + 80));
      expect(find.byKey(const Key('weak_pair_listen_btn')), findsOneWidget);
      expect(find.byType(TranslateButtonWidget), findsOneWidget);

      await tester.tap(find.byKey(const Key('weak_pair_listen_btn')));
      await tester.pump();
      expect(spokenSentence, 'Hail can damage your roof.');

      await tester.tap(find.byKey(const Key('weak_pair_clear_btn')));
      await tester.pump();
      expect(clearedKey, 'DAMAGE|INJURE');
    },
  );
}
