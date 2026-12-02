import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/network/network_info.dart';
import 'package:vowl/core/presentation/game_mechanics/shared/speed_challenge_timer.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/game_feedback_card.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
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
import 'package:vowl/features/vocabulary/academic_word/presentation/pages/academic_word_mastery_screen.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/widgets/academic_mastery_blind_recall.dart';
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
  late StreamController<VocabularyState> streamController;

  const quest1 = VocabularyQuest(
    id: 'VOC_ACADEMICWORD_L1_MASTERY_Q1',
    type: QuestType.vocabulary,
    subtype: GameSubtype.academicWord,
    instruction: 'Snap the academic word and verify the claim.',
    difficulty: 1,
    word: 'METHOD',
    academicField: 'Healthcare',
    passage:
        'The clinic introduced a faster [TARGET] for checking patients in.',
    contextSentence:
        'The clinic introduced a faster METHOD for checking patients in.',
    definition: 'A planned, step-by-step way of doing a task.',
    meaningBreakdown: '/ˈmeθ.əd/ • Noun • Frame: method for + -ing',
    usageExample:
        'Engineers tested a safer method for cooling laptop batteries.',
    options: ['METHOD', 'ACCIDENT', 'RUMOR', 'EXCUSE'],
    correctAnswer: 'METHOD',
    correctAnswerIndex: 0,
    wrongCollocations: [
      'The team followed a careful method to forgetting every rule.',
      'FLAWED',
      "Flawed grammar: 'method' pairs with 'for + -ing', not 'to forgetting'.",
    ],
    hint: 'Choose the noun meaning an organized procedure.',
    explanation: 'METHOD fits because check-in is an organized procedure.',
  );

  const initialLoaded = VocabularyLoaded(
    quests: [quest1],
    currentIndex: 0,
    livesRemaining: 3,
    wrongCount: 0,
    hintUsed: false,
    hintsAvailable: 2,
    answerStatus: AnswerStatus.unanswered,
  );

  setUpAll(() {
    registerFallbackValue(_FakeVocabularyEvent());
    registerFallbackValue(_FakeVocabularyState());
    registerFallbackValue(_FakeEconomyEvent());
    registerFallbackValue(_FakeEconomyState());
    registerFallbackValue(const SubmitAnswer(true));
    registerFallbackValue(const SubmitAnswer(false));
    registerFallbackValue(const RetryCurrentQuestion());
    registerFallbackValue(const VocabularyHintUsed());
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
    streamController = StreamController<VocabularyState>.broadcast();

    when(() => mockVocabularyBloc.state).thenReturn(initialLoaded);
    whenListen(
      mockVocabularyBloc,
      streamController.stream,
      initialState: initialLoaded,
    );

    when(() => mockAuthBloc.state).thenReturn(
      AuthState.authenticated(
        const UserEntity(
          id: 'u1',
          email: 'u1@vowl.app',
          displayName: 'Learner',
          hintCount: 3,
        ),
      ),
    );
    when(
      () => mockAuthBloc.stream,
    ).thenAnswer((_) => const Stream<AuthState>.empty());
    when(() => mockEconomyBloc.state).thenReturn(const EconomyState());
    when(
      () => mockEconomyBloc.stream,
    ).thenAnswer((_) => const Stream<EconomyState>.empty());

    when(() => mockHapticService.selection()).thenAnswer((_) async {});
    when(() => mockHapticService.success()).thenAnswer((_) async {});
    when(() => mockHapticService.error()).thenAnswer((_) async {});
    when(() => mockHapticService.light()).thenAnswer((_) async {});
    when(() => mockHapticService.heavy()).thenAnswer((_) async {});
    when(() => mockHapticService.warning()).thenAnswer((_) async {});

    when(() => mockSoundService.playCorrect()).thenAnswer((_) async {});
    when(
      () => mockSoundService.playCorrect(comboStep: any(named: 'comboStep')),
    ).thenAnswer((_) async {});
    when(() => mockSoundService.playWrong()).thenAnswer((_) async {});
    when(() => mockSoundService.playTts(any())).thenAnswer((_) async {});
    when(() => mockSoundService.stopTts()).thenAnswer((_) async {});
    when(() => mockSoundService.stopAudio()).thenAnswer((_) async {});
    when(() => mockSoundService.playHint()).thenAnswer((_) async {});
    when(() => mockSoundService.playClick()).thenAnswer((_) async {});
    when(() => mockSoundService.playLevelComplete()).thenAnswer((_) async {});
    when(() => mockSoundService.playFile(any())).thenAnswer((_) async {});

    when(
      () => mockTtsService.isSpeakingNotifier,
    ).thenReturn(ValueNotifier<bool>(false));
    when(
      () => mockTtsService.preWarm(locale: any(named: 'locale')),
    ).thenAnswer((_) async {});
    when(() => mockTtsService.stop()).thenAnswer((_) async {});
    when(
      () => mockTtsService.speak(
        any(),
        rate: any(named: 'rate'),
        locale: any(named: 'locale'),
      ),
    ).thenAnswer((_) async {});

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
    await streamController.close();
    VowlMotion.lowAnimationModeOverride.value = false;
    await di.sl.reset();
  });

  Future<void> pumpMastery(WidgetTester tester, {int level = 1}) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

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
            home: AcademicWordMasteryScreen(level: level),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  test(
    'AcademicWordMasteryScreen is a typedef alias for AcademicWordScreen',
    () {
      expect(AcademicWordMasteryScreen, equals(AcademicWordScreen));
    },
  );

  testWidgets('renders GameShimmerLoading on VocabularyLoading state', (
    tester,
  ) async {
    const loadingState = VocabularyLoading();
    when(() => mockVocabularyBloc.state).thenReturn(loadingState);
    whenListen(
      mockVocabularyBloc,
      Stream<VocabularyState>.value(loadingState),
      initialState: loadingState,
    );

    await pumpMastery(tester);
    expect(find.byType(GameShimmerLoading), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('renders GameErrorView on VocabularyError state', (tester) async {
    const errState = VocabularyError('Network error');
    when(() => mockVocabularyBloc.state).thenReturn(errState);
    whenListen(
      mockVocabularyBloc,
      Stream<VocabularyState>.value(errState),
      initialState: errState,
    );

    await pumpMastery(tester);
    expect(find.byType(GameErrorView), findsOneWidget);
    expect(find.text('Network error'), findsOneWidget);
  });

  testWidgets(
    'runs Stage 1 Manuscript Lock -> Stage 2 Reviewer Verdict -> GameFeedbackCard & streak',
    (tester) async {
      await pumpMastery(tester);

      verify(
        () => mockVocabularyBloc.add(
          const FetchVocabularyQuests(
            gameType: GameSubtype.academicWord,
            level: 1,
          ),
        ),
      ).called(1);

      verify(() => mockTtsService.preWarm(locale: 'en-US')).called(1);

      expect(find.byType(SpeedChallengeTimer), findsOneWidget);
      expect(
        find.byKey(const Key('academic_mastery_streak_pill')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('academic_mastery_rank_badge')),
        findsOneWidget,
      );
      expect(find.text('Beginner'), findsOneWidget);
      expect(find.text('In Progress'), findsOneWidget);

      // Toggle Spell It (Pro Recall) -> displays zero-options letter tiles, then toggle back cleanly
      await tester.pump(const Duration(milliseconds: 200));
      await tester.ensureVisible(
        find.byKey(const Key('academic_mastery_toggle_recall_btn')),
      );
      await tester.tap(
        find.byKey(const Key('academic_mastery_toggle_recall_btn')),
        warnIfMissed: false,
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        find.byKey(const Key('academic_mastery_blind_recall')),
        findsOneWidget,
      );
      await tester.ensureVisible(
        find.byKey(const Key('academic_mastery_toggle_recall_btn')),
      );
      await tester.tap(
        find.byKey(const Key('academic_mastery_toggle_recall_btn')),
        warnIfMissed: false,
      );
      await tester.pump(const Duration(milliseconds: 200));

      // Toggle Listen Only -> masks printed text, reveals speaker card, speaks prompt, then toggle back
      await tester.ensureVisible(
        find.byKey(const Key('academic_mastery_toggle_listen_btn')),
      );
      await tester.tap(
        find.byKey(const Key('academic_mastery_toggle_listen_btn')),
        warnIfMissed: false,
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        find.byKey(const Key('academic_mastery_listen_only_box')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const Key('academic_mastery_listen_prompt_btn')),
        warnIfMissed: false,
      );
      await tester.pump(const Duration(milliseconds: 200));
      verify(
        () => mockTtsService.speak(
          'The clinic introduced a faster blank for checking patients in.',
        ),
      ).called(1);
      await tester.tap(
        find.byKey(const Key('academic_mastery_toggle_listen_btn')),
        warnIfMissed: false,
      );
      await tester.pump(const Duration(milliseconds: 200));

      // Tap Stage 1 correct option -> locks Stage 1 & reveals Stage 2
      await tester.tap(find.byKey(const Key('academic_mastery_option_0')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Step 1 Done'), findsOneWidget);
      expect(
        find.byKey(const Key('academic_mastery_review_panel')),
        findsOneWidget,
      );

      // Stage 2: claim is FLAWED -> tap Flag Flaw
      await tester.ensureVisible(
        find.byKey(const Key('academic_mastery_flag_flaw_btn')),
      );
      await tester.tap(find.byKey(const Key('academic_mastery_flag_flaw_btn')));
      await tester.pump();

      verify(() => mockVocabularyBloc.add(const SubmitAnswer(true))).called(1);

      // Emit correct state from bloc -> shows GameFeedbackCard with Stage-2 verdict note
      final correctState = initialLoaded.copyWith(
        answerStatus: AnswerStatus.correct,
      );
      when(() => mockVocabularyBloc.state).thenReturn(correctState);
      streamController.add(correctState);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      expect(find.byType(GameFeedbackCard), findsOneWidget);
      expect(find.text('Why'), findsOneWidget);
      expect(find.text('1 • 1x'), findsOneWidget);
    },
  );

  testWidgets(
    'Stage 1 mistake shows GameFeedbackCard & Continue dispatches RetryCurrentQuestion',
    (tester) async {
      await pumpMastery(tester);

      await tester.tap(find.byKey(const Key('academic_mastery_option_1')));
      await tester.pump();

      verify(() => mockVocabularyBloc.add(const SubmitAnswer(false))).called(1);

      final wrongState = initialLoaded.copyWith(
        livesRemaining: 2,
        wrongCount: 1,
        answerStatus: AnswerStatus.incorrect,
        isFinalFailure: false,
      );
      when(() => mockVocabularyBloc.state).thenReturn(wrongState);
      streamController.add(wrongState);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      expect(find.byType(GameFeedbackCard), findsOneWidget);
      expect(find.text('Word Note'), findsNothing);
      await tester.tap(find.text('TRY AGAIN'));
      await tester.pump();

      verify(
        () => mockVocabularyBloc.add(const RetryCurrentQuestion()),
      ).called(1);
    },
  );

  testWidgets(
    'AcademicMasteryBlindRecall clears picked letters when retry re-enables the same word',
    (tester) async {
      var disabled = false;
      late StateSetter outerSetState;
      String? submitted;

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          minTextAdapt: true,
          builder: (_, _) => MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: StatefulBuilder(
                builder: (_, setState) {
                  outerSetState = setState;
                  return AcademicMasteryBlindRecall(
                    targetWord: 'CAT',
                    primaryColor: Colors.indigo,
                    isDisabled: disabled,
                    onWordCompleted: (w) => submitted = w,
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Pick first 3 letters -> triggers submission, then simulate wrong-answer lock
      await tester.tap(find.byKey(const Key('academic_blind_letter_0')));
      await tester.tap(find.byKey(const Key('academic_blind_letter_1')));
      await tester.tap(find.byKey(const Key('academic_blind_letter_2')));
      await tester.pump();
      expect(submitted, isNotNull);

      outerSetState(() => disabled = true);
      await tester.pump();
      // Backspace icon visible while letters were filled
      expect(find.byIcon(Icons.backspace_rounded), findsOneWidget);

      // Retry re-enables the same word -> picked slots clear automatically
      outerSetState(() => disabled = false);
      await tester.pump();
      expect(find.byIcon(Icons.backspace_rounded), findsNothing);
    },
  );
}
