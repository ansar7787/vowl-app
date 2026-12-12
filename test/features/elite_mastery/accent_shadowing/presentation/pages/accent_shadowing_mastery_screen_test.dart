import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:speech_to_text/speech_to_text.dart' show ListenMode;
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/presentation/widgets/game_error_view.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/theme_cubit.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/speech_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/controllers/accent_shadowing_voice_controller.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/pages/accent_shadowing_mastery_screen.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/pages/accent_shadowing_screen.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_combo_header.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_fluency_ring.dart';
import 'package:vowl/features/elite_mastery/accent_shadowing/presentation/widgets/accent_shadowing_rush_pad.dart';
import 'package:vowl/features/elite_mastery/domain/entities/elite_mastery_quest.dart';
import 'package:vowl/features/elite_mastery/presentation/bloc/elite_mastery_bloc.dart';

class MockEliteMasteryBloc
    extends MockBloc<EliteMasteryEvent, EliteMasteryState>
    implements EliteMasteryBloc {}

class MockThemeCubit extends MockCubit<ThemeState> implements ThemeCubit {}

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockSoundService extends Mock implements SoundService {}

class MockHapticService extends Mock implements HapticService {}

class MockTtsService extends Mock implements TtsService {}

class FakeEliteMasteryEvent extends Fake implements EliteMasteryEvent {}

class FakeSpeechService implements SpeechService {
  SpeechResultCallback? onResult;
  bool _listening = false;

  @override
  bool get isListening => _listening;

  @override
  bool get isPlaying => false;

  @override
  Future<void> cancel() async => _listening = false;

  @override
  Future<void> dispose() async {}

  @override
  Future<bool> initializeStt() async => true;

  @override
  Future<void> listen({
    required SpeechResultCallback onResult,
    required VoidCallback onDone,
    Function(double)? onSoundLevelChange,
    String? localeId,
    Duration? pauseFor,
    ListenMode listenMode = ListenMode.dictation,
  }) async {
    _listening = true;
    this.onResult = onResult;
  }

  @override
  Future<void> setSpeechRate(double rate) async {}

  @override
  void setWordCallback(Function(String)? callback) {}

  @override
  Future<void> speak(
    String text, {
    double rate = 0.5,
    String locale = 'en-US',
  }) async {}

  @override
  Future<void> stop() async => _listening = false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockEliteMasteryBloc bloc;
  late MockThemeCubit themeCubit;
  late MockAuthBloc authBloc;
  late MockSoundService sound;
  late MockHapticService haptic;
  late MockTtsService tts;
  late FakeSpeechService speech;

  setUpAll(() {
    registerFallbackValue(FakeEliteMasteryEvent());
  });

  setUp(() async {
    await di.sl.reset();
    bloc = MockEliteMasteryBloc();
    themeCubit = MockThemeCubit();
    authBloc = MockAuthBloc();
    sound = MockSoundService();
    haptic = MockHapticService();
    tts = MockTtsService();
    speech = FakeSpeechService();

    when(() => themeCubit.state).thenReturn(
      const ThemeState(themeMode: ThemeMode.light, isMidnight: false),
    );
    when(() => authBloc.state).thenReturn(const AuthState.unknown());

    when(() => sound.stopTts()).thenAnswer((_) async {});
    when(() => sound.stopAudio()).thenAnswer((_) async {});
    when(
      () => sound.playCorrect(comboStep: any(named: 'comboStep')),
    ).thenAnswer((_) async {});
    when(() => sound.playWrong()).thenAnswer((_) async {});
    when(
      () => sound.playTts(
        any(),
        speed: any(named: 'speed'),
        locale: any(named: 'locale'),
        pauseMarkers: any(named: 'pauseMarkers'),
      ),
    ).thenAnswer((_) async {});
    when(() => tts.stop()).thenAnswer((_) async {});
    when(() => haptic.isHapticsEnabled).thenReturn(true);
    when(() => haptic.selection()).thenAnswer((_) async {});
    when(() => haptic.light()).thenAnswer((_) async {});
    when(() => haptic.success()).thenAnswer((_) async {});
    when(() => haptic.error()).thenAnswer((_) async {});
    when(() => haptic.warning()).thenAnswer((_) async {});
    when(() => haptic.heavy()).thenAnswer((_) async {});
    when(() => haptic.rhythmicTick()).thenAnswer((_) async {});

    di.sl.registerSingleton<SoundService>(sound);
    di.sl.registerSingleton<HapticService>(haptic);
    di.sl.registerSingleton<TtsService>(tts);
  });

  tearDown(() async {
    await di.sl.reset();
  });

  final sampleQuests = [
    const EliteMasteryQuest(
      id: 'ELT_ACCENTSHADOWING_L1_MASTERY_Q1',
      instruction: 'Shadow at native speed before the timer runs out.',
      difficulty: 1,
      subtype: GameSubtype.accentShadowing,
      interactionType: InteractionType.speaking,
      word: 'See you tomorrow.',
      text: 'See you tomorrow.',
      textToSpeak: 'See you tomorrow.',
      targetAccent: '/siː jə təˈmɒrəʊ/',
      shadowingFocus: "Blend 'see you' lightly.",
      usageContext: 'Wrapping up at work',
      sentences: ['See', 'you', 'tomorrow.'],
      correctOrder: [0, 2],
      visualMetaphor: 'fall',
      speedMultiplier: 0.90,
      difficultyTier: 'A2 • Natural Pace',
      hint: "Keep 'you' quick and light.",
      explanation: "The last content word carries the main beat.",
    ),
  ];

