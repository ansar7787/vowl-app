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
import 'package:vowl/core/presentation/widgets/games/dialogs/vowl_pause_bottom_sheet.dart';
import 'package:vowl/core/utils/widgets/translation_download_sheet.dart';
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
import 'package:vowl/features/vocabulary/presentation/bloc/vocabulary_bloc.dart';

class _MockVocabBloc extends MockBloc<VocabularyEvent, VocabularyState>
    implements VocabularyBloc {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockEconomyBloc extends MockBloc<EconomyEvent, EconomyState>
    implements EconomyBloc {}

class _MockHaptic extends Mock implements HapticService {}

class _MockSound extends Mock implements SoundService {}

class _MockTts extends Mock implements TtsService {}

class _MockRec extends Mock implements AudioRecordingService {}

class _MockSpeech extends Mock implements SpeechService {}

class _MockLocale extends Mock implements LocaleService {}

class _MockLogger extends Mock implements AppLogger {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockAd extends Mock implements AdService {}

class _MockNet extends Mock implements NetworkInfo {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const learnJson = '''
  {
    "gameType": "idioms",
    "phase": "learn",
    "quests": [
      {
        "id": "L1_Q1",
        "level": 1,
        "cefr": "A2",
        "difficulty": 1,
        "word": "BREAK THE ICE",
        "topicTag": "Social",
        "formulaParts": ["BREAK", "THE", "ICE"],
        "literalImage": "Smashing frozen ice on a lake.",
        "figurativeMeaning": "Start friendly conversation when people feel shy.",
        "plainEnglish": "ease tension",
        "register": "Casual • Everyday",
        "origin": "From ships clearing winter ice.",
        "avoidWhen": "Skip in solemn ceremonies.",
        "contextSentence": "He told a quick joke to break the ice.",
        "reactionPrompt": "New classmates were quiet until Maya broke the ice.",
        "reactionChoices": ["Everyone started chatting", "They left the room"],
        "reactionAnswer": "Everyone started chatting"
      }
    ]
  }
  ''';

  const blindPracticeJson = '''
  {
    "gameType": "idioms",
    "phase": "practice",
    "quests": [
      {
        "id": "P1_Q1",
        "level": 1,
        "cefr": "A2",
        "difficulty": 1,
        "word": "BREAK THE ICE",
        "exercises": [
          {
            "exerciseType": "blindRecall",
            "interactionType": "typeRecall",
            "word": "BREAK THE ICE",
            "question": "Type the idiom that means easing awkward silence:",
            "sentencePrefix": "A warm smile helps",
            "sentenceSuffix": "with new teammates.",
            "correctAnswer": "BREAK THE ICE",
            "hint": "Three words starting with break.",
            "feedbackIfWrong": "Say break the ice."
          }
        ]
      }
    ]
  }
  ''';

  const masteryQuest = VocabularyQuest(
    id: 'VOC_IDIOMS_L1_Q1',
    type: QuestType.vocabulary,
    subtype: GameSubtype.idioms,
    instruction: "Everyone looked nervous at dinner until Sara ___.",
    difficulty: 1,
    clueType: 'Social',
    word: 'BREAK THE ICE',
    options: [
      'BROKE THE ICE',
      'HIT THE SACK',
      'MISSED THE BOAT',
      'CUT CORNERS',
    ],
    correctAnswer: 'BROKE THE ICE',
    correctAnswerIndex: 0,
    hint: 'Means easing awkward silence.',
    literalVsFigurative:
        'Literally cracking frozen water vs easing tension in a room.',
    nuanceDifference: 'Used for friendly social warm-ups.',
  );

  late _MockVocabBloc mockVocabBloc;
  late _MockAuthBloc mockAuthBloc;
  late _MockEconomyBloc mockEconomyBloc;
  late StreamController<VocabularyState> vocabStream;

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({'has_seen_briefing_idioms': true});
    await di.sl.reset();

    mockVocabBloc = _MockVocabBloc();
    mockAuthBloc = _MockAuthBloc();
    mockEconomyBloc = _MockEconomyBloc();
    vocabStream = StreamController<VocabularyState>.broadcast();

    final haptic = _MockHaptic();
    final sound = _MockSound();
    final tts = _MockTts();
    final rec = _MockRec();
    final speech = _MockSpeech();
    final locale = _MockLocale();
    final logger = _MockLogger();
    final analytics = _MockAnalytics();
    final ad = _MockAd();
    final net = _MockNet();

    when(() => mockVocabBloc.state).thenReturn(
      const VocabularyLoaded(
        quests: [masteryQuest],
        currentIndex: 0,
        livesRemaining: 3,
      ),
    );
    when(() => mockVocabBloc.stream).thenAnswer((_) => vocabStream.stream);
    registerFallbackValue(const NextQuestion());
    when(() => mockVocabBloc.add(any())).thenReturn(null);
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
    await vocabStream.close();
    await di.sl.reset();
  });

  Widget hostApp({
    required Size size,
    required EdgeInsets viewPadding,
    required EdgeInsets padding,
    EdgeInsets viewInsets = EdgeInsets.zero,
    required Widget child,
  }) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<VocabularyBloc>.value(value: mockVocabBloc),
        BlocProvider<AuthBloc>.value(value: mockAuthBloc),
        BlocProvider<EconomyBloc>.value(value: mockEconomyBloc),
      ],
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        minTextAdapt: true,
        builder: (_, _) => MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (_, appChild) => MediaQuery(
            data: MediaQueryData(
              size: size,
              viewPadding: viewPadding,
              padding: padding,
              viewInsets: viewInsets,
              disableAnimations: true,
              textScaler: const TextScaler.linear(1.2),
            ),
            child: appChild!,
          ),
          home: child,
        ),
      ),
    );
  }

  testWidgets(
    'Learn, Practice, Mastery, and Feedback card clear 3-button (56dp) and gesture (24dp) nav bars',
    (tester) async {
      final errors = <String>[];
      final prevHandler = FlutterError.onError;
      FlutterError.onError = (d) => errors.add(d.toString());

      const size = Size(360, 640);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      try {
        for (final navHeight in [56.0, 24.0]) {
          final navPadding = EdgeInsets.only(bottom: navHeight);

          await tester.pumpWidget(
            hostApp(
              size: size,
              viewPadding: navPadding,
              padding: navPadding,
              child: IdiomsLearnScreen(
                level: 1,
                assetLoader: (_) async => learnJson,
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 300));
          final learnCta = tester.getRect(find.text('See meaning'));
          expect(learnCta.bottom, lessThanOrEqualTo(size.height - navHeight));

          await tester.tap(find.text('See meaning'));
          await tester.pump(const Duration(milliseconds: 250));
          await tester.tap(find.text('See example'));
          await tester.pump(const Duration(milliseconds: 250));
          final beat3Cta = tester.getRect(find.text('Start practice'));
          expect(beat3Cta.bottom, lessThanOrEqualTo(size.height - navHeight));

          await tester.pumpWidget(
            hostApp(
              size: size,
              viewPadding: navPadding,
              padding: navPadding,
              child: IdiomsPracticeScreen(
                level: 1,
                assetLoader: (_) async => blindPracticeJson,
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 300));
          final practiceCta = tester.getRect(find.text('Check answer'));
          expect(
            practiceCta.bottom,
            lessThanOrEqualTo(size.height - navHeight),
          );

          await tester.pumpWidget(
            hostApp(
              size: size,
              viewPadding: navPadding,
              padding: EdgeInsets.zero,
              viewInsets: const EdgeInsets.only(bottom: 260),
              child: IdiomsPracticeScreen(
                level: 1,
                assetLoader: (_) async => blindPracticeJson,
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 300));
          final keyboardCta = tester.getRect(find.text('Check answer'));
          expect(keyboardCta.bottom, lessThanOrEqualTo(size.height - 260));

          await tester.pumpWidget(
            hostApp(
              size: size,
              viewPadding: navPadding,
              padding: navPadding,
              child: const IdiomsMasteryScreen(level: 1),
            ),
          );
          await tester.pump(const Duration(milliseconds: 350));
          for (
            var attempt = 0;
            attempt < 4 && find.text('BROKE THE ICE').evaluate().isEmpty;
            attempt++
          ) {
            await tester.ensureVisible(find.text('Skip'));
            await tester.pump();
            await tester.tap(find.text('Skip'));
            await tester.pump(const Duration(milliseconds: 150));
          }
          await tester.ensureVisible(find.text('Choose'));
          await tester.pump();
          await tester.tap(find.text('Choose'));
          await tester.pump(const Duration(milliseconds: 350));
          final continueRect = tester.getRect(find.text('CONTINUE'));
          expect(
            continueRect.bottom,
            lessThanOrEqualTo(size.height - navHeight),
          );
        }

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 300));
      } finally {
        FlutterError.onError = prevHandler;
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      }

      expect(errors, isEmpty, reason: errors.join('\n'));
    },
  );

  testWidgets(
    'Pause sheet and Mastery Skip/Choose controls stay above 3-button nav bar',
    (tester) async {
      final errors = <String>[];
      final prevHandler = FlutterError.onError;
      FlutterError.onError = (d) => errors.add(d.toString());

      const size = Size(360, 640);
      const navHeight = 56.0;
      const navPadding = EdgeInsets.only(bottom: navHeight);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      try {
        await tester.pumpWidget(
          hostApp(
            size: size,
            viewPadding: navPadding,
            padding: navPadding,
            child: const IdiomsMasteryScreen(level: 1),
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));

        await tester.ensureVisible(find.text('Choose'));
        await tester.pump();
        final chooseRect = tester.getRect(find.text('Choose'));
        expect(chooseRect.bottom, lessThanOrEqualTo(size.height - navHeight));

        await tester.pumpWidget(
          hostApp(
            size: size,
            viewPadding: navPadding,
            padding: navPadding,
            child: Scaffold(
              body: Builder(
                builder: (ctx) => Center(
                  child: ElevatedButton(
                    onPressed: () => VowlPauseBottomSheet.show(
                      ctx,
                      onResume: () {},
                      onRestart: () {},
                      onQuit: () {},
                      onBriefing: () {},
                      category: 'vocabulary',
                    ),
                    child: const Text('Open Pause'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open Pause'));
        await tester.pumpAndSettle();

        final rulesRect = tester.getRect(find.text('Level Rules & Objectives'));
        expect(rulesRect.bottom, lessThanOrEqualTo(size.height - navHeight));

        Navigator.of(
          tester.element(find.text('Level Rules & Objectives')),
        ).pop();
        await tester.pumpAndSettle();

        final pendingDownload = Completer<void>();
        await tester.pumpWidget(
          hostApp(
            size: size,
            viewPadding: navPadding,
            padding: navPadding,
            child: Scaffold(
              body: Builder(
                builder: (ctx) => Center(
                  child: ElevatedButton(
                    onPressed: () => TranslationDownloadSheet.show(
                      ctx,
                      pendingDownload.future,
                    ),
                    child: const Text('Open Download'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open Download'));
        await tester.pump();
        for (int i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 120));
        }

        final pctFinder = find.textContaining('%');
        expect(pctFinder, findsWidgets);
        final pctRect = tester.getRect(pctFinder.first);
        expect(pctRect.bottom, lessThanOrEqualTo(size.height - navHeight));
        pendingDownload.complete();
        await tester.pump(const Duration(milliseconds: 600));

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 300));
      } finally {
        FlutterError.onError = prevHandler;
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      }

      expect(errors, isEmpty, reason: errors.join('\n'));
    },
  );
}
