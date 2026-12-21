import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/daily_words/data/services/daily_words_service.dart';
import 'package:vowl/features/daily_words/domain/entities/word_progress.dart';
import 'package:vowl/features/daily_words/presentation/bloc/daily_words_bloc.dart';
import 'package:vowl/features/daily_words/presentation/pages/word_bank_screen.dart';
import 'package:vowl/features/daily_words/presentation/widgets/word_bank_filter_tabs.dart';
import 'package:vowl/features/daily_words/presentation/widgets/word_bank_header_controls.dart';
import 'package:vowl/features/daily_words/presentation/widgets/word_bank_word_tile.dart';

class _MockDailyWordsBloc extends MockBloc<DailyWordsEvent, DailyWordsState>
    implements DailyWordsBloc {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _MockDailyWordsService extends Mock implements DailyWordsService {}

class _MockTtsService extends Mock implements TtsService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockDailyWordsBloc mockBloc;
  late _MockAuthBloc mockAuthBloc;
  late _MockDailyWordsService mockService;

  const entry1 = WordProgress(
    wordId: 'w_1',
    word: 'Resilient',
    learnedDate: '2026-12-20',
    box: 1,
    reviewCount: 1,
  );
  const entry2 = WordProgress(
    wordId: 'w_2',
    word: 'Articulate',
    learnedDate: '2026-12-19',
    box: 3,
    reviewCount: 4,
  );

  setUpAll(() {
    registerFallbackValue(const WordBankLoadRequested());
  });

  setUp(() async {
    mockBloc = _MockDailyWordsBloc();
    mockAuthBloc = _MockAuthBloc();
    mockService = _MockDailyWordsService();

    when(() => mockAuthBloc.state).thenReturn(const AuthState.unauthenticated());
    when(() => mockService.todayWords).thenReturn(const [entry1]);
    when(() => mockService.wordsForReview).thenReturn(const [entry1]);
    when(() => mockBloc.state).thenReturn(
      const DailyWordsState(
        status: DailyWordsStatus.loaded,
        wordBankEntries: [entry1, entry2],
      ),
    );

    await di.sl.reset();
    di.sl.registerSingleton<LocaleService>(LocaleService());
    di.sl.registerSingleton<DailyWordsService>(mockService);
    di.sl.registerSingleton<TtsService>(_MockTtsService());
  });

  tearDown(() async {
    await di.sl.reset();
  });

  Widget buildApp({
    Size size = const Size(390, 844),
    ThemeData? theme,
    TextDirection direction = TextDirection.ltr,
    double textScale = 1.0,
  }) {
    final router = GoRouter(
      initialLocation: AppRouter.wordBankRoute,
      routes: [
        GoRoute(
          path: AppRouter.wordBankRoute,
          builder: (_, _) => const WordBankScreen(),
        ),
        GoRoute(
          path: AppRouter.homeRoute,
          builder: (_, _) => const Scaffold(body: Text('HOME_ROUTE')),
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

  group('WordBankScreen', () {
    testWidgets('renders 3-cell summary strip, 4-tab filter rail, and filters Mastered words cleanly', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.byType(WordBankHeaderControls), findsOneWidget);
      expect(find.byType(WordBankWordTile), findsNWidgets(2));
      expect(find.text('Due Now'), findsOneWidget);
      expect(find.text('Resilient'), findsOneWidget);
      expect(find.text('Articulate'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(WordBankFilterTab),
          matching: find.text('Mastered'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(WordBankWordTile), findsOneWidget);
      expect(find.text('Articulate'), findsOneWidget);
      expect(find.text('Resilient'), findsNothing);
    });

    testWidgets('survives 320x568 at 2.0x text scale, RTL, Dark and Midnight without overflow', (tester) async {
      await tester.pumpWidget(
        buildApp(
          size: const Size(320, 568),
          theme: AppTheme.darkTheme,
          direction: TextDirection.rtl,
          textScale: 2.0,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(buildApp(theme: AppTheme.midnightTheme));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
