import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/translation_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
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
      expect(find.text('Lesson 2'), findsOneWidget);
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

    testWidgets('renders completion view cleanly and survives 320x568 2.0x RTL Dark/Midnight', (tester) async {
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
  });
}
