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
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/theme_cubit.dart';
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
import 'package:vowl/features/elite_mastery/domain/entities/elite_mastery_quest.dart';
import 'package:vowl/features/elite_mastery/presentation/bloc/elite_mastery_bloc.dart';
import 'package:vowl/features/elite_mastery/story_builder/presentation/pages/story_builder_mastery_screen.dart';
import 'package:vowl/features/elite_mastery/story_builder/presentation/pages/story_builder_screen.dart';

class _MockEliteMasteryBloc
    extends MockBloc<EliteMasteryEvent, EliteMasteryState>
    implements EliteMasteryBloc {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockEconomyBloc extends MockBloc<EconomyEvent, EconomyState>
    implements EconomyBloc {}

class _MockHapticService extends Mock implements HapticService {}

class _MockSoundService extends Mock implements SoundService {}

class _MockTtsService extends Mock implements TtsService {}

class _MockSpeechService extends Mock implements SpeechService {}

class _MockAudioRecordingService extends Mock
    implements AudioRecordingService {}

class _MockLocaleService extends Mock implements LocaleService {}

class _MockAppLogger extends Mock implements AppLogger {}

class _MockAnalyticsService extends Mock implements AnalyticsService {}

class _MockAdService extends Mock implements AdService {}

class _MockNetworkInfo extends Mock implements NetworkInfo {}

class _FakeEliteEvent extends Fake implements EliteMasteryEvent {}

class _FakeEliteState extends Fake implements EliteMasteryState {}

class _FakeEconomyEvent extends Fake implements EconomyEvent {}

class _FakeEconomyState extends Fake implements EconomyState {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockEliteMasteryBloc mockBloc;
  late _MockAuthBloc mockAuthBloc;
  late _MockEconomyBloc mockEconomyBloc;
  late ThemeCubit themeCubit;
  late _MockHapticService mockHaptic;
  late _MockSoundService mockSound;
  late _MockTtsService mockTts;
  late _MockSpeechService mockSpeech;
  late _MockAudioRecordingService mockAudio;
  late _MockLocaleService mockLocale;
  late _MockAppLogger mockLogger;
  late _MockAnalyticsService mockAnalytics;
  late _MockAdService mockAd;
  late _MockNetworkInfo mockNetwork;
  late StreamController<EliteMasteryState> streamController;

  const questTea = EliteMasteryQuest(
    id: 'ELT_STORYBUILDER_L1_MASTERY_Q1',
    type: QuestType.eliteMastery,
    subtype: GameSubtype.storyBuilder,
    interactionType: InteractionType.writing,
    instruction:
        'Tap the 4 cards in order to stitch the story, then read it aloud.',
    question: 'Making Morning Tea',
    difficulty: 1,
    difficultyTier: 'Everyday Flow',
    sentences: [
      'Soon the tea was warm to sip.',
      'She poured it into her mug.',
      'Priya filled the cold kettle.',
      'Minutes later, the water boiled.',
    ],
    correctOrder: [2, 3, 1, 0],
    plotStructure: 'Setup, Shift, Action, Result',
    sequenceLogic: 'Time Order',
    shadowingFocus: 'cold kettle • the water • poured it • the tea',
    usageContext: 'Explaining a daily routine step by step.',
    textToSpeak:
        'Priya filled the cold kettle. Minutes later, the water boiled. She poured it into her mug. Soon the tea was warm to sip.',
    speedMultiplier: 1.0,
    hint: 'Find the step that puts water in the kettle first.',
    explanation: 'Filling enables boiling, pouring, and sipping.',
  );

  const loadedUnanswered = EliteMasteryLoaded(
    gameType: GameSubtype.storyBuilder,
    level: 1,
    quests: [questTea],
    currentIndex: 0,
    livesRemaining: 3,
    answerStatus: AnswerStatus.unanswered,
  );

  setUpAll(() {
    registerFallbackValue(_FakeEliteEvent());
    registerFallbackValue(_FakeEliteState());
    registerFallbackValue(_FakeEconomyEvent());
    registerFallbackValue(_FakeEconomyState());
  });

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({});
    await di.sl.reset();

    mockBloc = _MockEliteMasteryBloc();
    mockAuthBloc = _MockAuthBloc();
    mockEconomyBloc = _MockEconomyBloc();
    themeCubit = ThemeCubit();
    mockHaptic = _MockHapticService();
    mockSound = _MockSoundService();
    mockTts = _MockTtsService();
    mockSpeech = _MockSpeechService();
    mockAudio = _MockAudioRecordingService();
    mockLocale = _MockLocaleService();
    mockLogger = _MockAppLogger();
    mockAnalytics = _MockAnalyticsService();
    mockAd = _MockAdService();
    mockNetwork = _MockNetworkInfo();
    streamController = StreamController<EliteMasteryState>.broadcast();

    when(() => mockBloc.state).thenReturn(loadedUnanswered);
    whenListen(
      mockBloc,
      streamController.stream,
      initialState: loadedUnanswered,
    );

    when(() => mockAuthBloc.state).thenReturn(
      AuthState.authenticated(
        const UserEntity(
          id: 'u1',
          email: 'u1@vowl.app',
          displayName: 'Tester',
          hintCount: 3,
        ),
      ),
    );
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => mockEconomyBloc.state).thenReturn(const EconomyState());
    when(() => mockEconomyBloc.stream).thenAnswer((_) => const Stream.empty());

    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockHaptic.error()).thenAnswer((_) async {});
    when(() => mockHaptic.light()).thenAnswer((_) async {});
    when(() => mockHaptic.warning()).thenAnswer((_) async {});

    when(() => mockSound.playCorrect()).thenAnswer((_) async {});
    when(
      () => mockSound.playCorrect(comboStep: any(named: 'comboStep')),
    ).thenAnswer((_) async {});
    when(() => mockSound.playWrong()).thenAnswer((_) async {});
    when(
      () => mockSound.playTts(
        any(),
        speed: any(named: 'speed'),
        locale: any(named: 'locale'),
        pauseMarkers: any(named: 'pauseMarkers'),
      ),
    ).thenAnswer((_) async {});
    when(() => mockSound.stopTts()).thenAnswer((_) async {});
    when(() => mockSound.stopAudio()).thenAnswer((_) async {});
    when(() => mockSound.playHint()).thenAnswer((_) async {});
    when(() => mockSound.playClick()).thenAnswer((_) async {});
    when(() => mockSound.playLevelComplete()).thenAnswer((_) async {});

    when(() => mockTts.isSpeakingNotifier).thenReturn(ValueNotifier(false));
    when(
      () => mockTts.preWarm(locale: any(named: 'locale')),
    ).thenAnswer((_) async {});
    when(() => mockTts.stop()).thenAnswer((_) async {});
    when(
      () => mockTts.speak(
        any(),
        rate: any(named: 'rate'),
        locale: any(named: 'locale'),
      ),
    ).thenAnswer((_) async {});

    when(() => mockSpeech.isListening).thenReturn(false);
    when(() => mockSpeech.cancel()).thenAnswer((_) async {});
    when(() => mockAudio.isRecording).thenReturn(false);
    when(() => mockAudio.stopRecording()).thenAnswer((_) async => null);

    when(() => mockNetwork.isConnected).thenAnswer((_) async => true);
    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));
    when(
      () => mockLocale.tr(any(), args: any(named: 'args')),
    ).thenAnswer((inv) => inv.positionalArguments.first as String);

    di.sl.registerSingleton<HapticService>(mockHaptic);
    di.sl.registerSingleton<SoundService>(mockSound);
    di.sl.registerSingleton<TtsService>(mockTts);
    di.sl.registerSingleton<SpeechService>(mockSpeech);
    di.sl.registerSingleton<AudioRecordingService>(mockAudio);
    di.sl.registerSingleton<LocaleService>(mockLocale);
    di.sl.registerSingleton<AppLogger>(mockLogger);
    di.sl.registerSingleton<AnalyticsService>(mockAnalytics);
    di.sl.registerSingleton<AdService>(mockAd);
    di.sl.registerSingleton<NetworkInfo>(mockNetwork);
  });

  tearDown(() async {
    await streamController.close();
    await themeCubit.close();
    VowlMotion.lowAnimationModeOverride.value = false;
    await di.sl.reset();
  });

  Future<void> pumpMastery(WidgetTester tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<EliteMasteryBloc>.value(value: mockBloc),
          BlocProvider<AuthBloc>.value(value: mockAuthBloc),
          BlocProvider<EconomyBloc>.value(value: mockEconomyBloc),
          BlocProvider<ThemeCubit>.value(value: themeCubit),
        ],
        child: ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, _) => MaterialApp(
            theme: AppTheme.lightTheme,
            home: const StoryBuilderMasteryScreen(level: 1),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  test('StoryBuilderMasteryScreen is typedef alias of StoryBuilderScreen', () {
    const screen = StoryBuilderMasteryScreen(level: 1);
    expect(screen, isA<StoryBuilderScreen>());
  });

  testWidgets(
    'renders ShimmerLoading on EliteMasteryLoading and GameErrorView on Error',
    (tester) async {
      when(() => mockBloc.state).thenReturn(const EliteMasteryLoading());
      whenListen(
        mockBloc,
        streamController.stream,
        initialState: const EliteMasteryLoading(),
      );
      await pumpMastery(tester);
      expect(find.byType(ShimmerLoading), findsWidgets);

      when(
        () => mockBloc.state,
      ).thenReturn(const EliteMasteryError('Load failed'));
      streamController.add(const EliteMasteryError('Load failed'));
      await tester.pumpAndSettle();
      expect(find.byType(GameErrorView), findsOneWidget);
    },
  );

  testWidgets(
    'stitches cards onto live canvas, marks wrong seam on retry, and submits true directly on right stitch',
    (tester) async {
      await pumpMastery(tester);

      expect(find.byKey(const Key('mastery_rush_header')), findsOneWidget);
      expect(find.byType(SpeedChallengeTimer), findsOneWidget);
      expect(find.text('Making Morning Tea'), findsOneWidget);

      // Stitch wrong order: [0, 1, 2, 3]
      for (final idx in [0, 1, 2, 3]) {
        await tester.ensureVisible(find.byKey(Key('mastery_deck_card_$idx')));
        await tester.tap(find.byKey(Key('mastery_deck_card_$idx')));
        await tester.pump();
      }
      await tester.ensureVisible(
        find.byKey(const Key('story_builder_finalize_button')),
      );
      await tester.tap(find.byKey(const Key('story_builder_finalize_button')));
      await tester.pump();

      verify(() => mockBloc.add(const SubmitEliteAnswer(false))).called(1);

      // Simulate BLoC incorrect -> unanswered retry
      const wrongState = EliteMasteryLoaded(
        gameType: GameSubtype.storyBuilder,
        level: 1,
        quests: [questTea],
        currentIndex: 0,
        livesRemaining: 2,
        answerStatus: AnswerStatus.incorrect,
      );
      when(() => mockBloc.state).thenReturn(wrongState);
      streamController.add(wrongState);
      await tester.pump();

      when(() => mockBloc.state).thenReturn(loadedUnanswered);
      streamController.add(loadedUnanswered);
      await tester.pump();

      expect(
        find.byKey(const Key('mastery_seam_break_callout')),
        findsOneWidget,
      );

      // Stitch correct order: [2, 3, 1, 0]
      for (final idx in [2, 3, 1, 0]) {
        await tester.ensureVisible(find.byKey(Key('mastery_deck_card_$idx')));
        await tester.tap(find.byKey(Key('mastery_deck_card_$idx')));
        await tester.pump();
      }
      await tester.ensureVisible(
        find.byKey(const Key('story_builder_finalize_button')),
      );
      await tester.tap(find.byKey(const Key('story_builder_finalize_button')));
      await tester.pump();

      verify(() => mockBloc.add(const SubmitEliteAnswer(true))).called(1);

      final correctState = loadedUnanswered.copyWith(
        answerStatus: AnswerStatus.correct,
      );
      when(() => mockBloc.state).thenReturn(correctState);
      streamController.add(correctState);
      await tester.pumpAndSettle();

      // Answered after retry -> no combo streak yet + no SpeakToConfirmOverlay + timer hidden
      expect(find.byKey(const Key('mastery_combo_badge')), findsNothing);
      expect(
        find.byKey(const Key('story_builder_speak_overlay')),
        findsNothing,
      );
      expect(find.byType(SpeedChallengeTimer), findsNothing);
    },
  );

  testWidgets(
    'clean first-try stitch supports single-card remove & increments combo badge',
    (tester) async {
      await pumpMastery(tester);
      for (final idx in [2, 0]) {
        await tester.ensureVisible(find.byKey(Key('mastery_deck_card_$idx')));
        await tester.tap(find.byKey(Key('mastery_deck_card_$idx')));
        await tester.pump(const Duration(milliseconds: 220));
      }
      await tester.ensureVisible(
        find.byKey(const Key('mastery_stitched_row_1')),
      );
      await tester.tap(find.byKey(const Key('mastery_stitched_row_1')));
      await tester.pump(const Duration(milliseconds: 220));
      expect(find.text('Your Story (1 of 4)'), findsOneWidget);

      for (final idx in [3, 1, 0]) {
        await tester.ensureVisible(find.byKey(Key('mastery_deck_card_$idx')));
        await tester.tap(find.byKey(Key('mastery_deck_card_$idx')));
        await tester.pump();
      }
      await tester.ensureVisible(
        find.byKey(const Key('story_builder_finalize_button')),
      );
      await tester.tap(find.byKey(const Key('story_builder_finalize_button')));
      await tester.pump();

      verify(() => mockBloc.add(const SubmitEliteAnswer(true))).called(1);

      final correctState = loadedUnanswered.copyWith(
        answerStatus: AnswerStatus.correct,
      );
      when(() => mockBloc.state).thenReturn(correctState);
      streamController.add(correctState);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('mastery_combo_badge')), findsOneWidget);
      expect(find.byKey(const Key('mastery_locked_paragraph')), findsOneWidget);
      expect(find.text('Flow pattern: Time Order'), findsOneWidget);
      expect(find.byKey(const Key('mastery_focus_chip_0')), findsOneWidget);
      expect(
        find.byKey(const Key('story_builder_speak_overlay')),
        findsNothing,
      );
    },
  );

  testWidgets('hint auto-locks Slot 0 when isHintVisible is emitted', (
    tester,
  ) async {
    await pumpMastery(tester);
    final hinted = loadedUnanswered.copyWith(isHintVisible: true);
    when(() => mockBloc.state).thenReturn(hinted);
    streamController.add(hinted);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('mastery_stitched_row_0')), findsOneWidget);
    expect(find.byIcon(Icons.lock_rounded), findsOneWidget);
  });
}
