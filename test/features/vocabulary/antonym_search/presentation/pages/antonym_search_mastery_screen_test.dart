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
import 'package:vowl/features/vocabulary/antonym_search/data/datasources/antonym_weak_pair_vault.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/pages/antonym_search_mastery_screen.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/mastery_feedback_summary.dart';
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
    id: 'VOC_ANTONYMSEARCH_L1_Q1',
    type: QuestType.vocabulary,
    subtype: GameSubtype.antonymSearch,
    instruction: 'Match opposite pairs.',
    difficulty: 1,
    word: 'GENEROUS',
    correctAnswer: 'STINGY',
    synonyms: ['GENEROUS', 'HERE', 'RIGHT'],
    antonyms: ['STINGY', 'THERE', 'LEFT'],
    options: ['KIND', 'STINGY', 'FRUGAL', 'POLITE'],
    definition: "'Generous' gives freely; 'stingy' refuses to share.",
    usageExample: 'She was generous with tips, unlike her stingy neighbor.',
    hint: 'Pair GENEROUS with STINGY!',
    explanation: "'Generous' and 'stingy' are direct opposites.",
  );

  const questLevel101 = VocabularyQuest(
    id: 'VOC_ANTONYMSEARCH_L101_Q1',
    type: QuestType.vocabulary,
    subtype: GameSubtype.antonymSearch,
    instruction: 'Match opposite pairs.',
    difficulty: 1,
    word: 'SCARCE',
    correctAnswer: 'ABUNDANT',
    synonyms: ['SCARCE', 'RIGID', 'CANDID', 'TRANSIENT'],
    antonyms: ['ABUNDANT', 'FLEXIBLE', 'EVASIVE', 'ENDURING'],
    options: ['RARE', 'ABUNDANT', 'FEW', 'MINOR'],
    definition: 'High-precision contrast pairs.',
    hint: 'Pair SCARCE with ABUNDANT!',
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
      'has_seen_briefing_antonymSearch': true,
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
    when(
      () => mockAudioRecorder.startRecording(),
    ).thenAnswer((_) async => true);
    when(
      () => mockAudioRecorder.stopRecording(),
    ).thenAnswer((_) async => '/tmp/t.m4a');
    when(() => mockAudioRecorder.isRecording).thenReturn(false);
    when(() => mockAudioRecorder.dispose()).thenAnswer((_) async {});
    when(() => mockSpeechService.initializeStt()).thenAnswer((_) async => true);
    when(() => mockSpeechService.stop()).thenAnswer((_) async {});
    when(() => mockSpeechService.cancel()).thenAnswer((_) async {});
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
            home: AntonymSearchMasteryScreen(level: level),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  group('AntonymSearchMasteryScreen', () {
    test('AntonymSearchMasteryScreen typedef aliases AntonymSearchScreen', () {
      const screen = AntonymSearchMasteryScreen(level: 1);
      expect(screen, isA<AntonymSearchScreen>());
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

    testWidgets('renders SpeedChallengeTimer, 6-tile board, and clears pairs', (
      tester,
    ) async {
      await pumpMastery(tester);

      expect(find.byType(SpeedChallengeTimer), findsOneWidget);
      expect(find.text('Pairs 0/3'), findsOneWidget);
      expect(find.text('GENEROUS'), findsOneWidget);
      expect(find.text('STINGY'), findsOneWidget);

      // Tapping first tile updates live tactical target banner
      await tester.tap(find.text('GENEROUS'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Select the opposite of "GENEROUS"'), findsOneWidget);
      await tester.tap(find.text('STINGY'));
      await tester.pump(const Duration(milliseconds: 220));

      // Clear remaining 2 pairs
      for (final p in const [
        ['HERE', 'THERE'],
        ['RIGHT', 'LEFT'],
      ]) {
        await tester.tap(find.text(p[0]));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(find.text(p[1]));
        await tester.pump(const Duration(milliseconds: 220));
      }

      verify(() => mockVocabularyBloc.add(const SubmitAnswer(true))).called(1);

      // Simulate BLoC emitting answered-correct state to verify feedback summary
      final answered = initialLoaded.copyWith(
        answerStatus: AnswerStatus.correct,
      );
      when(() => mockVocabularyBloc.state).thenReturn(answered);
      streamController.add(answered);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(GameFeedbackCard), findsOneWidget);
      expect(find.byType(MasteryFeedbackSummary), findsOneWidget);

      // Flush remaining flutter_animate zero-delay timers before teardown.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
    });

    testWidgets('wrong pair submits SubmitAnswer(false) and records Vault', (
      tester,
    ) async {
      await pumpMastery(tester);

      await tester.tap(find.text('GENEROUS'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('HERE'));
      await tester.pump(const Duration(milliseconds: 260));

      verify(() => mockVocabularyBloc.add(const SubmitAnswer(false))).called(1);
      expect(find.textContaining('are not opposites'), findsOneWidget);
      expect(find.text('Review 1'), findsOneWidget);
      verify(() => mockTtsService.speak('GENEROUS')).called(1);
    });

    testWidgets(
      'Missed Pairs Review sheet opens Active Drill mini-blitz and clears pairs',
      (tester) async {
        final prefs = await SharedPreferences.getInstance();
        await AntonymWeakPairVault(
          prefs: prefs,
        ).recordMissedPair('GENEROUS', 'STINGY');

        await pumpMastery(tester);
        expect(find.text('Review 1'), findsOneWidget);

        await tester.tap(find.text('Review 1'));
        await tester.pumpAndSettle();
        expect(find.text('Missed Pairs'), findsOneWidget);
        expect(find.text('Practice these'), findsOneWidget);

        await tester.tap(find.text('Practice these'));
        await tester.pumpAndSettle();
        expect(
          find.text('Tap each word and its opposite to clear it'),
          findsOneWidget,
        );

        await tester.tap(find.text('GENEROUS').last);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(find.text('STINGY').last);
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.text('Nice work! All pairs cleared.'), findsOneWidget);
        expect(find.text('Back to game'), findsOneWidget);
        await tester.tap(find.text('Back to game'));
        await tester.pumpAndSettle();
        expect(find.text('Missed Pairs'), findsNothing);
      },
    );

    testWidgets('Level 101 expands board to 8 tiles (4 pairs)', (tester) async {
      const loaded101 = VocabularyLoaded(
        quests: [questLevel101],
        currentIndex: 0,
        livesRemaining: 3,
      );
      when(() => mockVocabularyBloc.state).thenReturn(loaded101);
      streamController.add(loaded101);

      await pumpMastery(tester, level: 101);
      expect(find.text('Pairs 0/4'), findsOneWidget);
      expect(find.text('SCARCE'), findsOneWidget);
      expect(find.text('ENDURING'), findsOneWidget);
    });
  });
}
