import 'dart:async';
import 'dart:convert';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/domain/entities/game_quest.dart';
import 'package:vowl/core/network/network_info.dart';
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
import 'package:vowl/features/elite_mastery/story_builder/presentation/pages/story_builder_learn_screen.dart';
import 'package:vowl/features/elite_mastery/story_builder/presentation/pages/story_builder_practice_screen.dart';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockEliteMasteryBloc mockBloc;
  late _MockAuthBloc mockAuthBloc;
  late _MockEconomyBloc mockEconomyBloc;
  late ThemeCubit themeCubit;
  late StreamController<EliteMasteryState> streamController;

  const questLong = EliteMasteryQuest(
    id: 'ELT_STORYBUILDER_L1_MASTERY_Q1',
    type: QuestType.eliteMastery,
    subtype: GameSubtype.storyBuilder,
    interactionType: InteractionType.writing,
    instruction:
        'Tap the four detailed real-world sentences in natural order before the timer runs out.',
    question: 'Handling a Delayed Evening Flight Professionally',
    difficulty: 1,
    difficultyTier: 'Workplace & Travel',
    sentences: [
      'Soon everyone boarded safely with clear updates on the new arrival schedule.',
      'The gate agent immediately explained the delay and offered meal vouchers.',
      'Heavy fog delayed the evening flight by almost ninety minutes.',
      'Passengers listened calmly and queued politely at the counter for snacks.',
    ],
    correctOrder: [2, 1, 3, 0],
    plotStructure: 'Delay, Update, Response, Boarding',
    sequenceLogic: 'Cause & Effect',
    shadowingFocus: 'Heavy fog • gate agent • meal vouchers • Soon everyone',
    speedMultiplier: 1.0,
    hint: 'Start with the weather event that caused the delay.',
    explanation:
        'Weather causes announcement, announcement calms passengers, then boarding.',
  );

  const loaded = EliteMasteryLoaded(
    gameType: GameSubtype.storyBuilder,
    level: 1,
    quests: [questLong],
    currentIndex: 0,
    livesRemaining: 3,
  );

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({});
    await di.sl.reset();

    mockBloc = _MockEliteMasteryBloc();
    mockAuthBloc = _MockAuthBloc();
    mockEconomyBloc = _MockEconomyBloc();
    themeCubit = ThemeCubit();
    streamController = StreamController<EliteMasteryState>.broadcast();

    when(() => mockBloc.state).thenReturn(loaded);
    whenListen(
      mockBloc,
      streamController.stream,
      initialState: loaded,
    );
    when(() => mockAuthBloc.state).thenReturn(
      AuthState.authenticated(
        const UserEntity(
          id: 'u1',
          email: 'u1@vowl.app',
          displayName: 'T',
          hintCount: 3,
        ),
      ),
    );
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => mockEconomyBloc.state).thenReturn(const EconomyState());
    when(() => mockEconomyBloc.stream).thenAnswer((_) => const Stream.empty());

    final haptic = _MockHapticService();
    final sound = _MockSoundService();
    final tts = _MockTtsService();
    final speech = _MockSpeechService();
    final audio = _MockAudioRecordingService();
    final locale = _MockLocaleService();
    final network = _MockNetworkInfo();

    when(() => haptic.light()).thenAnswer((_) async {});
    when(() => haptic.selection()).thenAnswer((_) async {});
    when(() => haptic.success()).thenAnswer((_) async {});
    when(() => haptic.error()).thenAnswer((_) async {});
    when(() => haptic.warning()).thenAnswer((_) async {});
    when(() => sound.stopTts()).thenAnswer((_) async {});
    when(() => sound.stopAudio()).thenAnswer((_) async {});
    when(() => sound.playClick()).thenAnswer((_) async {});
    when(() => sound.playCorrect()).thenAnswer((_) async {});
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
    when(() => tts.isSpeakingNotifier).thenReturn(ValueNotifier(false));
    when(
      () => tts.preWarm(locale: any(named: 'locale')),
    ).thenAnswer((_) async {});
    when(() => tts.stop()).thenAnswer((_) async {});
    when(
      () => tts.speak(
        any(),
        rate: any(named: 'rate'),
        locale: any(named: 'locale'),
      ),
    ).thenAnswer((_) async {});
    when(() => speech.isListening).thenReturn(false);
    when(() => speech.cancel()).thenAnswer((_) async {});
    when(() => audio.isRecording).thenReturn(false);
    when(() => audio.stopRecording()).thenAnswer((_) async => null);
    when(() => network.isConnected).thenAnswer((_) async => true);
    when(() => locale.currentLocale).thenReturn(const Locale('en'));
    when(
      () => locale.tr(any(), args: any(named: 'args')),
    ).thenAnswer((inv) => inv.positionalArguments.first as String);

    di.sl.registerSingleton<HapticService>(haptic);
    di.sl.registerSingleton<SoundService>(sound);
    di.sl.registerSingleton<TtsService>(tts);
    di.sl.registerSingleton<SpeechService>(speech);
    di.sl.registerSingleton<AudioRecordingService>(audio);
    di.sl.registerSingleton<LocaleService>(locale);
    di.sl.registerSingleton<AppLogger>(_MockAppLogger());
    di.sl.registerSingleton<AnalyticsService>(_MockAnalyticsService());
    di.sl.registerSingleton<AdService>(_MockAdService());
    di.sl.registerSingleton<NetworkInfo>(network);
  });

  tearDown(() async {
    await streamController.close();
    await themeCubit.close();
    VowlMotion.lowAnimationModeOverride.value = false;
    await di.sl.reset();
  });

  final learnJson = jsonEncode({
    'gameType': 'storyBuilder',
    'phase': 'learn',
    'batchIndex': 1,
    'levels': '1-10',
    'cefr': 'A2',
    'quests': [
      {
        'id': 'L1',
        'level': 1,
        'cefr': 'A2',
        'storyTitle': 'Handling a Delayed Evening Flight Professionally',
        'realWorldUse': 'Explaining travel updates clearly',
        'lines': [
          'Heavy fog delayed the evening flight by almost ninety minutes.',
          'The gate agent immediately explained the delay and offered meal vouchers.',
          'Passengers listened calmly and queued politely at the counter for snacks.',
          'Soon everyone boarded safely with clear updates on the new schedule.',
        ],
        'links': [
          {
            'fromPhrase': 'delayed',
            'toPhrase': 'explained the delay',
            'ruleTag': 'Cause & Update',
            'whyItWorks': 'The agent responds directly to the fog delay.',
            'ifSwappedWarning': 'Agent explains only after delay happens.',
          },
          {
            'fromPhrase': 'meal vouchers',
            'toPhrase': 'snacks',
            'ruleTag': 'Follow-Up',
            'whyItWorks': 'Vouchers let passengers queue for snacks.',
            'ifSwappedWarning': 'Must receive vouchers first.',
          },
          {
            'fromPhrase': 'calmly',
            'toPhrase': 'boarded safely',
            'ruleTag': 'Resolution',
            'whyItWorks': 'Calmly waiting leads to smooth boarding.',
            'ifSwappedWarning': 'Boarding closes the scene.',
          },
        ],
        'takeaway': 'Long real-world lines wrap cleanly without truncation.',
      },
    ],
  });

  final practiceJson = jsonEncode({
    'gameType': 'storyBuilder',
    'phase': 'practice',
    'batchIndex': 1,
    'levels': '1-10',
    'cefr': 'A2',
    'quests': [
      {
        'id': 'P1',
        'level': 1,
        'cefr': 'A2',
        'storyTitle': 'Handling a Delayed Evening Flight Professionally',
        'realWorldUse': 'Explaining travel updates',
        'brokenStory': [
          'Heavy fog delayed the evening flight by almost ninety minutes.',
          'Soon everyone boarded safely with clear updates on the new schedule.',
          'The gate agent immediately explained the delay and offered meal vouchers.',
          'Passengers listened calmly and queued politely at the counter for snacks.',
        ],
        'glitchedIndex': 1,
        'targetGapIndex': 3,
        'lineFeedback': ['fb0', 'fb1', 'fb2', 'fb3'],
        'healExplanation': 'Boarding comes last.',
        'hint': 'Look for the final action.',
      },
    ],
  });

  for (final size in [
    const Size(320, 568),
    const Size(430, 932),
    const Size(480, 932),
  ]) {
    testWidgets(
      'Learn, Practice, and Mastery render with zero overflow on ${size.width}x${size.height} at 1.4x text scale',
      (tester) async {
        tester.view.physicalSize = Size(size.width * 2, size.height * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // 1. Learn
        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: size,
            builder: (_, _) => MaterialApp(
              home: Builder(
                builder: (innerCtx) => MediaQuery(
                  data: MediaQuery.of(
                    innerCtx,
                  ).copyWith(textScaler: const TextScaler.linear(1.4)),
                  child: StoryBuilderLearnScreen(
                    level: 1,
                    assetLoader: (_) async => learnJson,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // 2. Practice
        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: size,
            builder: (_, _) => MaterialApp(
              home: Builder(
                builder: (innerCtx) => MediaQuery(
                  data: MediaQuery.of(
                    innerCtx,
                  ).copyWith(textScaler: const TextScaler.linear(1.4)),
                  child: StoryBuilderPracticeScreen(
                    level: 1,
                    assetLoader: (_) async => practiceJson,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Verify Practice Step 2 (gaps) & Healed View also render cleanly at 1.4x scale
        await tester.ensureVisible(find.byKey(const Key('practice_line_1')));
        await tester.tap(find.byKey(const Key('practice_line_1')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.byKey(const Key('practice_gap_3')));
        await tester.tap(find.byKey(const Key('practice_gap_3')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // 3. Mastery (inner width < 420 uses column, >= 420 uses 2-col wrap)
        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<EliteMasteryBloc>.value(value: mockBloc),
              BlocProvider<AuthBloc>.value(value: mockAuthBloc),
              BlocProvider<EconomyBloc>.value(value: mockEconomyBloc),
              BlocProvider<ThemeCubit>.value(value: themeCubit),
            ],
            child: ScreenUtilInit(
              designSize: size,
              builder: (_, _) => MaterialApp(
                theme: AppTheme.lightTheme,
                home: Builder(
                  builder: (innerCtx) => MediaQuery(
                    data: MediaQuery.of(
                      innerCtx,
                    ).copyWith(textScaler: const TextScaler.linear(1.4)),
                    child: const StoryBuilderScreen(level: 1),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
        if (size.width - 32 < 420) {
          expect(find.byKey(const Key('mastery_deck_column')), findsOneWidget);
        } else {
          expect(find.byKey(const Key('mastery_deck_wrap')), findsOneWidget);
        }

        // Verify stitching all 4 cards and revealing the Check Order CTA renders zero overflow at 1.4x
        for (final idx in [2, 1, 3, 0]) {
          await tester.ensureVisible(find.byKey(Key('mastery_deck_card_$idx')));
          await tester.tap(find.byKey(Key('mastery_deck_card_$idx')));
          await tester.pump();
        }
        await tester.ensureVisible(
          find.byKey(const Key('story_builder_finalize_button')),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        expect(find.text('Check Order'), findsOneWidget);
        expect(
          find.byKey(const Key('story_builder_speak_overlay')),
          findsNothing,
        );
      },
    );
  }
}
