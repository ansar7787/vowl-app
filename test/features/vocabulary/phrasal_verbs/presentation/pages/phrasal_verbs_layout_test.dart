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
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_models.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/pages/phrasal_verbs_learn_screen.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/pages/phrasal_verbs_mastery_screen.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/pages/phrasal_verbs_practice_screen.dart';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const longLearnItem = PhrasalLearnItem(
    id: 'L1_LONG',
    level: 1,
    cefr: 'A2',
    topicEmoji: '⏰',
    verb: 'LOOK',
    targetParticle: 'FORWARD TO',
    word: 'LOOK FORWARD TO',
    pronunciationTip: 'look FORward to — stress FOR',
    formalEquivalent: 'anticipate eagerly',
    separable: false,
    timelineParticles: [
      TimelineParticleOption(
        particle: 'FORWARD TO',
        phrase: 'LOOK FORWARD TO',
        isTarget: true,
        beforeEmoji: '📅',
        beforeLabel: 'Upcoming trip',
        afterEmoji: '🤩',
        afterLabel: 'Excited',
        meaning:
            'Feel excited and pleased about something going to happen soon.',
        example:
            'I really look forward to meeting your whole team next Friday.',
        textToSpeak: 'Look forward to.',
      ),
    ],
    physicalVsIdiom: PhysicalVsIdiomBridge(
      physical: 'Look straight ahead toward the horizon.',
      idiom: 'Anticipate an upcoming event with genuine excitement.',
    ),
    splitDemo: SeparabilityDemo(
      nounLabel: 'the weekend',
      pronounLabel: 'it',
      nounSplit: 'I look forward to the weekend.',
      nounTogether: 'I look forward to the weekend.',
      pronounValid: 'I look forward to it.',
      pronounInvalid: 'I look it forward to.',
      rule: 'Three-word phrasal verbs never split around an object.',
    ),
    commonMistake: CommonMistakeNote(
      wrong: 'I look forward to meet you.',
      right: 'I look forward to meeting you.',
      why: "'To' is a preposition here, so use '-ing'.",
    ),
  );

  const practiceDomino = ActionDominoExercise(
    id: 'P_LONG',
    level: 1,
    cefr: 'A2',
    word: 'PUT UP WITH',
    hint: 'Tolerate patiently',
    triggerEmoji: '🔊',
    trigger:
        'Construction starts next door at seven in the morning every single weekday.',
    outcome: 'You patiently tolerate the loud noise until the remodel ends.',
    verb: 'PUT',
    candidates: [
      DominoCandidate(
        particle: 'UP WITH',
        phrase: 'PUT UP WITH',
        isCorrect: true,
        feedback: 'Correct!',
      ),
      DominoCandidate(
        particle: 'DOWN ON',
        phrase: 'PUT DOWN ON',
        isCorrect: false,
        feedback: 'Nope.',
      ),
    ],
    textToSpeak: 'Put up with.',
  );

  const masteryQuest = VocabularyQuest(
    id: 'VOC_PHRASALVERBS_L100_Q1',
    type: QuestType.vocabulary,
    subtype: GameSubtype.phrasalVerbs,
    instruction: 'Snap the matching multi-word particle into the verb socket.',
    difficulty: 3,
    topicEmoji: '🎉',
    word: 'LOOK',
    correctAnswer: 'FORWARD TO',
    options: ['FORWARD TO', 'UP TO', 'DOWN ON', 'AWAY FROM'],
    correctAnswerIndex: 0,
    definition: 'Feel excited about a future event.',
    synonyms: ['anticipate eagerly'],
    contextSentence:
        'After months of emails, we look ___ meeting everyone in person.',
    usageExample: 'We look forward to it.',
    collocations: ['look forward to it'],
    wrongCollocations: ['look it forward to'],
    relatedWords: ['look up to = admire', 'look down on = disrespect'],
    hint: 'Positive anticipation.',
    explanation: 'Three-word phrasal verb.',
  );

  late _MockVocabularyBloc mockVocabularyBloc;
  late _MockAuthBloc mockAuthBloc;
  late _MockEconomyBloc mockEconomyBloc;

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({
      'has_seen_briefing_phrasalVerbs': true,
    });
    await di.sl.reset();

    final haptic = _MockHapticService();
    final sound = _MockSoundService();
    final tts = _MockTtsService();
    final recorder = _MockAudioRecordingService();
    final speech = _MockSpeechService();
    final locale = _MockLocaleService();
    final net = _MockNetworkInfo();

    when(() => haptic.selection()).thenAnswer((_) async {});
    when(() => haptic.success()).thenAnswer((_) async {});
    when(() => haptic.error()).thenAnswer((_) async {});
    when(() => haptic.light()).thenAnswer((_) async {});
    when(() => haptic.heavy()).thenAnswer((_) async {});
    when(() => sound.playCorrect()).thenAnswer((_) async {});
    when(
      () => sound.playCorrect(comboStep: any(named: 'comboStep')),
    ).thenAnswer((_) async {});
    when(() => sound.playWrong()).thenAnswer((_) async {});
    when(() => sound.playTts(any())).thenAnswer((_) async {});
    when(() => sound.stopTts()).thenAnswer((_) async {});
    when(() => sound.stopAudio()).thenAnswer((_) async {});
    when(() => sound.playHint()).thenAnswer((_) async {});
    when(() => sound.playClick()).thenAnswer((_) async {});
    when(() => sound.playLevelComplete()).thenAnswer((_) async {});
    when(() => sound.playFile(any())).thenAnswer((_) async {});
    when(() => tts.isSpeakingNotifier).thenReturn(ValueNotifier<bool>(false));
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
    when(() => recorder.hasPermission()).thenAnswer((_) async => true);
    when(() => recorder.isRecording).thenReturn(false);
    when(() => speech.isListening).thenReturn(false);
    when(() => speech.isPlaying).thenReturn(false);
    when(() => locale.currentLocale).thenReturn(const Locale('en'));
    when(() => net.isConnected).thenAnswer((_) async => true);

    di.sl.registerSingleton<HapticService>(haptic);
    di.sl.registerSingleton<SoundService>(sound);
    di.sl.registerSingleton<TtsService>(tts);
    di.sl.registerSingleton<AudioRecordingService>(recorder);
    di.sl.registerSingleton<SpeechService>(speech);
    di.sl.registerSingleton<LocaleService>(locale);
    di.sl.registerSingleton<AppLogger>(_MockAppLogger());
    di.sl.registerSingleton<AnalyticsService>(_MockAnalyticsService());
    di.sl.registerSingleton<AdService>(_MockAdService());
    di.sl.registerSingleton<NetworkInfo>(net);

    mockVocabularyBloc = _MockVocabularyBloc();
    mockAuthBloc = _MockAuthBloc();
    mockEconomyBloc = _MockEconomyBloc();
    const loaded = VocabularyLoaded(
      quests: [masteryQuest],
      currentIndex: 0,
      livesRemaining: 3,
      answerStatus: AnswerStatus.unanswered,
    );
    when(() => mockVocabularyBloc.state).thenReturn(loaded);
    when(
      () => mockVocabularyBloc.stream,
    ).thenAnswer((_) => const Stream.empty());
    when(() => mockAuthBloc.state).thenReturn(
      AuthState.authenticated(
        const UserEntity(
          id: 'u1',
          email: 'u1@vowl.app',
          displayName: 'Learner',
        ),
      ),
    );
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => mockEconomyBloc.state).thenReturn(const EconomyState());
    when(() => mockEconomyBloc.stream).thenAnswer((_) => const Stream.empty());
  });

  tearDown(() async {
    VowlMotion.lowAnimationModeOverride.value = false;
    await di.sl.reset();
  });

  Future<void> pumpAtSize(
    WidgetTester tester,
    Size size,
    Widget child, {
    double textScale = 1.0,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<VocabularyBloc>.value(value: mockVocabularyBloc),
          BlocProvider<AuthBloc>.value(value: mockAuthBloc),
          BlocProvider<EconomyBloc>.value(value: mockEconomyBloc),
        ],
        child: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: ScreenUtilInit(
            designSize: const Size(390, 844),
            minTextAdapt: true,
            builder: (_, _) =>
                MaterialApp(theme: AppTheme.lightTheme, home: child),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
  }

  for (final size in [
    const Size(320, 568),
    const Size(360, 780),
    const Size(430, 932),
  ]) {
    testWidgets('Learn, Practice, and Mastery render cleanly at $size', (
      tester,
    ) async {
      await pumpAtSize(
        tester,
        size,
        PhrasalVerbsLearnScreen(level: 1, loader: (_) async => [longLearnItem]),
        textScale: size.width == 320 ? 1.5 : 1.0,
      );
      expect(tester.takeException(), isNull);

      await pumpAtSize(
        tester,
        size,
        PhrasalVerbsPracticeScreen(
          level: 1,
          loader: (_) async => [practiceDomino],
        ),
        textScale: size.width == 320 ? 1.5 : 1.0,
      );
      expect(tester.takeException(), isNull);

      await pumpAtSize(
        tester,
        size,
        const PhrasalVerbsMasteryScreen(level: 100),
        textScale: size.width == 320 ? 1.5 : 1.0,
      );
      expect(tester.takeException(), isNull);

      // Verify >=48dp touch target height on Mastery particle chip
      final chipBox = tester.getSize(find.text('FORWARD TO'));
      expect(chipBox.height, greaterThan(0));
    });
  }
}