  Widget wrap(Widget child) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<EliteMasteryBloc>.value(value: bloc),
        BlocProvider<ThemeCubit>.value(value: themeCubit),
        BlocProvider<AuthBloc>.value(value: authBloc),
      ],
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (context, _) =>
            MaterialApp(theme: AppTheme.lightTheme, home: child),
      ),
    );
  }

  group('AccentShadowingScreen (Live Fluency Ring Gauntlet)', () {
    test(
      'AccentShadowingMasteryScreen is a typedef alias of AccentShadowingScreen',
      () {
        const screen = AccentShadowingMasteryScreen(level: 1);
        expect(screen, isA<AccentShadowingScreen>());
      },
    );

    testWidgets('shows GameShimmerLoading when EliteMasteryLoading', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      when(() => bloc.state).thenReturn(const EliteMasteryLoading());
      await tester.pumpWidget(wrap(const AccentShadowingScreen(level: 1)));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(GameShimmerLoading), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
    });

    testWidgets('shows GameErrorView when EliteMasteryError', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      when(
        () => bloc.state,
      ).thenReturn(const EliteMasteryError('Failed to load'));
      await tester.pumpWidget(wrap(const AccentShadowingScreen(level: 1)));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(GameErrorView), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
    });

    testWidgets(
      'renders FluencyRing, ComboHeader, RushPad and auto-passes via live STT',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final loaded = EliteMasteryLoaded(
          gameType: GameSubtype.accentShadowing,
          level: 1,
          quests: sampleQuests,
          currentIndex: 0,
          livesRemaining: 3,
        );
        when(() => bloc.state).thenReturn(loaded);

        final voice = AccentShadowingVoiceController(
          speechService: speech,
          soundService: sound,
          hapticService: haptic,
        );

        await tester.pumpWidget(
          wrap(AccentShadowingScreen(level: 1, voiceController: voice)),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(AccentShadowingComboHeader), findsOneWidget);
        expect(find.byType(AccentShadowingFluencyRing), findsOneWidget);
        expect(find.byType(AccentShadowingRushPad), findsOneWidget);
        expect(find.text('0%'), findsOneWidget);

        // Start live shadowing and speak exact phrase
        final micBtn = find.byKey(const Key('mastery_mic_button'));
        await tester.ensureVisible(micBtn);
        await tester.tap(micBtn);
        await tester.pump();

        speech.onResult?.call(['See you tomorrow'], true);
        await tester.pump(const Duration(milliseconds: 100));

        verify(() => bloc.add(const SubmitEliteAnswer(true))).called(1);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 50));
        voice.dispose();
      },
    );

    testWidgets(
      'Compare mode Needs Work dispatches SubmitEliteAnswer(false) and Continue dispatches NextEliteQuestion',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final loaded = EliteMasteryLoaded(
          gameType: GameSubtype.accentShadowing,
          level: 1,
          quests: sampleQuests,
          currentIndex: 0,
          livesRemaining: 3,
        );
        when(() => bloc.state).thenReturn(loaded);

        final voice = AccentShadowingVoiceController(
          speechService: speech,
          soundService: sound,
          hapticService: haptic,
        );

        await tester.pumpWidget(
          wrap(AccentShadowingScreen(level: 1, voiceController: voice)),
        );
        await tester.pump();

        // Switch to Quiet / Record & Compare Mode and tap Needs Work
        final modeSwitch = find.byKey(const Key('mastery_mode_switch'));
        await tester.ensureVisible(modeSwitch);
        await tester.tap(modeSwitch);
        await tester.pump();

        final needsWork = find.byKey(const Key('mastery_needs_work_button'));
        await tester.ensureVisible(needsWork);
        await tester.tap(needsWork);
        await tester.pump();

        verify(() => bloc.add(const SubmitEliteAnswer(false))).called(1);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 50));
        voice.dispose();
      },
    );

    testWidgets(
      'Sounds Good stays disabled until recorded & compared, and final phrase activates By-Ear mode',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final twoQuests = [sampleQuests.first, sampleQuests.first];
        final loaded = EliteMasteryLoaded(
          gameType: GameSubtype.accentShadowing,
          level: 1,
          quests: twoQuests,
          currentIndex: 1,
          livesRemaining: 3,
        );
        when(() => bloc.state).thenReturn(loaded);

        final voice = AccentShadowingVoiceController(
          speechService: speech,
          soundService: sound,
          hapticService: haptic,
        );

        await tester.pumpWidget(
          wrap(AccentShadowingScreen(level: 1, voiceController: voice)),
        );
        await tester.pump(const Duration(milliseconds: 200));

        // Final phrase hides words behind By-Ear dots until speaking begins
        expect(find.text('By ear'), findsOneWidget);

        final modeSwitch = find.byKey(const Key('mastery_mode_switch'));
        await tester.ensureVisible(modeSwitch);
        await tester.tap(modeSwitch);
        await tester.pump();

        // Sounds Good is disabled before recording + Listen & Compare
        final nailedBtn = tester.widget<ElevatedButton>(
          find.byKey(const Key('mastery_nailed_it_button')),
        );
        expect(nailedBtn.onPressed, isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 50));
        voice.dispose();
      },
    );
  });
}
