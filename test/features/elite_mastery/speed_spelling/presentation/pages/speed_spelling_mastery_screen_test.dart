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
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/game_feedback_card.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/theme_cubit.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/analytics_service.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/elite_mastery/domain/entities/elite_mastery_quest.dart';
import 'package:vowl/features/elite_mastery/presentation/bloc/elite_mastery_bloc.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/pages/speed_spelling_mastery_screen.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/pages/speed_spelling_screen.dart';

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
  late _MockLocaleService mockLocale;
  late _MockAppLogger mockLogger;
  late _MockAnalyticsService mockAnalytics;
  late _MockAdService mockAd;
  late _MockNetworkInfo mockNetwork;
  late StreamController<EliteMasteryState> streamController;

  const questMiss = EliteMasteryQuest(
    id: 'ELT_SPEEDSPELLING_L2_MASTERY_Q1',
    type: QuestType.eliteMastery,
    subtype: GameSubtype.speedSpelling,
    interactionType: InteractionType.typing,
    instruction: 'Listen and spell the missing word fast.',
    question: 'Hurry up or we will ____ the last train.',
    difficulty: 1,
    difficultyTier: 'Common',
    word: 'miss',
    correctAnswer: 'miss',
    textToSpeak: 'miss',
    options: ['z', 'c'],
    speedMultiplier: 1.0,
    targetAccent: '/mɪs/',
    spellingRule: 'FLOSS Doubling (-ss)',
    usageContext: 'Leave early so you do not miss your flight.',
    hint: "Rhymes with 'kiss' — finishes with a double consonant.",
    explanation: 'One-syllable short vowel words double final s (miss).',
  );

  const loadedUnanswered = EliteMasteryLoaded(
    gameType: GameSubtype.speedSpelling,
    level: 2,
    quests: [questMiss],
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
    when(() => mockSound.playTts(any())).thenAnswer((_) async {});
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

    when(() => mockNetwork.isConnected).thenAnswer((_) async => true);
    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));
    when(
      () => mockLocale.tr(any(), args: any(named: 'args')),
    ).thenAnswer((inv) => inv.positionalArguments.first as String);

    di.sl.registerSingleton<HapticService>(mockHaptic);
    di.sl.registerSingleton<SoundService>(mockSound);
    di.sl.registerSingleton<TtsService>(mockTts);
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

  Future<void> pumpMastery(WidgetTester tester, {int level = 2}) async {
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
          minTextAdapt: true,
          builder: (_, _) => MaterialApp(
            theme: AppTheme.lightTheme,
            home: SpeedSpellingMasteryScreen(level: level),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  test(
    'SpeedSpellingMasteryScreen is a typedef alias for SpeedSpellingScreen',
    () {
      expect(SpeedSpellingMasteryScreen, equals(SpeedSpellingScreen));
    },
  );

  testWidgets('renders GameShimmerLoading on EliteMasteryLoading', (
    tester,
  ) async {
    when(() => mockBloc.state).thenReturn(const EliteMasteryLoading());
    await pumpMastery(tester);
    expect(find.byType(GameShimmerLoading), findsOneWidget);
  });

  testWidgets('renders GameErrorView on EliteMasteryError', (tester) async {
    when(
      () => mockBloc.state,
    ).thenReturn(const EliteMasteryError('Load error'));
    await pumpMastery(tester);
    expect(find.byType(GameErrorView), findsOneWidget);
  });

  testWidgets('reusable keypad spells double letters and auto-submits', (
    tester,
  ) async {
    await pumpMastery(tester);

    expect(
      find.byKey(const Key('speed_spelling_context_prompt')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('mastery_clue_translate_button')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('speed_spelling_reusable_keypad')),
      findsOneWidget,
    );
    final beforeKeypadY = tester
        .getTopLeft(find.byKey(const Key('speed_spelling_reusable_keypad')))
        .dy;

    await tester.tap(find.byKey(const Key('speed_spelling_key_m')));
    await tester.pump();
    final afterFirstKeyY = tester
        .getTopLeft(find.byKey(const Key('speed_spelling_reusable_keypad')))
        .dy;
    expect(afterFirstKeyY, equals(beforeKeypadY));

    await tester.tap(find.byKey(const Key('speed_spelling_key_i')));
    await tester.tap(find.byKey(const Key('speed_spelling_key_s')));
    await tester.tap(find.byKey(const Key('speed_spelling_key_s')));
    await tester.pump();

    verify(() => mockBloc.add(const SubmitEliteAnswer(true))).called(1);
  });

  testWidgets('wrong submission shows GameFeedbackCard and updates combo', (
    tester,
  ) async {
    await pumpMastery(tester);

    await tester.tap(find.byKey(const Key('speed_spelling_ipa_clue_toggle')));
    await tester.pump();
    expect(
      find.byKey(const Key('speed_spelling_ipa_clue_text')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('speed_spelling_context_audio_button')),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const Key('speed_spelling_context_audio_button')),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('speed_spelling_key_m')));
    await tester.tap(find.byKey(const Key('speed_spelling_key_i')));
    await tester.tap(find.byKey(const Key('speed_spelling_key_s')));
    await tester.tap(find.byKey(const Key('speed_spelling_key_z')));
    await tester.pump();

    verify(() => mockBloc.add(const SubmitEliteAnswer(false))).called(1);

    final wrongState = loadedUnanswered.copyWith(
      livesRemaining: 2,
      answerStatus: AnswerStatus.incorrect,
    );
    when(() => mockBloc.state).thenReturn(wrongState);
    streamController.add(wrongState);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(
      find.byKey(const Key('speed_spelling_retry_match_hint')),
      findsOneWidget,
    );
    expect(find.byType(GameFeedbackCard), findsOneWidget);

    // Retry returns to unanswered while keeping Compare Sound contrast available.
    when(() => mockBloc.state).thenReturn(loadedUnanswered);
    streamController.add(loadedUnanswered);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(
      find.byKey(const Key('speed_spelling_compare_sound_button')),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const Key('speed_spelling_compare_sound_button')),
    );
    await tester.pump();
    verify(
      () => mockTts.speak('You spelled: misz. Listen again: miss.', rate: 0.44),
    ).called(1);
  });
}
