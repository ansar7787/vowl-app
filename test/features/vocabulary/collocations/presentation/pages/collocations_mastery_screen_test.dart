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
import 'package:vowl/features/vocabulary/collocations/presentation/pages/collocations_mastery_screen.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_double_lock_board.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_mastery_feedback.dart';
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
    id: 'VOC_COLLOCATIONS_L1_MASTERY_Q1',
    type: QuestType.vocabulary,
    subtype: GameSubtype.collocations,
    instruction: 'Lock both natural pairs.',
    difficulty: 1,
    topicEmoji: '🚗',
    word: 'HEAVY / SET',
    correctAnswer: 'heavy traffic',
    contextSentence: 'We hit ___ ___ on the bridge.',
    usageExample: 'Did you ___ ___ for six?',
    collocations: ['heavy traffic', 'set an alarm'],
    evidenceWords: ['heavy', 'set'],
    options: ['heavy', 'set', 'big', 'traffic', 'an alarm', 'put'],
    definition: 'Natural pairs: heavy traffic and set an alarm.',
    explanation: 'Traffic takes HEAVY; alarms take SET.',
    nuanceDifference: 'HEAVY = congestion; SET = configure a timer.',
    hint: 'HEAVY traffic + SET an alarm.',
  );

  const quest100 = VocabularyQuest(
    id: 'VOC_COLLOCATIONS_L100_MASTERY_Q1',
    type: QuestType.vocabulary,
    subtype: GameSubtype.collocations,
    instruction: 'Lock both natural pairs.',
    difficulty: 3,
    topicEmoji: '🏆',
    word: 'MEET / REACH',
    correctAnswer: 'meet expectations',
    contextSentence: 'The product ___ ___ on launch day.',
    usageExample: 'Both sides ___ ___ after talks.',
    collocations: ['meet expectations', 'reach compromise'],
    evidenceWords: ['meet', 'reach'],
    options: [
      'meet',
      'reach',
      'expectations',
      'compromise',
      'touch',
      'arrive',
      'hit',
      'win',
    ],
    hint: 'Expectations = MEET; compromise = REACH.',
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
    registerFallbackValue(const VocabularyHintUsed());
  });

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({
      'has_seen_briefing_collocations': true,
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
          splitScreenMode: true,
          builder: (context, _) => MaterialApp(
            theme: AppTheme.lightTheme,
            home: CollocationsMasteryScreen(level: level),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  group('CollocationsMasteryScreen', () {
    test('CollocationsMasteryScreen typedef aliases CollocationsScreen', () {
      const screen = CollocationsMasteryScreen(level: 1);
      expect(screen, isA<CollocationsScreen>());
    });

    testWidgets('shows GameShimmerLoading on VocabularyLoading', (
      tester,
    ) async {
      when(
        () => mockVocabularyBloc.state,
      ).thenReturn(const VocabularyLoading());
      await pumpMastery(tester);
      expect(find.byType(GameShimmerLoading), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('shows GameErrorView on VocabularyError', (tester) async {
      when(
        () => mockVocabularyBloc.state,
      ).thenReturn(const VocabularyError('Failed to load'));
      await pumpMastery(tester);
      expect(find.byType(GameErrorView), findsOneWidget);
    });

    testWidgets('renders Double-Lock board and submits correct on 2 locks', (
      tester,
    ) async {
      await pumpMastery(tester);
      expect(find.byType(SpeedChallengeTimer), findsOneWidget);
      expect(find.byType(CollocationDoubleLockBoard), findsOneWidget);

      await tester.tap(find.text('heavy'));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.text('traffic'));
      await tester.pump(const Duration(milliseconds: 260));

      await tester.tap(find.text('set'));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.text('an alarm'));
      await tester.pump(const Duration(milliseconds: 260));

      verify(() => mockVocabularyBloc.add(const SubmitAnswer(true))).called(1);
    });

    testWidgets('submits wrong answer on mismatched pair', (tester) async {
      await pumpMastery(tester);

      await tester.tap(find.text('heavy'));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.text('an alarm'));
      await tester.pump(const Duration(milliseconds: 260));

      verify(() => mockVocabularyBloc.add(const SubmitAnswer(false))).called(1);
    });

    testWidgets('renders 8 tiles at Level 100 and GameFeedbackCard on answer', (
      tester,
    ) async {
      const unanswered100 = VocabularyLoaded(
        quests: [quest100],
        currentIndex: 0,
        livesRemaining: 3,
        answerStatus: AnswerStatus.unanswered,
      );
      const answered100 = VocabularyLoaded(
        quests: [quest100],
        currentIndex: 0,
        livesRemaining: 3,
        answerStatus: AnswerStatus.correct,
      );
      when(() => mockVocabularyBloc.state).thenReturn(unanswered100);
      whenListen(
        mockVocabularyBloc,
        streamController.stream,
        initialState: unanswered100,
      );

      await pumpMastery(tester, level: 100);
      expect(find.text('touch'), findsOneWidget);
      expect(find.text('win'), findsOneWidget);

      when(() => mockVocabularyBloc.state).thenReturn(answered100);
      streamController.add(answered100);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(GameFeedbackCard), findsOneWidget);
      expect(find.byType(CollocationMasteryFeedback), findsOneWidget);
      expect(
        find.text('The product meet expectations on launch day.'),
        findsOneWidget,
      );
      expect(
        find.text('Both sides reach compromise after talks.'),
        findsOneWidget,
      );
    });

    testWidgets('VocabularyLoading resets board cleanly for Pause -> Restart', (
      tester,
    ) async {
      await pumpMastery(tester);

      await tester.tap(find.text('heavy'));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.text('traffic'));
      await tester.pump(const Duration(milliseconds: 260));
      expect(find.text('Streak x1'), findsOneWidget);
      expect(find.text('Best x1'), findsOneWidget);

      when(
        () => mockVocabularyBloc.state,
      ).thenReturn(const VocabularyLoading());
      streamController.add(const VocabularyLoading());
      await tester.pump();

      when(() => mockVocabularyBloc.state).thenReturn(initialLoaded);
      streamController.add(initialLoaded);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Word Match'), findsOneWidget);
    });
  });
}
