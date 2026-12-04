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
import 'package:vowl/features/vocabulary/idioms/presentation/pages/idioms_learn_screen.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/pages/idioms_mastery_screen.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/pages/idioms_practice_screen.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_mastery_situation_card.dart';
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

  const longLearnJson = '''
  {
    "gameType": "idioms",
    "phase": "learn",
    "quests": [
      {
        "id": "L8_Q1",
        "level": 8,
        "cefr": "A2",
        "difficulty": 1,
        "word": "GIVE SOMEONE A PIECE OF YOUR MIND",
        "topicTag": "Conflict",
        "formulaParts": ["PIECE OF", "YOUR", "MIND"],
        "literalImage": "Handing someone an actual slice of brain tissue in conversation.",
        "figurativeMeaning": "Tell someone angrily and directly why their behavior upset you.",
        "plainEnglish": "confront firmly",
        "register": "Emphatic • Spoken",
        "origin": "Used since the 1500s.",
        "avoidWhen": "Never use for gentle praise or warm thank-you notes.",
        "contextSentence": "After three late deliveries in a row, she called support to give them a piece of her mind.",
        "reactionPrompt": "Dad went to give the noisy neighbor a piece of his mind.",
        "reactionChoices": ["About to complain firmly", "Bringing over a gift"],
        "reactionAnswer": "About to complain firmly"
      }
    ]
  }
  ''';

  const longPracticeJson = '''
  {
    "gameType": "idioms",
    "phase": "practice",
    "quests": [
      {
        "id": "P8_Q1",
        "level": 8,
        "cefr": "A2",
        "difficulty": 1,
        "word": "GIVE SOMEONE A PIECE OF YOUR MIND",
        "exercises": [
          {
            "exerciseType": "phraseTumbler",
            "interactionType": "reelLock",
            "word": "GIVE SOMEONE A PIECE OF YOUR MIND",
            "question": "Lock the phrase for speaking firmly about poor service:",
            "sentencePrefix": "If they overcharge us again, I will give them a",
            "sentenceSuffix": "of my mind.",
            "connectorWords": [],
            "reels": [
              {"choices": ["piece", "slice", "chunk"], "correctIndex": 0},
              {"choices": ["mind", "head", "voice"], "correctIndex": 0}
            ],
            "correctAnswer": "GIVE SOMEONE A PIECE OF YOUR MIND",
            "hint": "Use piece + mind.",
            "feedbackIfWrong": "Always say a piece of your mind."
          }
        ]
      }
    ]
  }
  ''';

  const longMasteryQuest = VocabularyQuest(
    id: 'VOC_IDIOMS_L8_Q1',
    type: QuestType.vocabulary,
    subtype: GameSubtype.idioms,
    instruction:
        "Friend: 'The airline lost your suitcase twice and refused a refund?!' You: 'Yes, I called support and ___.'",
    difficulty: 1,
    clueType: 'Conflict',
    word: 'GIVE SOMEONE A PIECE OF YOUR MIND',
    options: [
      'GIVE SOMEONE A PIECE OF YOUR MIND',
      'HIT THE ROAD',
      'MISS THE BOAT',
      'EASIER SAID THAN DONE',
    ],
    correctAnswer: 'GIVE SOMEONE A PIECE OF YOUR MIND',
    correctAnswerIndex: 0,
    hint: 'Means confronting someone firmly.',
  );

  late _MockVocabularyBloc mockVocabularyBloc;
  late _MockAuthBloc mockAuthBloc;
  late _MockEconomyBloc mockEconomyBloc;

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({'has_seen_briefing_idioms': true});
    await di.sl.reset();

    mockVocabularyBloc = _MockVocabularyBloc();
    mockAuthBloc = _MockAuthBloc();
    mockEconomyBloc = _MockEconomyBloc();

    final haptic = _MockHapticService();
    final sound = _MockSoundService();
    final tts = _MockTtsService();
    final rec = _MockAudioRecordingService();
    final speech = _MockSpeechService();
    final locale = _MockLocaleService();
    final logger = _MockAppLogger();
    final analytics = _MockAnalyticsService();
    final ad = _MockAdService();
    final net = _MockNetworkInfo();

    when(() => mockVocabularyBloc.state).thenReturn(
      const VocabularyLoaded(
        quests: [longMasteryQuest],
        currentIndex: 0,
        livesRemaining: 3,
      ),
    );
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

    when(() => haptic.selection()).thenAnswer((_) async {});
    when(() => haptic.success()).thenAnswer((_) async {});
    when(() => haptic.error()).thenAnswer((_) async {});
    when(() => haptic.light()).thenAnswer((_) async {});
    when(() => sound.playCorrect()).thenAnswer((_) async {});
    when(
      () => sound.playCorrect(comboStep: any(named: 'comboStep')),
    ).thenAnswer((_) async {});
    when(() => sound.playWrong()).thenAnswer((_) async {});
    when(() => sound.stopTts()).thenAnswer((_) async {});
    when(() => sound.stopAudio()).thenAnswer((_) async {});
    when(() => tts.isSpeakingNotifier).thenReturn(ValueNotifier<bool>(false));
    when(() => tts.stop()).thenAnswer((_) async {});
    when(
      () => tts.preWarm(
        locale: any(named: 'locale'),
        preset: any(named: 'preset'),
      ),
    ).thenAnswer((_) async {});
    when(() => rec.hasPermission()).thenAnswer((_) async => true);
    when(() => rec.isRecording).thenReturn(false);
    when(() => speech.isListening).thenReturn(false);
    when(() => speech.isPlaying).thenReturn(false);
    when(() => net.isConnected).thenAnswer((_) async => true);
    when(() => locale.currentLocale).thenReturn(const Locale('en'));

    di.sl.registerSingleton<HapticService>(haptic);
    di.sl.registerSingleton<SoundService>(sound);
    di.sl.registerSingleton<TtsService>(tts);
    di.sl.registerSingleton<AudioRecordingService>(rec);
    di.sl.registerSingleton<SpeechService>(speech);
    di.sl.registerSingleton<LocaleService>(locale);
    di.sl.registerSingleton<AppLogger>(logger);
    di.sl.registerSingleton<AnalyticsService>(analytics);
    di.sl.registerSingleton<AdService>(ad);
    di.sl.registerSingleton<NetworkInfo>(net);
  });

  tearDown(() async {
    await di.sl.reset();
  });

  Future<void> verifyNoOverflowOrEllipsis(
    WidgetTester tester,
    Size size,
    Widget screen,
  ) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final captured = <FlutterErrorDetails>[];
    final prevHandler = FlutterError.onError;
    FlutterError.onError = (details) => captured.add(details);
    try {
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<VocabularyBloc>.value(value: mockVocabularyBloc),
            BlocProvider<AuthBloc>.value(value: mockAuthBloc),
            BlocProvider<EconomyBloc>.value(value: mockEconomyBloc),
          ],
          child: ScreenUtilInit(
            designSize: const Size(390, 844),
            minTextAdapt: true,
            builder: (_, _) => MaterialApp(
              theme: AppTheme.lightTheme,
              home: MediaQuery(
                data: MediaQueryData(
                  size: size,
                  textScaler: const TextScaler.linear(1.4),
                ),
                child: screen,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
    } finally {
      FlutterError.onError = prevHandler;
    }
    expect(
      captured,
      isEmpty,
      reason: captured.map((e) => e.toString()).join('\n---\n'),
    );
  }

  for (final entry in {
    'small_320x568': const Size(320, 568),
    'standard_390x844': const Size(390, 844),
    'large_430x932': const Size(430, 932),
  }.entries) {
    testWidgets('Learn renders cleanly without overflow on ${entry.key}', (
      tester,
    ) async {
      await verifyNoOverflowOrEllipsis(
        tester,
        entry.value,
        IdiomsLearnScreen(level: 8, assetLoader: (_) async => longLearnJson),
      );
    });

    testWidgets('Practice renders cleanly without overflow on ${entry.key}', (
      tester,
    ) async {
      await verifyNoOverflowOrEllipsis(
        tester,
        entry.value,
        IdiomsPracticeScreen(
          level: 8,
          assetLoader: (_) async => longPracticeJson,
        ),
      );
    });

    testWidgets('Mastery renders cleanly without overflow on ${entry.key}', (
      tester,
    ) async {
      await verifyNoOverflowOrEllipsis(
        tester,
        entry.value,
        const IdiomsMasteryScreen(level: 8),
      );
    });
  }

  testWidgets(
    'Mastery swipe card fills full width, centers text, and snaps cleanly back to center',
    (tester) async {
      const size = Size(390, 844);
      await verifyNoOverflowOrEllipsis(
        tester,
        size,
        const IdiomsMasteryScreen(level: 8),
      );

      final situationRect = tester.getRect(
        find.byType(IdiomsMasterySituationCard),
      );
      final frontCardFinder = find.byKey(
        const ValueKey('idioms_mastery_front_card'),
      );
      final frontCardRect = tester.getRect(frontCardFinder);
      final guideTextRect = tester.getRect(
        find.text('Does this fit the sentence?'),
      );

      expect(frontCardRect.left, closeTo(situationRect.left, 1.0));
      expect(frontCardRect.right, closeTo(situationRect.right, 1.0));
      expect(frontCardRect.center.dx, closeTo(size.width / 2, 1.0));
      expect(guideTextRect.center.dx, closeTo(frontCardRect.center.dx, 2.0));

      // Drag right slightly below threshold -> CHOOSE stamp appears, then snaps back to center.
      final gesture = await tester.startGesture(frontCardRect.center);
      await gesture.moveBy(const Offset(24, 0));
      await tester.pump();
      await gesture.moveBy(const Offset(36, 0));
      await tester.pump();
      expect(find.text('CHOOSE'), findsOneWidget);
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      final snappedRect = tester.getRect(frontCardFinder);
      expect(snappedRect.center.dx, closeTo(frontCardRect.center.dx, 1.0));
    },
  );

  testWidgets(
    'Mastery Final Recall keyboard renders cleanly on small_320x568 at 1.4x scale',
    (tester) async {
      when(() => mockVocabularyBloc.state).thenReturn(
        const VocabularyLoaded(
          quests: [longMasteryQuest, longMasteryQuest],
          currentIndex: 1,
          livesRemaining: 3,
        ),
      );
      await verifyNoOverflowOrEllipsis(
        tester,
        const Size(320, 568),
        const IdiomsMasteryScreen(level: 8),
      );
      expect(find.text('Check Answer'), findsOneWidget);
    },
  );
}
