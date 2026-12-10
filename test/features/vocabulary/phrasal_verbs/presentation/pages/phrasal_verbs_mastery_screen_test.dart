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
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/pages/phrasal_verbs_mastery_screen.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/mastery_feedback_strip.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/mastery_socket_stage.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/mastery_twin_flip_card.dart';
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
    id: 'VOC_PHRASALVERBS_L1_Q1',
    type: QuestType.vocabulary,
    subtype: GameSubtype.phrasalVerbs,
    instruction: 'Snap the matching particle into the verb socket.',
    difficulty: 1,
    topicEmoji: '⏰',
    word: 'WAKE',
    correctAnswer: 'UP',
    options: ['UP', 'ON', 'OUT', 'OVER'],
    correctAnswerIndex: 0,
    definition: 'Stop sleeping and become alert.',
    synonyms: ['awaken'],
    contextSentence: 'My alarm rang at six, so I had to wake ___ early.',
    usageExample: 'My alarm woke me up at six.',
    collocations: ['wake me up'],
    wrongCollocations: ['wake up me'],
    antonyms: ['stay asleep'],
    literalVsFigurative: 'Literal: Open eyes.\nFigurative: Realize truth.',
    relatedWords: ['get up = leave bed', 'stay up = remain awake'],
    hint: 'Becoming conscious after sleep.',
    explanation: "'Wake up' means becoming alert.",
    textToSpeak: 'My alarm woke me up at six.',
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
      'has_seen_briefing_phrasalVerbs': true,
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
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => mockEconomyBloc.state).thenReturn(const EconomyState());
    when(() => mockEconomyBloc.stream).thenAnswer((_) => const Stream.empty());

    when(() => mockHapticService.selection()).thenAnswer((_) async {});
    when(() => mockHapticService.success()).thenAnswer((_) async {});
    when(() => mockHapticService.error()).thenAnswer((_) async {});
    when(() => mockHapticService.light()).thenAnswer((_) async {});
    when(() => mockHapticService.heavy()).thenAnswer((_) async {});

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
    await streamController.close();
    await di.sl.reset();
  });

  Widget buildApp(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    return MultiBlocProvider(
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
          home: const PhrasalVerbsMasteryScreen(level: 1),
        ),
      ),
    );
  }

  testWidgets(
    'typedef renders Socket Stage + SpeedChallengeTimer when loaded',
    (tester) async {
      await tester.pumpWidget(buildApp(tester));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(PhrasalVerbsScreen), findsOneWidget);
      expect(find.byType(SpeedChallengeTimer), findsOneWidget);
      expect(find.byType(MasterySocketStage), findsOneWidget);
    },
  );

  testWidgets('gates timer off during loading and error states', (
    tester,
  ) async {
    when(() => mockVocabularyBloc.state).thenReturn(const VocabularyLoading());
    await tester.pumpWidget(buildApp(tester));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(GameShimmerLoading), findsOneWidget);
    expect(find.byType(SpeedChallengeTimer), findsNothing);

    const errState = VocabularyError('Network issue');
    when(() => mockVocabularyBloc.state).thenReturn(errState);
    streamController.add(errState);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(GameErrorView), findsOneWidget);
    expect(find.byType(SpeedChallengeTimer), findsNothing);
  });

  testWidgets(
    'Stage 1 wrong tap submits false and Retry dispatches RetryCurrentQuestion',
    (tester) async {
      await tester.pumpWidget(buildApp(tester));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.ensureVisible(find.text('ON'));
      await tester.tap(find.text('ON'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      verify(() => mockVocabularyBloc.add(const SubmitAnswer(false))).called(1);

      final wrongState = initialLoaded.copyWith(
        livesRemaining: 2,
        wrongCount: 1,
        answerStatus: AnswerStatus.incorrect,
      );
      when(() => mockVocabularyBloc.state).thenReturn(wrongState);
      streamController.add(wrongState);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(GameFeedbackCard), findsOneWidget);

      await tester.ensureVisible(find.text('TRY AGAIN'));
      await tester.tap(find.text('TRY AGAIN'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      verify(
        () => mockVocabularyBloc.add(const RetryCurrentQuestion()),
      ).called(1);
    },
  );

  testWidgets(
    'Stage 1 snap flips to Stage 2 Twin Flip (no Skip, no TextField) and submits true',
    (tester) async {
      await tester.pumpWidget(buildApp(tester));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.ensureVisible(find.text('UP'));
      await tester.tap(find.text('UP'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(MasteryTwinFlipCard), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.textContaining('Skip'), findsNothing);

      await tester.ensureVisible(find.text('wake me up'));
      await tester.tap(find.text('wake me up'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      verify(() => mockVocabularyBloc.add(const SubmitAnswer(true))).called(1);

      final correctState = initialLoaded.copyWith(
        answerStatus: AnswerStatus.correct,
      );
      when(() => mockVocabularyBloc.state).thenReturn(correctState);
      streamController.add(correctState);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(MasteryFeedbackStrip), findsOneWidget);
    },
  );

  testWidgets(
    'supports Draggable drop onto socket and resets cleanly on VocabularyLoading',
    (tester) async {
      await tester.pumpWidget(buildApp(tester));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Drag particle tile UP onto the socket
      final source = find.text('UP');
      final target = find.text('WAKE  +  [ ? ]');
      await tester.ensureVisible(source);
      await tester.drag(
        source,
        tester.getCenter(target) - tester.getCenter(source),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(MasteryTwinFlipCard), findsOneWidget);

      // Pause -> Restart emits VocabularyLoading, then fresh VocabularyLoaded
      when(
        () => mockVocabularyBloc.state,
      ).thenReturn(const VocabularyLoading());
      streamController.add(const VocabularyLoading());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      when(() => mockVocabularyBloc.state).thenReturn(initialLoaded);
      streamController.add(initialLoaded);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(MasterySocketStage), findsOneWidget);
      expect(find.byType(MasteryTwinFlipCard), findsNothing);
    },
  );
}
