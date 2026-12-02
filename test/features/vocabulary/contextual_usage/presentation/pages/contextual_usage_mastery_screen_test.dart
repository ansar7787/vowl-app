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
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/pages/contextual_usage_mastery_screen.dart';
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
  late _MockHapticService mockHaptic;
  late _MockSoundService mockSound;
  late _MockTtsService mockTts;
  late _MockLocaleService mockLocale;
  late _MockAppLogger mockLogger;
  late _MockAnalyticsService mockAnalytics;
  late _MockAdService mockAd;
  late _MockNetworkInfo mockNet;
  late StreamController<VocabularyState> streamController;

  const quest1 = VocabularyQuest(
    id: 'VOC_CONTEXTUAL_L1_MASTERY_Q1',
    type: QuestType.vocabulary,
    subtype: GameSubtype.contextualUsage,
    instruction: 'Swipe each context card toward the word that fits it.',
    difficulty: 1,
    word: 'DAMAGE',
    options: ['DAMAGE', 'INJURE'],
    prompt: 'Hailstones could _____ the solar panels.',
    correctAnswer: 'DAMAGE',
    usageExample: "Twisting might _____ the keeper's ankle.",
    clueType: 'INJURE',
    evidenceWords: ['solar panels', "keeper's ankle"],
    definition: 'Damage = objects; Injure = bodies.',
    nuanceDifference: 'Objects -> DAMAGE | Bodies -> INJURE',
    explanation: 'Solar panels are property; ankles are bodies.',
    hint: 'Check object vs. body.',
  );

  const initialLoaded = VocabularyLoaded(
    quests: [quest1],
    currentIndex: 0,
    livesRemaining: 3,
    answerStatus: AnswerStatus.unanswered,
    hintsAvailable: 2,
  );

  setUpAll(() {
    registerFallbackValue(_FakeVocabularyEvent());
    registerFallbackValue(_FakeVocabularyState());
    registerFallbackValue(_FakeEconomyEvent());
    registerFallbackValue(_FakeEconomyState());
  });

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({
      'has_seen_briefing_contextualUsage': true,
    });
    await di.sl.reset();

    mockVocabularyBloc = _MockVocabularyBloc();
    mockAuthBloc = _MockAuthBloc();
    mockEconomyBloc = _MockEconomyBloc();
    mockHaptic = _MockHapticService();
    mockSound = _MockSoundService();
    mockTts = _MockTtsService();
    mockLocale = _MockLocaleService();
    mockLogger = _MockAppLogger();
    mockAnalytics = _MockAnalyticsService();
    mockAd = _MockAdService();
    mockNet = _MockNetworkInfo();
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

    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockHaptic.error()).thenAnswer((_) async {});
    when(() => mockHaptic.warning()).thenAnswer((_) async {});
    when(() => mockSound.playCorrect()).thenAnswer((_) async {});
    when(
      () => mockSound.playCorrect(comboStep: any(named: 'comboStep')),
    ).thenAnswer((_) async {});
    when(() => mockSound.playWrong()).thenAnswer((_) async {});
    when(() => mockSound.stopTts()).thenAnswer((_) async {});
    when(() => mockSound.stopAudio()).thenAnswer((_) async {});
    when(
      () => mockTts.isSpeakingNotifier,
    ).thenReturn(ValueNotifier<bool>(false));
    when(() => mockTts.stop()).thenAnswer((_) async {});
    when(
      () => mockTts.preWarm(locale: any(named: 'locale')),
    ).thenAnswer((_) async {});
    when(() => mockTts.speak(any())).thenAnswer((_) async {});
    when(() => mockNet.isConnected).thenAnswer((_) async => true);
    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));

    di.sl.registerSingleton<HapticService>(mockHaptic);
    di.sl.registerSingleton<SoundService>(mockSound);
    di.sl.registerSingleton<TtsService>(mockTts);
    di.sl.registerSingleton<LocaleService>(mockLocale);
    di.sl.registerSingleton<AppLogger>(mockLogger);
    di.sl.registerSingleton<AnalyticsService>(mockAnalytics);
    di.sl.registerSingleton<AdService>(mockAd);
    di.sl.registerSingleton<NetworkInfo>(mockNet);
  });

  tearDown(() async {
    await streamController.close();
    VowlMotion.lowAnimationModeOverride.value = false;
    await di.sl.reset();
  });

  Widget buildTestable() {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      builder: (_, _) => MaterialApp(
        theme: AppTheme.lightTheme,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<VocabularyBloc>.value(value: mockVocabularyBloc),
            BlocProvider<AuthBloc>.value(value: mockAuthBloc),
            BlocProvider<EconomyBloc>.value(value: mockEconomyBloc),
          ],
          child: const ContextualUsageMasteryScreen(level: 1),
        ),
      ),
    );
  }

  Future<void> pumpMastery(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(buildTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
  }

  testWidgets('typedef resolves and shows GameShimmerLoading when loading', (
    tester,
  ) async {
    when(() => mockVocabularyBloc.state).thenReturn(const VocabularyLoading());
    whenListen(
      mockVocabularyBloc,
      streamController.stream,
      initialState: const VocabularyLoading(),
    );

    await pumpMastery(tester);
    expect(find.byType(GameShimmerLoading), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('shows GameErrorView on VocabularyError', (tester) async {
    const err = VocabularyError('Network error');
    when(() => mockVocabularyBloc.state).thenReturn(err);
    whenListen(mockVocabularyBloc, streamController.stream, initialState: err);

    await pumpMastery(tester);
    expect(find.byType(GameErrorView), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('completing both cards submits SubmitAnswer(true) and feedback', (
    tester,
  ) async {
    await pumpMastery(tester);

    expect(find.byType(SpeedChallengeTimer), findsOneWidget);
    expect(find.text('Question 1 of 2'), findsOneWidget);

    // Audio-first mode toggle hides text and reveals/speaks on tap
    await tester.tap(find.byKey(const Key('mastery_audio_mode_btn')));
    await tester.pump();
    expect(find.byKey(const Key('mastery_audio_reveal_tap')), findsOneWidget);
    await tester.tap(find.byKey(const Key('mastery_audio_reveal_tap')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mastery_audio_mode_btn')));
    await tester.pump();
    verify(() => mockTts.speak(any())).called(greaterThanOrEqualTo(1));

    // Swipe Left on Card 1 (DAMAGE)
    final card1 = find.byKey(
      const Key('mastery_swipe_card_VOC_CONTEXTUAL_L1_MASTERY_Q1_0'),
    );
    await tester.ensureVisible(card1);
    await tester.fling(card1, const Offset(-260, 0), 1000);
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Question 2 of 2'), findsOneWidget);

    // Tap Right pole on Card 2 (INJURE)
    final rightBtn = find.byKey(const Key('mastery_right_pole_btn'));
    await tester.ensureVisible(rightBtn);
    await tester.tap(rightBtn);
    await tester.pump(const Duration(milliseconds: 250));

    verify(() => mockVocabularyBloc.add(const SubmitAnswer(true))).called(1);

    streamController.add(
      initialLoaded.copyWith(answerStatus: AnswerStatus.correct),
    );
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byType(GameFeedbackCard), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets(
    'wrong pole choice submits SubmitAnswer(false) and resets combo',
    (tester) async {
      await pumpMastery(tester);

      final rightBtn = find.byKey(const Key('mastery_right_pole_btn'));
      await tester.ensureVisible(rightBtn);
      await tester.tap(rightBtn);
      await tester.pump(const Duration(milliseconds: 250));

      verify(() => mockVocabularyBloc.add(const SubmitAnswer(false))).called(1);
      expect(find.text('1x'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    },
  );
}
