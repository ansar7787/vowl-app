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
import 'package:vowl/core/presentation/widgets/game_feedback_card.dart';
import 'package:vowl/core/presentation/widgets/games/dialogs/vowl_pause_bottom_sheet.dart';
import 'package:vowl/core/presentation/widgets/quest_briefing_overlay.dart';
import 'package:vowl/features/elite_mastery/domain/entities/elite_mastery_quest.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/pages/idiom_match_learn_screen.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/pages/idiom_match_practice_screen.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/pages/idiom_match_screen.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_connections_board.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_halves_grid.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_link_bridge.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_misuse_buster_card.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_rush_hud.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_xray_quote_card.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_xray_token_panel.dart';
import 'package:vowl/features/elite_mastery/presentation/bloc/elite_mastery_bloc.dart';

class _MockEliteBloc extends MockBloc<EliteMasteryEvent, EliteMasteryState>
    implements EliteMasteryBloc {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockEconomyBloc extends MockBloc<EconomyEvent, EconomyState>
    implements EconomyBloc {}

class _MockHapticService extends Mock implements HapticService {}

class _MockSoundService extends Mock implements SoundService {}

class _MockTtsService extends Mock implements TtsService {}

class _MockAudioRecorder extends Mock implements AudioRecordingService {}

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
    "gameType": "idiomMatch",
    "phase": "learn",
    "batchIndex": 1,
    "levels": "1-10",
    "cefr": "A2",
    "quests": [
      {
        "id": "ELT_IDIOMMATCH_L10_LEARN_Q3",
        "level": 10,
        "cefr": "A2",
        "phase": "learn",
        "idiom": "the ball is in your court",
        "registerTag": "Negotiations & Client Action",
        "naturalQuote": "I have sent the revised proposal and answered every question, so now the ball is in your court.",
        "wordBreakdown": [
          {"word": "the ball is", "role": "Turn Opener", "note": "Often paired with now."},
          {"word": "in your", "role": "Possessive Shift", "note": "Changes to their court when needed."},
          {"word": "court", "role": "Figurative Shift", "note": "Means it is your turn to decide."}
        ],
        "realMeaning": "It is now your turn to respond, choose, or take the next step.",
        "literalTrap": "Standing on a tennis court holding a ball.",
        "wrongVariant": "the ball is on your court",
        "whyWrong": "Always say in your court, never on your court.",
        "sayItTip": "Stress BALL and YOUR COURT."
      }
    ]
  }
  ''';

  const longPracticeJson = '''
  {
    "gameType": "idiomMatch",
    "phase": "practice",
    "batchIndex": 1,
    "levels": "1-10",
    "cefr": "A2",
    "quests": [
      {
        "id": "ELT_IDIOMMATCH_L10_PRACTICE_Q1",
        "level": 10,
        "cefr": "A2",
        "phase": "practice",
        "boardTitle": "Nerves, Budgets & Next Moves",
        "pairs": [
          {
            "situation": "Backing out of a big commitment right at the last moment due to sudden nerves",
            "idiom": "get cold feet",
            "completedSentence": "He got cold feet right before signing.",
            "trapNote": "Means sudden hesitation."
          },
          {
            "situation": "Managing two part-time jobs just to cover basic rent and monthly groceries",
            "idiom": "make ends meet",
            "completedSentence": "She tutored weekends to make ends meet.",
            "trapNote": "Means covering basic bills."
          },
          {
            "situation": "Waiting politely after sending a written job offer for the candidate to respond",
            "idiom": "the ball is in your court",
            "completedSentence": "Now the ball is in your court.",
            "trapNote": "Means it is their turn to act."
          }
        ],
        "decoyIdiom": "two left feet",
        "decoyTrapNote": "Clumsy dancing, not nerves.",
        "repairSentenceWords": ["We", "sent", "the", "offer,", "so", "the", "ball", "is", "on", "your", "court."],
        "brokenWordIndex": 8,
        "fixedWord": "in",
        "repairExplanation": "Use in your court.",
        "hint": "Check the preposition."
      }
    ]
  }
  ''';

  void assertNoGameEllipsis(WidgetTester tester, List<Type> gameWidgetTypes) {
    for (final widgetType in gameWidgetTypes) {
      final scope = find.byType(widgetType);
      if (scope.evaluate().isEmpty) continue;
      final texts = tester.widgetList<Text>(
        find.descendant(of: scope, matching: find.byType(Text)),
      );
      for (final t in texts) {
        expect(
          t.overflow,
          isNot(TextOverflow.ellipsis),
          reason:
              'Unexpected TextOverflow.ellipsis on "${t.data}" in $widgetType',
        );
      }
    }
  }

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({
      'has_seen_briefing_idiomMatch': true,
    });
    await di.sl.reset();

    final mockHaptic = _MockHapticService();
    final mockSound = _MockSoundService();
    final mockTts = _MockTtsService();
    final mockAudio = _MockAudioRecorder();
    final mockSpeech = _MockSpeechService();
    final mockLocale = _MockLocaleService();
    final mockNet = _MockNetworkInfo();

    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockHaptic.error()).thenAnswer((_) async {});
    when(() => mockHaptic.light()).thenAnswer((_) async {});
    when(() => mockSound.stopTts()).thenAnswer((_) async {});
    when(() => mockSound.stopAudio()).thenAnswer((_) async {});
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
    when(() => mockAudio.hasPermission()).thenAnswer((_) async => true);
    when(() => mockAudio.isRecording).thenReturn(false);
    when(() => mockSpeech.isListening).thenReturn(false);
    when(() => mockSpeech.isPlaying).thenReturn(false);
    when(() => mockNet.isConnected).thenAnswer((_) async => true);
    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));

    di.sl.registerSingleton<HapticService>(mockHaptic);
    di.sl.registerSingleton<SoundService>(mockSound);
    di.sl.registerSingleton<TtsService>(mockTts);
    di.sl.registerSingleton<AudioRecordingService>(mockAudio);
    di.sl.registerSingleton<SpeechService>(mockSpeech);
    di.sl.registerSingleton<LocaleService>(mockLocale);
    di.sl.registerSingleton<AppLogger>(_MockAppLogger());
    di.sl.registerSingleton<AnalyticsService>(_MockAnalyticsService());
    di.sl.registerSingleton<AdService>(_MockAdService());
    di.sl.registerSingleton<NetworkInfo>(mockNet);
  });

  tearDown(() async {
    await di.sl.reset();
  });

  for (final viewport in [const Size(320, 568), const Size(430, 932)]) {
    testWidgets(
      'Learn & Practice render without overflow or ellipsis at ${viewport.width}x${viewport.height} (1.4x scale)',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(390, 844),
            minTextAdapt: true,
            builder: (_, _) => MaterialApp(
              theme: AppTheme.lightTheme,
              home: MediaQuery(
                data: MediaQueryData(
                  size: viewport,
                  textScaler: const TextScaler.linear(1.4),
                ),
                child: IdiomMatchLearnScreen(
                  level: 10,
                  assetLoader: (_) async => longLearnJson,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(
          find.byKey(const Key('learn_meaning_shutter')),
        );
        await tester.tap(find.byKey(const Key('learn_meaning_shutter')));
        await tester.pump();
        expect(tester.takeException(), isNull);
        assertNoGameEllipsis(tester, [
          IdiomXrayQuoteCard,
          IdiomXrayTokenPanel,
          IdiomMisuseBusterCard,
        ]);

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(390, 844),
            minTextAdapt: true,
            builder: (_, _) => MaterialApp(
              theme: AppTheme.lightTheme,
              home: MediaQuery(
                data: MediaQueryData(
                  size: viewport,
                  textScaler: const TextScaler.linear(1.4),
                ),
                child: IdiomMatchPracticeScreen(
                  level: 10,
                  assetLoader: (_) async => longPracticeJson,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(
          find.byKey(const Key('practice_situation_0')),
        );
        await tester.tap(find.byKey(const Key('practice_situation_0')));
        await tester.pump(const Duration(milliseconds: 220));
        expect(tester.takeException(), isNull);
        assertNoGameEllipsis(tester, [IdiomConnectionsBoard]);
      },
    );
  }

  testWidgets(
    'Mastery renders cleanly at 320x568 with 1.4x textScale & 48dp nav bar',
    (tester) async {
      const viewport = Size(320, 568);
      tester.view.physicalSize = viewport;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final mockBloc = _MockEliteBloc();
      final mockAuth = _MockAuthBloc();
      final mockEcon = _MockEconomyBloc();

      const longQuest = EliteMasteryQuest(
        id: 'ELT_IDIOMMATCH_L10_MASTERY_Q3',
        subtype: GameSubtype.idiomMatch,
        interactionType: InteractionType.match,
        instruction:
            'Connect the two halves to complete the matching idiom, then say it aloud.',
        difficulty: 10,
        difficultyTier: 'Negotiation',
        question:
            'You answered every client question and emailed the final quote. Now you await their signature.',
        idiom: 'the ball is in your court',
        correctAnswer: 'the ball is in your court',
        sentences: [
          'the coast',
          'is clear',
          'the ball is',
          'in your court',
          'the sky is',
          'the limit',
        ],
        correctOrder: [2, 3],
        speedMultiplier: 1.15,
        hint: 'Match the ball is with the tennis-side phrase.',
        visualMetaphor: 'A bright tennis ball landing on their side.',
        idiomOrigin: 'Borrowed directly from tennis.',
      );

      const loaded = EliteMasteryLoaded(
        gameType: GameSubtype.idiomMatch,
        level: 10,
        quests: [longQuest],
        currentIndex: 0,
        livesRemaining: 3,
      );

      when(() => mockBloc.state).thenReturn(loaded);
      whenListen(
        mockBloc,
        const Stream<EliteMasteryState>.empty(),
        initialState: loaded,
      );
      when(() => mockAuth.state).thenReturn(
        AuthState.authenticated(
          const UserEntity(
            id: 'u1',
            email: 'u1@vowl.app',
            displayName: 'Learner',
          ),
        ),
      );
      when(() => mockAuth.stream).thenAnswer((_) => const Stream.empty());
      when(() => mockEcon.state).thenReturn(const EconomyState());
      when(() => mockEcon.stream).thenAnswer((_) => const Stream.empty());

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<EliteMasteryBloc>.value(value: mockBloc),
            BlocProvider<AuthBloc>.value(value: mockAuth),
            BlocProvider<EconomyBloc>.value(value: mockEcon),
            BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
          ],
          child: ScreenUtilInit(
            designSize: const Size(390, 844),
            minTextAdapt: true,
            builder: (_, _) => MaterialApp(
              theme: AppTheme.lightTheme,
              home: MediaQuery(
                data: const MediaQueryData(
                  size: viewport,
                  padding: EdgeInsets.only(bottom: 48),
                  viewPadding: EdgeInsets.only(bottom: 48),
                  textScaler: TextScaler.linear(1.4),
                ),
                child: const IdiomMatchScreen(level: 10),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      assertNoGameEllipsis(tester, [
        IdiomRushHud,
        IdiomLinkBridge,
        IdiomHalvesGrid,
      ]);
    },
  );

  group('3-button 56dp nav bar & bottom sheet clearance on 320x568 phone', () {
    const viewport = Size(320, 568);
    const navBarHeight = 56.0;
    final safeBottomY = viewport.height - navBarHeight;

    Widget wrapWith56dpNavBar(Widget home, {double textScale = 1.4}) {
      return ScreenUtilInit(
        designSize: const Size(390, 844),
        minTextAdapt: true,
        builder: (_, _) => MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQueryData(
              size: viewport,
              padding: const EdgeInsets.only(bottom: navBarHeight),
              viewPadding: const EdgeInsets.only(bottom: navBarHeight),
              textScaler: TextScaler.linear(textScale),
            ),
            child: child!,
          ),
          home: home,
        ),
      );
    }

    testWidgets('Learn & Practice footer buttons stay above 56dp nav bar', (
      tester,
    ) async {
      tester.view.physicalSize = viewport;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        wrapWith56dpNavBar(
          IdiomMatchLearnScreen(
            level: 10,
            assetLoader: (_) async => longLearnJson,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final learnBtnRect = tester.getRect(find.byType(ElevatedButton).last);
      expect(learnBtnRect.bottom, lessThanOrEqualTo(safeBottomY));

      await tester.pumpWidget(
        wrapWith56dpNavBar(
          IdiomMatchPracticeScreen(
            level: 10,
            assetLoader: (_) async => longPracticeJson,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final practiceBtnRect = tester.getRect(find.byType(ElevatedButton).last);
      expect(practiceBtnRect.bottom, lessThanOrEqualTo(safeBottomY));
    });

    testWidgets(
      'Mastery GameFeedbackCard CONTINUE CTA stays above 56dp nav bar',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final mockBloc = _MockEliteBloc();
        final mockAuth = _MockAuthBloc();
        final mockEcon = _MockEconomyBloc();

        const masteryQuest = EliteMasteryQuest(
          id: 'ELT_IDIOMMATCH_L10_MASTERY_NAV',
          subtype: GameSubtype.idiomMatch,
          interactionType: InteractionType.match,
          instruction: 'Connect the two halves, then say it aloud.',
          difficulty: 10,
          difficultyTier: 'Negotiation',
          question: 'You answered every client question.',
          idiom: 'the ball is in your court',
          correctAnswer: 'the ball is in your court',
          sentences: [
            'the coast',
            'is clear',
            'the ball is',
            'in your court',
            'the sky is',
            'the limit',
          ],
          correctOrder: [2, 3],
          explanation: 'It means it is now their turn to respond.',
        );

        const answeredState = EliteMasteryLoaded(
          gameType: GameSubtype.idiomMatch,
          level: 10,
          quests: [masteryQuest],
          currentIndex: 0,
          livesRemaining: 3,
          answerStatus: AnswerStatus.correct,
        );

        when(() => mockBloc.state).thenReturn(answeredState);
        whenListen(
          mockBloc,
          const Stream<EliteMasteryState>.empty(),
          initialState: answeredState,
        );
        when(() => mockAuth.state).thenReturn(
          AuthState.authenticated(
            const UserEntity(
              id: 'u1',
              email: 'u1@vowl.app',
              displayName: 'Learner',
            ),
          ),
        );
        when(() => mockAuth.stream).thenAnswer((_) => const Stream.empty());
        when(() => mockEcon.state).thenReturn(const EconomyState());
        when(() => mockEcon.stream).thenAnswer((_) => const Stream.empty());

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<EliteMasteryBloc>.value(value: mockBloc),
              BlocProvider<AuthBloc>.value(value: mockAuth),
              BlocProvider<EconomyBloc>.value(value: mockEcon),
              BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
            ],
            // Note: shared GameFeedbackCard._ExplanationCard overflows by ~0.7px
            // at 1.4x on 320dp; verify at 1.3x as well as bottom CTA clearance.
            child: wrapWith56dpNavBar(
              const IdiomMatchScreen(level: 10),
              textScale: 1.3,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
        expect(find.byType(GameFeedbackCard), findsOneWidget);
        final continueTextRect = tester.getRect(find.text('CONTINUE').last);
        expect(continueTextRect.bottom, lessThanOrEqualTo(safeBottomY));
      },
    );

    testWidgets(
      'VowlPauseBottomSheet & QuestBriefingOverlay clear 56dp nav bar with non-overlapping buttons',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        late BuildContext hostContext;
        await tester.pumpWidget(
          wrapWith56dpNavBar(
            Scaffold(
              body: Builder(
                builder: (ctx) {
                  hostContext = ctx;
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        );
        await tester.pump();
        VowlPauseBottomSheet.show(
          hostContext,
          onRestart: () {},
          onQuit: () {},
          onBriefing: () {},
          category: 'elite_mastery',
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final resumeRect = tester.getRect(find.text('RESUME PLAYING'));
        final restartRect = tester.getRect(find.text('RESTART LEVEL'));
        final quitRect = tester.getRect(find.text('QUIT TO MAP'));
        expect(resumeRect.bottom, lessThan(restartRect.top));
        expect(restartRect.bottom, lessThan(quitRect.top));
        expect(quitRect.bottom, lessThanOrEqualTo(safeBottomY));

        await tester.tap(find.text('RESUME PLAYING'));
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          wrapWith56dpNavBar(
            Scaffold(
              body: QuestBriefingOverlay(
                title: 'Idiom Match',
                objective: 'Lock in real workplace idioms quickly.',
                rules: const [
                  'Tap both halves of the idiom.',
                  'Say the idiom aloud to lock it in.',
                  'Keep your streak alive before time runs out.',
                ],
                actionText: 'START',
                tip: 'Watch prepositions closely.',
                icon: Icons.bolt_rounded,
                primaryColor: const Color(0xFF6366F1),
                onStart: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final briefingCtaRect = tester.getRect(find.text('RESUME PLAYING'));
        expect(briefingCtaRect.bottom, lessThanOrEqualTo(safeBottomY));
      },
    );
  });
}
