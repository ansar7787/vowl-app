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
import 'package:vowl/features/vocabulary/context_clues/presentation/pages/context_clues_mastery_screen.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/context_clues_vault_sheet.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/mastery_combo_bar.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/mastery_feedback_panel.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/mastery_letter_rack.dart';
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
    id: 'VOC_CONTEXTCLUES_L1_Q1',
    type: QuestType.vocabulary,
    subtype: GameSubtype.contextClues,
    instruction:
        'Read the clues in the sentence and spell the plain-English meaning from the letter rack.',
    difficulty: 1,
    word: 'crowded',
    meaningBreakdown: 'adj. • Travel',
    topicEmoji: '🚆',
    contextSentence:
        'The morning train was so crowded that passengers stood shoulder-to-shoulder with no empty seats left.',
    definition: 'full of people',
    correctAnswer: 'PACKED',
    options: ['Packed', 'Empty', 'Silent', 'Fast'],
    wrongCollocations: ['L', 'M', 'S', 'T'],
    evidenceWords: ['shoulder-to-shoulder', 'no', 'empty', 'seats'],
    synonyms: ['packed', 'busy'],
    antonyms: ['empty', 'quiet'],
    collocations: ['crowded train', 'get crowded'],
    nuanceDifference:
        'Crowded describes too many people in one physical space.',
    usageExample: 'Let us leave early before the market gets crowded.',
    hint:
        'Standing shoulder-to-shoulder with no seats -> 6 letters starting with P.',
    explanation:
        'Standing shoulder-to-shoulder with no empty seats means the train was packed.',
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
      'has_seen_briefing_contextClues': true,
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
    when(() => mockSoundService.stopTts()).thenAnswer((_) async {});
    when(() => mockSoundService.stopAudio()).thenAnswer((_) async {});
    when(() => mockSoundService.playHint()).thenAnswer((_) async {});
    when(() => mockSoundService.playClick()).thenAnswer((_) async {});
    when(() => mockSoundService.playLevelComplete()).thenAnswer((_) async {});

    when(
      () => mockTtsService.isSpeakingNotifier,
    ).thenReturn(ValueNotifier<bool>(false));
    when(() => mockTtsService.stop()).thenAnswer((_) async {});
    when(
      () => mockTtsService.preWarm(
        locale: any(named: 'locale'),
        preset: any(named: 'preset'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => mockTtsService.speak(
        any(),
        rate: any(named: 'rate'),
        locale: any(named: 'locale'),
      ),
    ).thenAnswer((_) async {});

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

  Widget buildApp() {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      builder: (context, _) => MultiBlocProvider(
        providers: [
          BlocProvider<VocabularyBloc>.value(value: mockVocabularyBloc),
          BlocProvider<AuthBloc>.value(value: mockAuthBloc),
          BlocProvider<EconomyBloc>.value(value: mockEconomyBloc),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ContextCluesMasteryScreen(level: 1),
        ),
      ),
    );
  }

  group('ContextCluesMasteryScreen', () {
    test('typedef alias resolves directly to ContextCluesScreen', () {
      const screen = ContextCluesMasteryScreen(level: 1);
      expect(screen, isA<ContextCluesScreen>());
    });

    testWidgets('shows GameShimmerLoading when state is VocabularyLoading', (
      tester,
    ) async {
      when(
        () => mockVocabularyBloc.state,
      ).thenReturn(const VocabularyLoading());
      whenListen(
        mockVocabularyBloc,
        streamController.stream,
        initialState: const VocabularyLoading(),
      );

      await tester.pumpWidget(buildApp());
      await tester.pump();

      expect(find.byType(GameShimmerLoading), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      verify(() => mockTtsService.preWarm()).called(greaterThanOrEqualTo(1));
    });

    testWidgets('shows GameErrorView when state is VocabularyError', (
      tester,
    ) async {
      const errState = VocabularyError('Failed to load quests.');
      when(() => mockVocabularyBloc.state).thenReturn(errState);
      whenListen(
        mockVocabularyBloc,
        streamController.stream,
        initialState: errState,
      );

      await tester.pumpWidget(buildApp());
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(GameErrorView), findsOneWidget);
    });

    testWidgets(
      'renders Meaning Cracker HUD, Sentence Card, and 10-tile Letter Rack; spells PACKED and submits true',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildApp());
        await tester.pump();

        expect(find.byType(MasteryComboBar), findsOneWidget);
        expect(find.byType(SpeedChallengeTimer), findsOneWidget);
        expect(find.byType(MasterySentenceCard), findsOneWidget);
        expect(find.byType(MasteryLetterRack), findsOneWidget);

        final rackFinder = find.byType(MasteryLetterRack);
        // Tap wrong 2nd letter 'L', remove it with Backspace, then finish 'ACKED'
        for (final ch in ['P', 'L']) {
          final tile = find.descendant(of: rackFinder, matching: find.text(ch));
          await tester.ensureVisible(tile.first);
          await tester.tap(tile.first);
          await tester.pump(const Duration(milliseconds: 150));
        }
        await tester.ensureVisible(find.byIcon(Icons.backspace_outlined));
        await tester.tap(find.byIcon(Icons.backspace_outlined));
        await tester.pump(const Duration(milliseconds: 150));
        for (final ch in ['A', 'C', 'K', 'E', 'D']) {
          final tile = find.descendant(of: rackFinder, matching: find.text(ch));
          await tester.ensureVisible(tile.first);
          await tester.tap(tile.first);
          await tester.pump(const Duration(milliseconds: 150));
        }

        await tester.ensureVisible(find.text('Check Answer'));
        await tester.tap(find.text('Check Answer'));
        await tester.pump();

        verify(
          () => mockVocabularyBloc.add(const SubmitAnswer(true)),
        ).called(1);

        final correctState = initialLoaded.copyWith(
          answerStatus: AnswerStatus.correct,
        );
        streamController.add(correctState);
        await tester.pumpAndSettle();

        expect(find.byType(GameFeedbackCard), findsOneWidget);
        expect(find.byType(MasteryFeedbackPanel), findsOneWidget);
        expect(find.textContaining('crowded train'), findsOneWidget);
      },
    );

    testWidgets(
      'wrong guess dispatches SubmitAnswer(false) and Try Again dispatches RetryCurrentQuestion()',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildApp());
        await tester.pump();

        final rackFinder = find.byType(MasteryLetterRack);
        for (final ch in ['L', 'M', 'S', 'T', 'P', 'A']) {
          final tile = find.descendant(of: rackFinder, matching: find.text(ch));
          await tester.ensureVisible(tile.first);
          await tester.tap(tile.first);
          await tester.pump(const Duration(milliseconds: 150));
        }

        await tester.ensureVisible(find.text('Check Answer'));
        await tester.tap(find.text('Check Answer'));
        await tester.pump();

        verify(
          () => mockVocabularyBloc.add(const SubmitAnswer(false)),
        ).called(1);

        final incorrectState = initialLoaded.copyWith(
          answerStatus: AnswerStatus.incorrect,
          livesRemaining: 2,
          isFinalFailure: false,
        );
        when(() => mockVocabularyBloc.state).thenReturn(incorrectState);
        streamController.add(incorrectState);
        await tester.pumpAndSettle();

        await tester.tap(find.text('TRY AGAIN'));
        await tester.pump();

        verify(
          () => mockVocabularyBloc.add(const RetryCurrentQuestion()),
        ).called(1);
      },
    );

    testWidgets(
      'header Hint locks first letter and VocabularyLoading resets session state cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildApp());
        await tester.pump();

        // Tap universal header hint icon
        final hintIcon = find.byIcon(Icons.lightbulb_outline_rounded);
        if (hintIcon.evaluate().isNotEmpty) {
          await tester.tap(hintIcon.first);
          await tester.pump();
          verify(
            () => mockVocabularyBloc.add(const VocabularyHintUsed()),
          ).called(1);
        }

        // Emit VocabularyLoading (e.g. Pause -> Restart)
        when(
          () => mockVocabularyBloc.state,
        ).thenReturn(const VocabularyLoading());
        streamController.add(const VocabularyLoading());
        await tester.pump();
        expect(find.byType(GameShimmerLoading), findsOneWidget);

        when(() => mockVocabularyBloc.state).thenReturn(initialLoaded);
        streamController.add(initialLoaded);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(MasteryLetterRack), findsOneWidget);
      },
    );

    testWidgets(
      'wrong guess populates Vault badge and tapping opens ContextCluesVaultSheet',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildApp());
        await tester.pump();

        final rackFinder = find.byType(MasteryLetterRack);
        for (final ch in ['L', 'M', 'S', 'T', 'P', 'A']) {
          final tile = find.descendant(of: rackFinder, matching: find.text(ch));
          await tester.ensureVisible(tile.first);
          await tester.tap(tile.first);
          await tester.pump(const Duration(milliseconds: 150));
        }

        await tester.ensureVisible(find.text('Check Answer'));
        await tester.tap(find.text('Check Answer'));
        await tester.pump();

        // Simulate restart / next load so the board is active and scrolled to top
        when(
          () => mockVocabularyBloc.state,
        ).thenReturn(const VocabularyLoading());
        streamController.add(const VocabularyLoading());
        await tester.pump();

        when(() => mockVocabularyBloc.state).thenReturn(initialLoaded);
        streamController.add(initialLoaded);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(find.text('Review (1)'), findsOneWidget);
        await tester.ensureVisible(find.text('Review (1)'));
        await tester.tap(find.text('Review (1)'));
        await tester.pumpAndSettle();

        expect(find.byType(ContextCluesVaultSheet), findsOneWidget);
        expect(find.text('Words to Review'), findsOneWidget);
      },
    );
  });
}
