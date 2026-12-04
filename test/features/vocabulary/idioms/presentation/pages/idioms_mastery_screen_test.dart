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
import 'package:vowl/features/vocabulary/idioms/presentation/pages/idioms_mastery_screen.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_mastery_recall_card.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_mastery_swipe_deck.dart';
import 'package:vowl/features/vocabulary/presentation/bloc/vocabulary_bloc.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_in_app_keyboard.dart';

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
    id: 'VOC_IDIOMS_L1_MASTERY_Q1',
    type: QuestType.vocabulary,
    subtype: GameSubtype.idioms,
    instruction: "Coworker: 'Worried?' You: 'No, it will be a ___.'",
    difficulty: 1,
    clueType: 'Daily Life',
    word: 'PIECE OF CAKE',
    options: ['HIT THE ROAD', 'PIECE OF CAKE', 'BREAK THE ICE', 'TIME FLIES'],
    correctAnswer: 'PIECE OF CAKE',
    correctAnswerIndex: 1,
    definition: 'Very easy to finish.',
    explanation: "'Piece of cake' means effortless.",
    literalVsFigurative: 'Literal: A dessert slice | Figurative: Effortless.',
    nuanceDifference: 'Casual — avoid in formal reports.',
    hint: 'A sweet dessert phrase.',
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
    SharedPreferences.setMockInitialValues({'has_seen_briefing_idioms': true});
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
    await di.sl.reset();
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
        builder: (_, _) => MaterialApp(theme: AppTheme.lightTheme, home: child),
      ),
    );
  }

  group('IdiomsMasteryScreen', () {
    test('IdiomsMasteryScreen is a typedef alias for IdiomsScreen', () {
      expect(IdiomsMasteryScreen, equals(IdiomsScreen));
    });

    testWidgets(
      'shows GameShimmerLoading on VocabularyLoading and GameErrorView on VocabularyError',
      (tester) async {
        when(
          () => mockVocabularyBloc.state,
        ).thenReturn(const VocabularyLoading());
        await tester.pumpWidget(wrap(const IdiomsMasteryScreen(level: 1)));
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byType(GameShimmerLoading), findsOneWidget);

        const errState = VocabularyError('Unable to load quests');
        when(() => mockVocabularyBloc.state).thenReturn(errState);
        streamController.add(errState);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byType(GameErrorView), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 50));
      },
    );

    testWidgets(
      'renders Rapid Idiom Swipe Rush, passes wrong cards, and locks right card',
      (tester) async {
        await tester.pumpWidget(wrap(const IdiomsMasteryScreen(level: 1)));
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(IdiomsMasterySwipeDeck), findsOneWidget);
        expect(find.byType(SpeedChallengeTimer), findsOneWidget);

        // Skip any shuffled distractors until PIECE OF CAKE reaches the top.
        for (
          var attempt = 0;
          attempt < 4 && find.text('PIECE OF CAKE').evaluate().isEmpty;
          attempt++
        ) {
          await tester.ensureVisible(find.text('Skip'));
          await tester.tap(find.text('Skip'));
          await tester.pump(const Duration(milliseconds: 150));
        }
        expect(find.text('PIECE OF CAKE'), findsOneWidget);

        // Tap Choose on PIECE OF CAKE -> submits true
        await tester.ensureVisible(find.text('Choose'));
        await tester.tap(find.text('Choose'));
        await tester.pump(const Duration(milliseconds: 150));
        verify(
          () => mockVocabularyBloc.add(const SubmitAnswer(true)),
        ).called(1);

        const answeredCorrect = VocabularyLoaded(
          quests: [quest1],
          currentIndex: 0,
          livesRemaining: 3,
          answerStatus: AnswerStatus.correct,
        );
        when(() => mockVocabularyBloc.state).thenReturn(answeredCorrect);
        streamController.add(answeredCorrect);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byType(GameFeedbackCard), findsOneWidget);
        expect(find.textContaining('Note:'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'anti-guess guard submits false when Skip is tapped on target or Choose on wrong card',
      (tester) async {
        await tester.pumpWidget(wrap(const IdiomsMasteryScreen(level: 1)));
        await tester.pump(const Duration(milliseconds: 500));

        final isTargetOnTop = find.text('PIECE OF CAKE').evaluate().isNotEmpty;
        if (isTargetOnTop) {
          // Skipping the real answer triggers anti-guess miss -> SubmitAnswer(false).
          await tester.ensureVisible(find.text('Skip'));
          await tester.tap(find.text('Skip'));
        } else {
          // Choosing a wrong card submits false.
          await tester.ensureVisible(find.text('Choose'));
          await tester.tap(find.text('Choose'));
        }
        await tester.pump(const Duration(milliseconds: 50));
        verify(
          () => mockVocabularyBloc.add(const SubmitAnswer(false)),
        ).called(1);
      },
    );

    testWidgets('uses 11s timer at Level 100 for Swipe Rush', (tester) async {
      await tester.pumpWidget(wrap(const IdiomsMasteryScreen(level: 100)));
      await tester.pump(const Duration(milliseconds: 500));

      final timer = tester.widget<SpeedChallengeTimer>(
        find.byType(SpeedChallengeTimer),
      );
      expect(timer.durationSeconds, 11);
    });

    testWidgets(
      'final quest in multi-quest Mastery round uses 22s Timed Recall keyboard',
      (tester) async {
        const finalState = VocabularyLoaded(
          quests: [quest1, quest1],
          currentIndex: 1,
          livesRemaining: 3,
        );
        when(() => mockVocabularyBloc.state).thenReturn(finalState);

        await tester.pumpWidget(wrap(const IdiomsMasteryScreen(level: 1)));
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(IdiomsMasteryRecallCard), findsOneWidget);
        expect(find.byType(IdiomsMasterySwipeDeck), findsNothing);
        expect(find.byType(VocabularyInAppKeyboard), findsOneWidget);

        final timer = tester.widget<SpeedChallengeTimer>(
          find.byType(SpeedChallengeTimer),
        );
        expect(timer.durationSeconds, 22);

        for (final ch in 'piece of cake'.split('')) {
          final keyFinder = ch == ' '
              ? find.byKey(const ValueKey('idioms_mastery_qwerty_space'))
              : find.byKey(ValueKey('idioms_mastery_qwerty_$ch'));
          await tester.ensureVisible(keyFinder);
          await tester.tap(keyFinder);
          await tester.pump(const Duration(milliseconds: 20));
        }

        await tester.ensureVisible(find.text('Check Answer'));
        await tester.tap(find.text('Check Answer'));
        await tester.pump(const Duration(milliseconds: 200));

        verify(
          () => mockVocabularyBloc.add(const SubmitAnswer(true)),
        ).called(1);
      },
    );

    testWidgets(
      'speaker button speaks blanked prompt without spoiling answer before solving',
      (tester) async {
        await tester.pumpWidget(wrap(const IdiomsMasteryScreen(level: 1)));
        await tester.pump(const Duration(milliseconds: 500));

        verify(() => mockTtsService.preWarm(locale: 'en-US')).called(1);
        await tester.tap(find.byIcon(Icons.volume_up_rounded));
        await tester.pump();

        final captured =
            verify(
                  () => mockTtsService.speak(
                    captureAny(),
                    rate: any(named: 'rate'),
                    locale: any(named: 'locale'),
                  ),
                ).captured.single
                as String;
        expect(captured.toLowerCase(), contains('blank'));
        expect(captured.toLowerCase(), isNot(contains('piece of cake')));
      },
    );

    testWidgets(
      'Final Recall TRY AGAIN clears old typed text and re-enables submission',
      (tester) async {
        const finalState = VocabularyLoaded(
          quests: [quest1, quest1],
          currentIndex: 1,
          livesRemaining: 3,
        );
        when(() => mockVocabularyBloc.state).thenReturn(finalState);

        await tester.pumpWidget(wrap(const IdiomsMasteryScreen(level: 1)));
        await tester.pump(const Duration(milliseconds: 500));

        await tester.ensureVisible(
          find.byKey(const ValueKey('idioms_mastery_qwerty_x')),
        );
        await tester.tap(find.byKey(const ValueKey('idioms_mastery_qwerty_x')));
        await tester.pump(const Duration(milliseconds: 20));
        await tester.ensureVisible(find.text('Check Answer'));
        await tester.tap(find.text('Check Answer'));
        await tester.pump(const Duration(milliseconds: 250));
        verify(
          () => mockVocabularyBloc.add(const SubmitAnswer(false)),
        ).called(1);

        const wrongFeedback = VocabularyLoaded(
          quests: [quest1, quest1],
          currentIndex: 1,
          livesRemaining: 2,
          answerStatus: AnswerStatus.incorrect,
        );
        when(() => mockVocabularyBloc.state).thenReturn(wrongFeedback);
        streamController.add(wrongFeedback);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.text('TRY AGAIN'), findsOneWidget);
        await tester.tap(find.text('TRY AGAIN'));
        verify(() => mockVocabularyBloc.add(const NextQuestion())).called(1);

        const retryState = VocabularyLoaded(
          quests: [quest1, quest1],
          currentIndex: 1,
          livesRemaining: 2,
          answerStatus: AnswerStatus.unanswered,
        );
        when(() => mockVocabularyBloc.state).thenReturn(retryState);
        streamController.add(retryState);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        final field = tester.widget<TextField>(find.byType(TextField));
        expect(field.controller?.text ?? '', isEmpty);

        // Retrying after clearing allows entering the real answer cleanly.
        for (final ch in 'piece of cake'.split('')) {
          final keyFinder = ch == ' '
              ? find.byKey(const ValueKey('idioms_mastery_qwerty_space'))
              : find.byKey(ValueKey('idioms_mastery_qwerty_$ch'));
          await tester.ensureVisible(keyFinder);
          await tester.tap(keyFinder);
          await tester.pump(const Duration(milliseconds: 20));
        }
        await tester.ensureVisible(find.text('Check Answer'));
        await tester.tap(find.text('Check Answer'));
        await tester.pump(const Duration(milliseconds: 200));
        verify(
          () => mockVocabularyBloc.add(const SubmitAnswer(true)),
        ).called(1);
      },
    );
  });
}
