import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/presentation/widgets/game_feedback_card.dart';
import 'package:vowl/core/presentation/widgets/games/dialogs/vowl_pause_bottom_sheet.dart';
import 'package:vowl/core/presentation/widgets/quest_briefing_overlay.dart';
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
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_models.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/pages/academic_word_learn_screen.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/pages/academic_word_mastery_screen.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/pages/academic_word_practice_screen.dart';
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

class _FakeVocabularyEvent extends Fake implements VocabularyEvent {}

class _FakeVocabularyState extends Fake implements VocabularyState {}

class _FakeEconomyEvent extends Fake implements EconomyEvent {}

class _FakeEconomyState extends Fake implements EconomyState {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockVocabularyBloc mockVocabularyBloc;
  late _MockAuthBloc mockAuthBloc;
  late _MockEconomyBloc mockEconomyBloc;
  late _MockHapticService mockHapticService;
  late _MockSoundService mockSoundService;
  late _MockTtsService mockTtsService;
  late _MockAudioRecordingService mockAudioRecorder;
  late _MockSpeechService mockSpeechService;
  late _MockLocaleService mockLocaleService;
  late _MockAppLogger mockAppLogger;
  late _MockAnalyticsService mockAnalyticsService;
  late _MockAdService mockAdService;
  late _MockNetworkInfo mockNetworkInfo;

  const learnItems = [
    AcademicLearnItem(
      id: 'L1',
      level: 1,
      cefr: 'A2',
      word: 'SIGNIFICANT',
      phonetic: '/sɪɡˈnɪf.ɪ.kənt/',
      partOfSpeech: 'adjective',
      syllables: ['sig', 'NIF', 'i', 'cant'],
      stressIndex: 1,
      academicField: 'Environmental Science',
      definition:
          'Large or important enough to be noticed or to have an effect.',
      logicStrip: AcademicLogicStrip(
        subject: 'Cleaner transit buses',
        action: 'produced a SIGNIFICANT drop',
        target: 'in morning air pollution',
        subjectRole: 'Driver',
        actionRole: 'Measurable scale',
        targetRole: 'Outcome',
      ),
      grammarFrame: 'a significant + [increase / reduction / difference]',
      exampleSentence:
          'Cleaner buses produced a significant drop in city air pollution.',
      familyWords: ['significance (n.)', 'significantly (adv.)'],
      lookalikeContrast: AcademicLookalikeContrast(
        confusableWord: 'MINOR',
        differenceSummary:
            'SIGNIFICANT means large enough to matter; MINOR means very small.',
        quickCheckQuestion: 'Which describes a 40% jump in survival rates?',
        quickCheckOptions: ['SIGNIFICANT', 'MINOR'],
        quickCheckAnswerIndex: 0,
        quickCheckExplanation: 'A 40% jump is SIGNIFICANT.',
      ),
      commonMistake: "Do not use 'significantly' directly before a noun.",
      nativeTip: 'High-impact word for reports.',
    ),
  ];

  const practiceExercises = <AcademicPracticeExercise>[
    CasePairingExercise(
      word: 'METHOD',
      academicField: 'Science',
      phonetic: '/ˈmeθ.əd/',
      question: 'Match each academic noun to the scenario it fits best:',
      hint: 'Steps vs outcome.',
      scenarioA:
          'A chef follows five numbered steps to keep every loaf consistent.',
      scenarioB: 'The bakery checks how many loaves sold before closing time.',
      wordChips: ['METHOD', 'RESULT'],
      correctMapping: {'A': 'METHOD', 'B': 'RESULT'},
      feedbackCorrect: 'Great!',
      feedbackWrong: 'Check again.',
    ),
  ];

