import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/game_confetti.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/translation_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/auth/domain/usecases/update_user_rewards.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/daily_words/data/services/daily_words_service.dart';
import 'package:vowl/features/daily_words/domain/entities/daily_word.dart';
import 'package:vowl/features/daily_words/presentation/bloc/daily_words_bloc.dart';
import 'package:vowl/features/daily_words/presentation/pages/daily_words_screen.dart';
import 'package:vowl/features/daily_words/presentation/widgets/daily_word_card_back.dart';
import 'package:vowl/features/daily_words/presentation/widgets/daily_word_card_front.dart';
import 'package:vowl/features/daily_words/presentation/widgets/daily_words_complete_view.dart';
import 'package:vowl/features/daily_words/presentation/widgets/word_bank_shimmer.dart';

class _MockDailyWordsBloc extends MockBloc<DailyWordsEvent, DailyWordsState>
    implements DailyWordsBloc {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _MockDailyWordsService extends Mock implements DailyWordsService {}

class _MockTtsService extends Mock implements TtsService {}

class _MockTranslationService extends Mock implements TranslationService {}

class _MockHapticService extends Mock implements HapticService {}

class _MockUpdateUserRewards extends Mock implements UpdateUserRewards {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockDailyWordsBloc mockBloc;
  late _MockAuthBloc mockAuthBloc;
  late _MockDailyWordsService mockService;
  late _MockTtsService mockTts;
  late _MockTranslationService mockTranslation;
  late _MockHapticService mockHaptic;

  const sampleWord = DailyWord(
    id: 'w_1',
    word: 'Eloquence',
    phonetic: '/ˈel.ə.kwəns/',
    partOfSpeech: 'noun',
    definition: 'Fluent and persuasive speaking or writing.',
    example: 'Her eloquence inspired the entire room.',
    difficulty: 3,
    frequencyRank: 1800,
  );

  setUpAll(() {
    registerFallbackValue(const DailyWordsLoadRequested());
    registerFallbackValue(const DailyWordNextRequested());
    registerFallbackValue(const DailyWordPreviousRequested());
    registerFallbackValue(const DailySessionRestartRequested());
    registerFallbackValue(sampleWord);
    registerFallbackValue(const DailyWordMarkedLearned(sampleWord));
    registerFallbackValue(
      const UpdateUserRewardsParams(
        gameType: 'daily_words',
        level: 1,
        xpIncrease: 5,
        coinIncrease: 10,
      ),
    );
  });

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    mockBloc = _MockDailyWordsBloc();
    mockAuthBloc = _MockAuthBloc();
    mockService = _MockDailyWordsService();
    mockTts = _MockTtsService();
    mockTranslation = _MockTranslationService();
    mockHaptic = _MockHapticService();

    when(() => mockAuthBloc.state).thenReturn(const AuthState.unauthenticated());
    when(() => mockService.isTodayCompleted).thenReturn(false);
    when(() => mockService.unlockedWordLimitToday).thenReturn(5);
    when(() => mockService.isWordLearned(any())).thenReturn(false);
    when(() => mockTts.preWarm()).thenAnswer((_) async {});
    when(() => mockTts.stop()).thenAnswer((_) async {});
    when(() => mockTts.speak(any(), rate: any(named: 'rate'), locale: any(named: 'locale'))).thenAnswer((_) async {});
    when(() => mockTranslation.getTargetLanguageBcpCode()).thenAnswer((_) async => 'es');
    when(() => mockHaptic.light()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});

    when(() => mockBloc.state).thenReturn(
      const DailyWordsState(
        status: DailyWordsStatus.loaded,
        currentDay: 2,
        currentIndex: 0,
        wordSet: DailyWordSet(day: 2, theme: 'Communication', words: [sampleWord]),
      ),
    );

    await di.sl.reset();
    di.sl.registerSingleton<LocaleService>(LocaleService());
    di.sl.registerSingleton<DailyWordsService>(mockService);
    di.sl.registerSingleton<TtsService>(mockTts);
    di.sl.registerSingleton<TranslationService>(mockTranslation);
    di.sl.registerSingleton<HapticService>(mockHaptic);
  });

  tearDown(() async {
    VowlMotion.lowAnimationModeOverride.value = false;
    await di.sl.reset();
  });

  Widget buildApp({
    Size size = const Size(390, 844),
    ThemeData? theme,
    TextDirection direction = TextDirection.ltr,
    double textScale = 1.0,
  }) {
    final router = GoRouter(
      initialLocation: AppRouter.dailyWordsRoute,
      routes: [
        GoRoute(
          path: AppRouter.dailyWordsRoute,
          builder: (_, _) => const DailyWordsScreen(),
        ),
        GoRoute(
          path: AppRouter.homeRoute,
          builder: (_, _) => const Scaffold(body: Text('HOME_ROUTE')),
        ),
        GoRoute(
          path: AppRouter.wordBankRoute,
          builder: (_, _) => const Scaffold(body: Text('WORD_BANK_ROUTE')),
        ),
      ],
    );

    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: mockAuthBloc),
        BlocProvider<DailyWordsBloc>.value(value: mockBloc),
      ],
      child: Directionality(
        textDirection: direction,
        child: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: MaterialApp.router(
            theme: theme ?? AppTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      ),
    );
  }

  group('DailyWordsScreen', () {
    testWidgets('flips cleanly between front card and back card and triggers Got It actions', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.byType(DailyWordCardFront), findsOneWidget);
      expect(find.text('Day 2'), findsOneWidget);
      expect(find.text('Communication'), findsOneWidget);
      expect(find.text('1/1'), findsOneWidget);
      expect(find.text('Eloquence'), findsOneWidget);
      expect(find.text('Show Meaning'), findsOneWidget);

      await tester.tap(find.text('Show Meaning'));
      await tester.pumpAndSettle();

      expect(find.byType(DailyWordCardBack), findsOneWidget);
      expect(find.text('Fluent and persuasive speaking or writing.'), findsOneWidget);
      expect(find.text('Review Later'), findsOneWidget);
      expect(find.text('Got It'), findsOneWidget);

      await tester.tap(find.text('Got It'));
      await tester.pumpAndSettle();
      verify(() => mockBloc.add(const DailyWordMarkedLearned(sampleWord, mastered: true))).called(1);
    });

    testWidgets('renders 2027 Swiss Bento completion view with real header, confetti, equal pair cards, and Home route', (tester) async {
      VowlMotion.lowAnimationModeOverride.value = false;
      when(() => mockBloc.state).thenReturn(
        const DailyWordsState(
          status: DailyWordsStatus.sessionComplete,
          currentDay: 2,
          currentIndex: 1,
          streak: 5,
          wordSet: DailyWordSet(day: 2, theme: 'Communication', words: [sampleWord]),
          learnedThisSession: {'w_1'},
          reviewedThisSession: {},
        ),
      );

      await tester.pumpWidget(buildApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(DailyWordsCompleteView), findsOneWidget);
      expect(find.byType(GameConfetti), findsOneWidget);
      expect(find.byType(IntrinsicHeight), findsNothing);
      expect(find.text('Day 2'), findsOneWidget);
      expect(find.text('Communication'), findsOneWidget);
      expect(find.text('1/1'), findsOneWidget);
      expect(find.text('0/0'), findsNothing);
      expect(find.text('WORDS COMPLETE'), findsOneWidget);
      expect(find.text('5 Day Streak'), findsOneWidget);
      expect(find.text('Daily Set Complete'), findsOneWidget);
      expect(find.text('+5 XP'), findsOneWidget);
      expect(find.text('+10'), findsOneWidget);

      final gotItBox = tester.getSize(
        find.ancestor(
          of: find.text('Got It'),
          matching: find.byType(Container),
        ).first,
      );
      final reviewBox = tester.getSize(
        find.ancestor(
          of: find.text('Review Later'),
          matching: find.byType(Container),
        ).first,
      );
      expect(gotItBox.height, closeTo(reviewBox.height, 0.5));

      await tester.ensureVisible(find.text('Back to Home'));
      await tester.tap(find.text('Back to Home'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('HOME_ROUTE'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('survives 320x568 2.0x RTL Dark and Midnight on completion view', (tester) async {
      when(() => mockBloc.state).thenReturn(
        const DailyWordsState(
          status: DailyWordsStatus.sessionComplete,
          currentDay: 2,
          currentIndex: 1,
          wordSet: DailyWordSet(day: 2, theme: 'Communication', words: [sampleWord]),
          learnedThisSession: {'w_1'},
        ),
      );

      await tester.pumpWidget(
        buildApp(
          size: const Size(320, 568),
          theme: AppTheme.darkTheme,
          direction: TextDirection.rtl,
          textScale: 2.0,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DailyWordsCompleteView), findsOneWidget);
      expect(find.text('Daily Set Complete'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(buildApp(theme: AppTheme.midnightTheme));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows DailyWordsShimmerLoading while loading (zero CircularProgressIndicator) and uses user selected TTS preset', (tester) async {
      when(() => mockBloc.state).thenReturn(const DailyWordsState(status: DailyWordsStatus.loading));
      await tester.pumpWidget(buildApp());
      await tester.pump();
      expect(find.byType(DailyWordsShimmerLoading), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);

      when(() => mockBloc.state).thenReturn(
        const DailyWordsState(
          status: DailyWordsStatus.loaded,
          currentDay: 2,
          currentIndex: 0,
          wordSet: DailyWordSet(day: 2, theme: 'Communication', words: [sampleWord]),
        ),
      );
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Listen'));
      verify(() => mockTts.speak('Eloquence', locale: null, rate: null)).called(1);

      await tester.tap(find.text('Slow'));
      verify(() => mockTts.speak('Eloquence', locale: null, rate: 0.3)).called(1);
    });

    testWidgets('shows Words Banked and Best Streak on replay completion instead of duplicate reward pills', (tester) async {
      when(() => mockBloc.state).thenReturn(
        const DailyWordsState(
          status: DailyWordsStatus.sessionComplete,
          currentDay: 2,
          currentIndex: 1,
          streak: 4,
          longestStreak: 9,
          totalWordsLearned: 42,
          isReplay: true,
          wordSet: DailyWordSet(day: 2, theme: 'Communication', words: [sampleWord]),
          learnedThisSession: {'w_1'},
        ),
      );

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Words Banked'), findsOneWidget);
      expect(find.text('42'), findsOneWidget);
      expect(find.text('Best Streak'), findsOneWidget);
      expect(find.text('9d'), findsOneWidget);
      expect(find.text('+5 XP'), findsNothing);
      expect(find.text('+10'), findsNothing);
    });
  });

  group('DailyWordsBloc telemetry and reward guard', () {
    test('updates replay counts on DailyWordReviewed and skips duplicate UpdateUserRewards when already completed today', () async {
      final mockRewards = _MockUpdateUserRewards();
      when(() => mockRewards.call(any())).thenAnswer((_) async => const Right(null));
      di.sl.registerSingleton<UpdateUserRewards>(mockRewards);

      when(() => mockService.init(
        userId: any(named: 'userId'),
        skillTier: any(named: 'skillTier'),
        totalLevelsCompleted: any(named: 'totalLevelsCompleted'),
      )).thenAnswer((_) async {});
      when(() => mockService.loadTodaysWords(isPremium: any(named: 'isPremium')))
          .thenAnswer((_) async => const DailyWordSet(day: 2, theme: 'Communication', words: [sampleWord]));
      when(() => mockService.isTodayCompleted).thenReturn(true);
      when(() => mockService.hasWordEntry('w_1')).thenReturn(true);
      when(() => mockService.isWordLearned('w_1')).thenReturn(true);
      when(() => mockService.streak).thenReturn(5);
      when(() => mockService.longestStreak).thenReturn(7);
      when(() => mockService.totalWordsLearned).thenReturn(15);
      when(() => mockService.completedDay).thenReturn(2);
      when(() => mockService.currentDay).thenReturn(3);
      when(() => mockService.wordsForReview).thenReturn(const []);
      when(() => mockService.masteryStats).thenReturn(const {'mastered': 15});
      when(() => mockService.wordBankEntries).thenReturn(const []);
      when(() => mockService.recordReview(any(), correct: any(named: 'correct'), promoteToMastered: any(named: 'promoteToMastered')))
          .thenAnswer((_) async {});
      when(() => mockService.completeDailySession()).thenAnswer((_) async {});

      final bloc = DailyWordsBloc(service: mockService);
      bloc.add(const DailyWordsLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.status, DailyWordsStatus.sessionComplete);
      expect(bloc.state.isReplay, isTrue);
      expect(bloc.state.learnedThisSession, {'w_1'});

      bloc.add(const DailySessionRestartRequested());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.status, DailyWordsStatus.loaded);
      expect(bloc.state.learnedThisSession, isEmpty);

      bloc.add(const DailyWordReviewed(wordId: 'w_1', correct: true, promoteToMastered: true));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.learnedThisSession, {'w_1'});

      bloc.add(const DailyWordNextRequested());
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(bloc.state.status, DailyWordsStatus.sessionComplete);
      expect(bloc.state.learnedThisSession, {'w_1'});
      expect(bloc.state.streak, 5);
      expect(bloc.state.isReplay, isTrue);
      verifyNever(() => mockRewards.call(any()));
      await bloc.close();
    });
  });
}
