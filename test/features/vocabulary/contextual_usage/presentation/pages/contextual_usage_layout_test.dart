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
import 'package:vowl/features/vocabulary/contextual_usage/presentation/controllers/contextual_usage_phase_controller.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/pages/contextual_usage_learn_screen.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/pages/contextual_usage_mastery_screen.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/pages/contextual_usage_practice_screen.dart';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockVocabularyBloc mockVocabularyBloc;
  late _MockAuthBloc mockAuthBloc;
  late _MockEconomyBloc mockEconomyBloc;

  const learnItem = ContextualUsageLearnItem(
    id: 'L1_Q1',
    level: 1,
    cefr: 'A2',
    difficulty: 1,
    register: 'Finance & News',
    wordPair: ['ECONOMIC', 'ECONOMICAL'],
    headlineRule:
        'Economic describes financial policy; economical describes saving money or fuel.',
    scenes: [
      ContextSceneStop(
        sceneLabel: 'Morning News',
        contextTag: 'The Economy',
        sentenceBefore: 'Rising exports boosted ',
        activeWord: 'economic',
        sentenceAfter: ' growth across several regions this year.',
        meaningShift: 'Connected with trade and national money systems.',
        whyItWorks: 'National growth belongs to the economy.',
        isTrap: false,
        audioSentence: 'Rising exports boosted economic growth.',
        grammarCue: 'ECONOMIC -> The Economy',
      ),
    ],
    quickMemoryHook: 'Economy = ECONOMIC; Cost-saving = ECONOMICAL.',
    collocations: ['economic growth', 'economical car'],
  );

  final practiceItem = ContextualUsagePracticeItem(
    id: 'P1_Q1',
    level: 1,
    cefr: 'A2',
    difficulty: 1,
    wordPair: const ['ECONOMIC', 'ECONOMICAL'],
    buckets: const [
      ContextBucketRule(
        id: 'A',
        word: 'ECONOMIC',
        ruleLabel: 'Economy & Trade',
      ),
      ContextBucketRule(
        id: 'B',
        word: 'ECONOMICAL',
        ruleLabel: 'Saving Money & Fuel',
      ),
    ],
    sortCards: const [
      ContextSortCard(
        id: 'S1',
        sentence:
            'Taking the night train is more _____ than flying last minute.',
        correctBucket: 'B',
        clueWord: 'than flying',
        wrongBucketCoach: 'Comparing cost savings uses economical.',
      ),
    ],
    seamChallenge: const ContextSeamChallenge(
      beforeBlank: 'Tourism plays a major ',
      afterBlank: ' role in coastal towns.',
      options: ['economic', 'economical'],
      correctWord: 'economic',
      hint: 'Jobs and money flow.',
      explanation: 'Relates to the economy.',
    ),
    audioSentence: 'Tourism plays a major economic role.',
  );

  const masteryQuest = VocabularyQuest(
    id: 'VOC_CONTEXTUAL_L10_MASTERY_Q1',
    type: QuestType.vocabulary,
    subtype: GameSubtype.contextualUsage,
    instruction: 'Swipe each context card toward the word that fits it.',
    difficulty: 1,
    word: 'ECONOMIC',
    options: ['ECONOMIC', 'ECONOMICAL'],
    prompt:
        'Our winter heating bills doubled last year. Insulating the attic is an _____ way to cut monthly costs.',
    correctAnswer: 'ECONOMICAL',
    usageExample: 'Economists warned of slower _____ growth next quarter.',
    clueType: 'ECONOMIC',
    evidenceWords: ['heating bills', 'next quarter'],
    academicField: 'Finance & News',
  );

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({
      'has_seen_briefing_contextualUsage': true,
    });
    await di.sl.reset();

    mockVocabularyBloc = _MockVocabularyBloc();
    mockAuthBloc = _MockAuthBloc();
    mockEconomyBloc = _MockEconomyBloc();

    final haptic = _MockHapticService();
    final sound = _MockSoundService();
    final tts = _MockTtsService();
    final locale = _MockLocaleService();
    final logger = _MockAppLogger();
    final analytics = _MockAnalyticsService();
    final ad = _MockAdService();
    final net = _MockNetworkInfo();

    when(() => haptic.selection()).thenAnswer((_) async {});
    when(() => sound.stopTts()).thenAnswer((_) async {});
    when(() => sound.stopAudio()).thenAnswer((_) async {});
    when(() => tts.isSpeaking).thenReturn(false);
    when(() => tts.isSpeakingNotifier).thenReturn(ValueNotifier<bool>(false));
    when(
      () => tts.preWarm(locale: any(named: 'locale')),
    ).thenAnswer((_) async {});
    when(() => tts.stop()).thenAnswer((_) async {});
    when(() => net.isConnected).thenAnswer((_) async => true);
    when(() => locale.currentLocale).thenReturn(const Locale('en'));
    when(
      () => locale.tr(
        any(),
        args: any(named: 'args'),
        fallback: any(named: 'fallback'),
      ),
    ).thenAnswer(
      (inv) =>
          inv.namedArguments[#fallback] as String? ??
          inv.positionalArguments.first as String,
    );

    di.sl.registerSingleton<HapticService>(haptic);
    di.sl.registerSingleton<SoundService>(sound);
    di.sl.registerSingleton<TtsService>(tts);
    di.sl.registerSingleton<LocaleService>(locale);
    di.sl.registerSingleton<AppLogger>(logger);
    di.sl.registerSingleton<AnalyticsService>(analytics);
    di.sl.registerSingleton<AdService>(ad);
    di.sl.registerSingleton<NetworkInfo>(net);

    const loaded = VocabularyLoaded(
      quests: [masteryQuest],
      currentIndex: 0,
      livesRemaining: 3,
      answerStatus: AnswerStatus.unanswered,
    );
    when(() => mockVocabularyBloc.state).thenReturn(loaded);
    when(
      () => mockVocabularyBloc.stream,
    ).thenAnswer((_) => const Stream<VocabularyState>.empty());
    when(() => mockAuthBloc.state).thenReturn(
      AuthState.authenticated(
        const UserEntity(
          id: 'u1',
          email: 'u1@vowl.app',
          displayName: 'Learner',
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
  });

  tearDown(() async {
    VowlMotion.lowAnimationModeOverride.value = false;
    await di.sl.reset();
  });

  for (final size in const [Size(320, 568), Size(360, 780), Size(430, 932)]) {
    testWidgets('all 3 phases render without overflow on $size at 1.5x text', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      Widget wrap(Widget home) => MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: const TextScaler.linear(1.5),
        ),
        child: ScreenUtilInit(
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
              child: home,
            ),
          ),
        ),
      );

      await tester.pumpWidget(
        wrap(
          const ContextualUsageLearnScreen(level: 1, initialItems: [learnItem]),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        wrap(
          ContextualUsagePracticeScreen(level: 1, initialItems: [practiceItem]),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        wrap(const ContextualUsageMasteryScreen(level: 1)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });
  }
}