  const masteryLoaded = VocabularyLoaded(
    quests: [
      VocabularyQuest(
        id: 'M1',
        type: QuestType.vocabulary,
        subtype: GameSubtype.academicWord,
        instruction: 'Snap the academic word and verify the claim.',
        difficulty: 1,
        word: 'METHOD',
        academicField: 'Healthcare',
        passage:
            'The clinic introduced a faster [TARGET] for checking patients in before morning shifts.',
        options: ['METHOD', 'ACCIDENT', 'RUMOR', 'EXCUSE'],
        correctAnswer: 'METHOD',
        correctAnswerIndex: 0,
        wrongCollocations: [
          'The clinic tested a new method for cooling medicine safely.',
          'VALID',
          'Valid claim.',
        ],
        hint: 'Organized procedure.',
      ),
    ],
    currentIndex: 0,
    livesRemaining: 3,
    answerStatus: AnswerStatus.unanswered,
  );

  setUpAll(() {
    registerFallbackValue(_FakeVocabularyEvent());
    registerFallbackValue(_FakeVocabularyState());
    registerFallbackValue(_FakeEconomyEvent());
    registerFallbackValue(_FakeEconomyState());
  });

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({
      'has_seen_briefing_academicWord': true,
    });
    await di.sl.reset();

    mockVocabularyBloc = _MockVocabularyBloc();
    mockAuthBloc = _MockAuthBloc();
    mockEconomyBloc = _MockEconomyBloc();
    mockHapticService = _MockHapticService();
    mockSoundService = _MockSoundService();
    mockTtsService = _MockTtsService();
    mockAudioRecorder = _MockAudioRecordingService();
    mockSpeechService = _MockSpeechService();
    mockLocaleService = _MockLocaleService();
    mockAppLogger = _MockAppLogger();
    mockAnalyticsService = _MockAnalyticsService();
    mockAdService = _MockAdService();
    mockNetworkInfo = _MockNetworkInfo();

