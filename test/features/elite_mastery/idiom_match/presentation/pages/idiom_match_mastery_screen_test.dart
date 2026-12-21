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
import 'package:vowl/core/presentation/game_mechanics/speaking/speak_to_confirm_overlay.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/games/headers/vowl_universal_game_header.dart';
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
import 'package:vowl/features/elite_mastery/idiom_match/presentation/pages/idiom_match_mastery_screen.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_halves_grid.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_link_bridge.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_rush_hud.dart';
import 'package:vowl/features/elite_mastery/presentation/bloc/elite_mastery_bloc.dart';
import 'package:vowl/features/elite_mastery/presentation/widgets/elite_hint_card.dart';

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

class _MockAudioRecordingService extends Mock
    implements AudioRecordingService {}

class _MockSpeechService extends Mock implements SpeechService {}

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
  late _MockHapticService mockHaptic;
  late _MockSoundService mockSound;
  late _MockTtsService mockTts;
  late _MockAudioRecordingService mockAudioRecorder;
  late _MockSpeechService mockSpeech;
  late _MockLocaleService mockLocale;
  late _MockAppLogger mockLogger;
  late _MockAnalyticsService mockAnalytics;
  late _MockAdService mockAd;
  late _MockNetworkInfo mockNet;
  late StreamController<EliteMasteryState> streamController;

  const quest1 = EliteMasteryQuest(
    id: 'ELT_IDIOMMATCH_L1_MASTERY_Q1',
    subtype: GameSubtype.idiomMatch,
    interactionType: InteractionType.match,
    instruction: 'Connect halves and say aloud.',
    difficulty: 1,
    difficultyTier: 'Workplace',
    question: 'Colleague has a sore throat and skips lunch.',
    idiom: 'under the weather',
    correctAnswer: 'under the weather',
    textToSpeak: 'I am feeling a bit under the weather today.',
    sentences: ['under the', 'weather', 'on thin', 'ice', 'over the', 'moon'],
    correctOrder: [0, 1],
    speedMultiplier: 1.0,
    hint: 'Link beneath with climate.',
    explanation: 'Polite way to say mildly ill.',
    usageContext: 'Casual or workplace sick-day note.',
    visualMetaphor: 'A small cloud hovering indoors.',
    idiomOrigin: 'Sailors resting below deck out of rough weather.',
  );

  const initialLoaded = EliteMasteryLoaded(
    gameType: GameSubtype.idiomMatch,
    level: 1,
    quests: [quest1],
    currentIndex: 0,
    livesRemaining: 3,
  );

  setUpAll(() {
    registerFallbackValue(_FakeEliteEvent());
    registerFallbackValue(_FakeEliteState());
    registerFallbackValue(_FakeEconomyEvent());
    registerFallbackValue(_FakeEconomyState());
    registerFallbackValue(const SubmitEliteAnswer(true));
    registerFallbackValue(const SubmitEliteAnswer(false));
    registerFallbackValue(
      const FetchEliteMasteryQuests(gameType: GameSubtype.idiomMatch, level: 1),
    );
  });

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({
      'has_seen_briefing_idiomMatch': true,
    });
    await di.sl.reset();

    mockBloc = _MockEliteMasteryBloc();
    mockAuthBloc = _MockAuthBloc();
    mockEconomyBloc = _MockEconomyBloc();
    mockHaptic = _MockHapticService();
    mockSound = _MockSoundService();
    mockTts = _MockTtsService();
    mockAudioRecorder = _MockAudioRecordingService();
    mockSpeech = _MockSpeechService();
    mockLocale = _MockLocaleService();
    mockLogger = _MockAppLogger();
    mockAnalytics = _MockAnalyticsService();
    mockAd = _MockAdService();
    mockNet = _MockNetworkInfo();
    streamController = StreamController<EliteMasteryState>.broadcast();

    when(() => mockBloc.state).thenReturn(initialLoaded);
    whenListen(mockBloc, streamController.stream, initialState: initialLoaded);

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
    when(() => mockSound.playTts(any())).thenAnswer((_) async {});
    when(() => mockSound.stopTts()).thenAnswer((_) async {});
    when(() => mockSound.stopAudio()).thenAnswer((_) async {});
    when(() => mockSound.playClick()).thenAnswer((_) async {});

    when(
      () => mockTts.isSpeakingNotifier,
    ).thenReturn(ValueNotifier<bool>(false));
    when(() => mockTts.stop()).thenAnswer((_) async {});
    when(
      () => mockTts.preWarm(
        locale: any(named: 'locale'),
        preset: any(named: 'preset'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => mockTts.speak(
        any(),
        rate: any(named: 'rate'),
        locale: any(named: 'locale'),
      ),
    ).thenAnswer((_) async {});

    when(() => mockAudioRecorder.hasPermission()).thenAnswer((_) async => true);
    when(() => mockAudioRecorder.isRecording).thenReturn(false);
    when(() => mockSpeech.isListening).thenReturn(false);
    when(() => mockSpeech.isPlaying).thenReturn(false);
    when(() => mockNet.isConnected).thenAnswer((_) async => true);
    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));

    di.sl.registerSingleton<HapticService>(mockHaptic);
    di.sl.registerSingleton<SoundService>(mockSound);
    di.sl.registerSingleton<TtsService>(mockTts);
    di.sl.registerSingleton<AudioRecordingService>(mockAudioRecorder);
    di.sl.registerSingleton<SpeechService>(mockSpeech);
    di.sl.registerSingleton<LocaleService>(mockLocale);
    di.sl.registerSingleton<AppLogger>(mockLogger);
    di.sl.registerSingleton<AnalyticsService>(mockAnalytics);
    di.sl.registerSingleton<AdService>(mockAd);
    di.sl.registerSingleton<NetworkInfo>(mockNet);
  });

  tearDown(() async {
    await streamController.close();
    await di.sl.reset();
  });

  Widget wrap(Widget child) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<EliteMasteryBloc>.value(value: mockBloc),
        BlocProvider<AuthBloc>.value(value: mockAuthBloc),
        BlocProvider<EconomyBloc>.value(value: mockEconomyBloc),
        BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
      ],
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        minTextAdapt: true,
        builder: (_, _) => MaterialApp(theme: AppTheme.lightTheme, home: child),
      ),
    );
  }

  void setPhoneViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  testWidgets('renders GameShimmerLoading when loading', (tester) async {
    when(() => mockBloc.state).thenReturn(const EliteMasteryLoading());
    await tester.pumpWidget(wrap(const IdiomMatchMasteryScreen(level: 1)));
    await tester.pump();
    expect(find.byType(GameShimmerLoading), findsOneWidget);
  });

  testWidgets('renders GameErrorView and dispatches retry', (tester) async {
    when(
      () => mockBloc.state,
    ).thenReturn(const EliteMasteryError('Failed to load'));
    await tester.pumpWidget(wrap(const IdiomMatchMasteryScreen(level: 1)));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(GameErrorView), findsOneWidget);

    await tester.tap(find.text('TRY AGAIN'));
    await tester.pump(const Duration(milliseconds: 500));
    verify(
      () => mockBloc.add(
        const FetchEliteMasteryQuests(
          gameType: GameSubtype.idiomMatch,
          level: 1,
        ),
      ),
    ).called(greaterThanOrEqualTo(1));
  });

  testWidgets('renders Rush HUD, Link Bridge, 6 halves, and hint card', (
    tester,
  ) async {
    setPhoneViewport(tester);
    final hintState = initialLoaded.copyWith(isHintVisible: true);
    when(() => mockBloc.state).thenReturn(hintState);

    await tester.pumpWidget(wrap(const IdiomMatchMasteryScreen(level: 1)));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(IdiomRushHud), findsOneWidget);
    expect(find.text('Fast < 8s'), findsOneWidget);
    expect(find.byType(SpeedChallengeTimer), findsOneWidget);
    expect(find.byType(IdiomLinkBridge), findsOneWidget);
    expect(find.byType(IdiomHalvesGrid), findsOneWidget);
    expect(find.byType(EliteHintCard), findsOneWidget);
    expect(find.text('Link beneath with climate.'), findsOneWidget);

    final header = tester.widget<VowlUniversalGameHeader>(
      find.byType(VowlUniversalGameHeader),
    );
    expect(header.phaseBadge, isNull);
    expect(find.text('🏆 MASTERY'), findsNothing);
  });

  testWidgets(
    'mismatch submits false; matching halves submits true directly without SpeakToConfirmOverlay',
    (tester) async {
      setPhoneViewport(tester);
      await tester.pumpWidget(wrap(const IdiomMatchMasteryScreen(level: 1)));
      await tester.pump();

      // Tap wrong pair ('under the' + 'ice')
      await tester.ensureVisible(find.text('under the'));
      await tester.tap(find.text('under the'));
      await tester.pump();
      await tester.ensureVisible(find.text('ice'));
      await tester.tap(find.text('ice'));
      await tester.pump();

      verify(() => mockBloc.add(const SubmitEliteAnswer(false))).called(1);

      // Emit incorrect state -> user taps Try Again -> BLoC resets answerStatus while keeping index 0
      streamController.add(
        initialLoaded.copyWith(
          livesRemaining: 2,
          wrongCount: 1,
          answerStatus: AnswerStatus.incorrect,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      final retryBtn = find.text('TRY AGAIN');
      expect(retryBtn, findsOneWidget);
      await tester.ensureVisible(retryBtn);
      await tester.tap(retryBtn);
      verify(() => mockBloc.add(const NextEliteQuestion())).called(1);

      streamController.add(
        initialLoaded.copyWith(
          livesRemaining: 2,
          wrongCount: 1,
          answerStatus: AnswerStatus.unanswered,
        ),
      );
      await tester.pump();

      final timerState = tester.state<SpeedChallengeTimerState>(
        find.byType(SpeedChallengeTimer),
      );
      expect(timerState.isTimerActive, isTrue);
      expect(find.text('First half'), findsOneWidget);

      // Now complete match -> submits true immediately without any stage-2 overlay
      await tester.ensureVisible(find.text('under the'));
      await tester.tap(find.text('under the'));
      await tester.pump();
      await tester.ensureVisible(find.text('weather'));
      await tester.tap(find.text('weather'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 550));

      verify(() => mockBloc.add(const SubmitEliteAnswer(true))).called(1);
      expect(find.text('Idiom matched!'), findsOneWidget);
      expect(find.byKey(const Key('idiom_rush_speed_badge')), findsOneWidget);
      expect(find.textContaining('In conversation:'), findsOneWidget);
      expect(
        find.byKey(const Key('mastery_metaphor_origin_card')),
        findsOneWidget,
      );
      expect(find.byType(SpeakToConfirmOverlay), findsNothing);
    },
  );
}