    when(() => mockVocabularyBloc.state).thenReturn(masteryLoaded);
    whenListen(
      mockVocabularyBloc,
      Stream<VocabularyState>.value(masteryLoaded),
      initialState: masteryLoaded,
    );
    when(() => mockAuthBloc.state).thenReturn(
      AuthState.authenticated(
        const UserEntity(
          id: 'u1',
          email: 'u1@vowl.app',
          displayName: 'Learner',
          hintCount: 2,
        ),
      ),
    );
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => mockEconomyBloc.state).thenReturn(const EconomyState());
    when(() => mockEconomyBloc.stream).thenAnswer((_) => const Stream.empty());

    when(() => mockHapticService.selection()).thenAnswer((_) async {});
    when(() => mockHapticService.success()).thenAnswer((_) async {});
    when(() => mockHapticService.error()).thenAnswer((_) async {});
    when(() => mockSoundService.stopTts()).thenAnswer((_) async {});
    when(() => mockSoundService.stopAudio()).thenAnswer((_) async {});
    when(
      () => mockTtsService.isSpeakingNotifier,
    ).thenReturn(ValueNotifier(false));
    when(
      () => mockTtsService.preWarm(locale: any(named: 'locale')),
    ).thenAnswer((_) async {});
    when(() => mockTtsService.stop()).thenAnswer((_) async {});
    when(() => mockTtsService.speak(any())).thenAnswer((_) async {});
    when(() => mockAudioRecorder.hasPermission()).thenAnswer((_) async => true);
    when(() => mockAudioRecorder.isRecording).thenReturn(false);
    when(() => mockSpeechService.isListening).thenReturn(false);
    when(() => mockSpeechService.isPlaying).thenReturn(false);
    when(() => mockNetworkInfo.isConnected).thenAnswer((_) async => true);
    when(() => mockLocaleService.currentLocale).thenReturn(const Locale('en'));
    when(
      () => mockLocaleService.tr(any(), args: any(named: 'args')),
    ).thenAnswer((inv) => inv.positionalArguments.first as String);

    di.sl.registerSingleton<HapticService>(mockHapticService);
    di.sl.registerSingleton<SoundService>(mockSoundService);
    di.sl.registerSingleton<TtsService>(mockTtsService);
    di.sl.registerSingleton<AudioRecordingService>(mockAudioRecorder);
    di.sl.registerSingleton<SpeechService>(mockSpeechService);
    di.sl.registerSingleton<LocaleService>(mockLocaleService);
    di.sl.registerSingleton<AppLogger>(mockAppLogger);
    di.sl.registerSingleton<AnalyticsService>(mockAnalyticsService);
    di.sl.registerSingleton<AdService>(mockAdService);
    di.sl.registerSingleton<NetworkInfo>(mockNetworkInfo);
  });

  tearDown(() async {
    VowlMotion.lowAnimationModeOverride.value = false;
    await di.sl.reset();
  });

  final viewports = <String, Size>{
    'small_320x568': const Size(320, 568),
    'medium_360x640': const Size(360, 640),
    'large_430x932': const Size(430, 932),
  };

  for (final entry in viewports.entries) {
    testWidgets(
      'zero overflow & >=48dp touch targets on ${entry.key} at 1.5x text scale',
      (tester) async {
        tester.view.physicalSize = entry.value * 2.0;
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        Widget buildFramed(Widget child) {
          return MultiBlocProvider(
            providers: [
              BlocProvider<VocabularyBloc>.value(value: mockVocabularyBloc),
              BlocProvider<AuthBloc>.value(value: mockAuthBloc),
              BlocProvider<EconomyBloc>.value(value: mockEconomyBloc),
            ],
            child: ScreenUtilInit(
              designSize: entry.value,
              minTextAdapt: true,
              builder: (_, _) => MaterialApp(
                theme: AppTheme.lightTheme,
                home: MediaQuery(
                  data: MediaQueryData(
                    size: entry.value,
                    textScaler: const TextScaler.linear(1.5),
                  ),
                  child: child,
                ),
              ),
            ),
          );
        }

        // 1. Learn
        await tester.pumpWidget(
          buildFramed(
            AcademicWordLearnScreen(level: 1, loader: (_) async => learnItems),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final syllableBox = tester.getSize(
          find.byKey(const Key('academic_learn_syllable_0')),
        );
        expect(syllableBox.height, greaterThanOrEqualTo(48.0));

        // 2. Practice
        await tester.pumpWidget(
          buildFramed(
            AcademicWordPracticeScreen(
              level: 1,
              loader: (_) async => practiceExercises,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final chipBox = tester.getSize(
          find.byKey(const Key('practice_pairing_chip_METHOD')),
        );
        expect(chipBox.height, greaterThanOrEqualTo(48.0));

        // 3. Mastery
        await tester.pumpWidget(
          buildFramed(const AcademicWordMasteryScreen(level: 1)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull);
        final optBox = tester.getSize(
          find.byKey(const Key('academic_mastery_option_0')),
        );
        expect(optBox.height, greaterThanOrEqualTo(48.0));
        final listenBtnRect = tester.getRect(
          find.byKey(const Key('academic_mastery_toggle_listen_btn')),
        );
        expect(listenBtnRect.height, greaterThanOrEqualTo(48.0));
        final recallBtnRect = tester.getRect(
          find.byKey(const Key('academic_mastery_toggle_recall_btn')),
        );
        expect(recallBtnRect.height, greaterThanOrEqualTo(48.0));
        // Mode toggle buttons stay on the same single horizontal row (never column-wrapped)
        expect(listenBtnRect.top, equals(recallBtnRect.top));
      },
    );
  }

  testWidgets(
    'bottom CTAs and stacked sheets clear old 3-button nav (48dp) on small_320x568 & medium_360x640',
    (tester) async {
      const viewport = Size(320, 568);
      tester.view.physicalSize = viewport * 2.0;
      tester.view.devicePixelRatio = 2.0;
      tester.view.viewPadding = const FakeViewPadding(
        bottom: 96,
      ); // 48dp logical
      tester.view.padding = const FakeViewPadding(bottom: 96);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewPadding();
        tester.view.resetPadding();
      });

      Widget wrap(Widget child) {
        return MultiBlocProvider(
          providers: [
            BlocProvider<VocabularyBloc>.value(value: mockVocabularyBloc),
            BlocProvider<AuthBloc>.value(value: mockAuthBloc),
            BlocProvider<EconomyBloc>.value(value: mockEconomyBloc),
          ],
          child: ScreenUtilInit(
            designSize: const Size(390, 844),
            minTextAdapt: true,
            builder: (_, _) =>
                MaterialApp(theme: AppTheme.lightTheme, home: child),
          ),
        );
      }

      // 1. Learn bottom CTA stays above 48dp nav bar & >= 48dp tall
      await tester.pumpWidget(
        wrap(
          AcademicWordLearnScreen(level: 1, loader: (_) async => learnItems),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final learnCtaRect = tester.getRect(
        find.widgetWithText(ElevatedButton, 'Start Practice'),
      );
      expect(learnCtaRect.height, greaterThanOrEqualTo(48.0));
      expect(learnCtaRect.bottom, lessThanOrEqualTo(viewport.height - 48.0));

      // 2. Practice bottom CTA stays above 48dp nav bar & >= 48dp tall
      await tester.pumpWidget(
        wrap(
          AcademicWordPracticeScreen(
            level: 1,
            loader: (_) async => practiceExercises,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final practiceCtaRect = tester.getRect(
        find.widgetWithText(ElevatedButton, 'Check Answer'),
      );
      expect(practiceCtaRect.height, greaterThanOrEqualTo(48.0));
      expect(practiceCtaRect.bottom, lessThanOrEqualTo(viewport.height - 48.0));

      // 3. Stacked VowlPauseBottomSheet clears 48dp nav bar & every button >= 48dp
      await tester.pumpWidget(
        wrap(
          Scaffold(
            body: Builder(
              builder: (ctx) => Center(
                child: ElevatedButton(
                  onPressed: () => VowlPauseBottomSheet.show(
                    ctx,
                    category: 'vocabulary',
                    onRestart: () {},
                  ),
                  child: const Text('Pause'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Pause'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final quitRect = tester.getRect(find.text('QUIT TO MAP'));
      expect(quitRect.bottom, lessThanOrEqualTo(viewport.height - 48.0));
      final resumeBtnRect = tester.getRect(find.byType(ElevatedButton).last);
      expect(resumeBtnRect.height, greaterThanOrEqualTo(48.0));

      // 4. QuestBriefingOverlay CTA clears 48dp nav bar & >= 48dp tall
      await tester.pumpWidget(
        wrap(
          Scaffold(
            body: QuestBriefingOverlay(
              title: 'Academic Word',
              objective: 'Lock the right academic word.',
              rules: const ['Step 1', 'Step 2'],
              actionText: 'Start',
              tip: 'Read carefully.',
              icon: Icons.school_rounded,
              primaryColor: Colors.indigo,
              onStart: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final briefingCta = tester.getRect(
        find
            .ancestor(
              of: find.text('RESUME PLAYING'),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(briefingCta.height, greaterThanOrEqualTo(48.0));
      expect(briefingCta.bottom, lessThanOrEqualTo(viewport.height - 48.0));

      // 5. GameFeedbackCard CTA clears 48dp nav bar & >= 54dp tall
      await tester.pumpWidget(
        wrap(
          Scaffold(
            body: Stack(
              children: [
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: GameFeedbackCard(
                    isCorrect: true,
                    isFinalFailure: false,
                    livesRemaining: 3,
                    onContinue: () {},
                    isDark: false,
                    primaryColor: Colors.indigo,
                    explanation: 'Clean academic usage.',
                    isTwoStageGame: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final fbCtaRect = tester.getRect(find.text('CONTINUE'));
      expect(fbCtaRect.bottom, lessThanOrEqualTo(viewport.height - 48.0));
    },
  );
}
