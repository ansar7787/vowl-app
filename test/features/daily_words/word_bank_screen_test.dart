import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/presentation/widgets/glass_tile.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/daily_words/data/services/daily_words_service.dart';
import 'package:vowl/features/daily_words/domain/entities/word_progress.dart';
import 'package:vowl/features/daily_words/presentation/bloc/daily_words_bloc.dart';
import 'package:vowl/features/daily_words/presentation/pages/word_bank_screen.dart';
import 'package:vowl/features/daily_words/presentation/widgets/word_bank_shimmer.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockDailyWordsBloc extends MockBloc<DailyWordsEvent, DailyWordsState>
    implements DailyWordsBloc {}

class MockDailyWordsService extends Mock implements DailyWordsService {}

class MockHapticService extends Mock implements HapticService {}

class MockTtsService extends Mock implements TtsService {}

class MockLocaleService extends Mock implements LocaleService {}

class _FakeDailyWordsEvent extends Fake implements DailyWordsEvent {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthBloc mockAuthBloc;
  late MockDailyWordsBloc mockDailyWordsBloc;
  late MockDailyWordsService mockService;
  late MockHapticService mockHaptic;
  late MockTtsService mockTts;
  late MockLocaleService mockLocale;

  const user = UserEntity(id: 'u_wb', email: 'wb@vowl.app');
  const dueWord = WordProgress(
    wordId: 'dw_0101',
    word: 'aisle',
    learnedDate: '2026-12-18',
    box: 0,
    nextReviewDate: '2026-12-19',
  );
  const scheduledWord = WordProgress(
    wordId: 'dw_0102',
    word: 'cashier',
    learnedDate: '2026-12-19',
    box: 1,
    nextReviewDate: '2026-12-21',
  );
  const masteredWord = WordProgress(
    wordId: 'dw_0103',
    word: 'receipt',
    learnedDate: '2026-12-15',
    box: 3,
  );

  setUpAll(() {
    registerFallbackValue(_FakeDailyWordsEvent());
  });

  setUp(() {
    VowlMotion.lowAnimationModeOverride.value = true;
    mockAuthBloc = MockAuthBloc();
    mockDailyWordsBloc = MockDailyWordsBloc();
    mockService = MockDailyWordsService();
    mockHaptic = MockHapticService();
    mockTts = MockTtsService();
    mockLocale = MockLocaleService();

    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));
    when(
      () => mockLocale.tr(
        any(),
        fallback: any(named: 'fallback'),
        args: any(named: 'args'),
      ),
    ).thenAnswer((inv) {
      final fallback = inv.namedArguments[#fallback] as String?;
      final key = inv.positionalArguments.first as String;
      final args = inv.namedArguments[#args] as List<String>?;
      var out = fallback ?? key;
      if (args != null) {
        for (final arg in args) {
          out = out.replaceFirst('{}', arg);
        }
      }
      return out;
    });
    initLocaleServiceReference(mockLocale);

    when(() => mockAuthBloc.state).thenReturn(AuthState.authenticated(user));
    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.light()).thenAnswer((_) async {});
    when(() => mockTts.speak(any())).thenAnswer((_) async {});

    when(() => mockService.isWordLearnedToday(any())).thenReturn(false);
    when(() => mockService.wordsForReview).thenReturn(const [dueWord]);

    for (final unregister in [
      () {
        if (di.sl.isRegistered<DailyWordsService>()) {
          di.sl.unregister<DailyWordsService>();
        }
      },
      () {
        if (di.sl.isRegistered<HapticService>()) {
          di.sl.unregister<HapticService>();
        }
      },
      () {
        if (di.sl.isRegistered<TtsService>()) di.sl.unregister<TtsService>();
      },
    ]) {
      unregister();
    }
    di.sl.registerSingleton<DailyWordsService>(mockService);
    di.sl.registerSingleton<HapticService>(mockHaptic);
    di.sl.registerSingleton<TtsService>(mockTts);
  });

  tearDown(() {
    VowlMotion.lowAnimationModeOverride.value = false;
    if (di.sl.isRegistered<DailyWordsService>()) {
      di.sl.unregister<DailyWordsService>();
    }
    if (di.sl.isRegistered<HapticService>()) {
      di.sl.unregister<HapticService>();
    }
    if (di.sl.isRegistered<TtsService>()) di.sl.unregister<TtsService>();
  });

  Widget wrap({
    String? initialFilter,
    ThemeData? theme,
    Size size = const Size(375, 812),
    double textScale = 1.0,
  }) {
    final router = GoRouter(
      initialLocation: '/word-bank',
      routes: [
        GoRoute(
          path: '/word-bank',
          builder: (_, _) => WordBankScreen(initialFilter: initialFilter),
        ),
      ],
    );
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: mockAuthBloc),
        BlocProvider<DailyWordsBloc>.value(value: mockDailyWordsBloc),
      ],
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (_, _) => MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: MaterialApp.router(
            key: UniqueKey(),
            theme: theme ?? AppTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      ),
    );
  }

  void expectNoAppTextEllipsis(WidgetTester tester) {
    for (final element in tester.elementList(find.byType(Text))) {
      if (element.findAncestorWidgetOfExactType<InputDecorator>() != null) {
        continue;
      }
      final text = element.widget as Text;
      expect(text.overflow, isNot(TextOverflow.ellipsis), reason: text.data);
    }
  }

  testWidgets(
    'renders WordBankShimmerLoading on initial/loading state instead of CircularProgressIndicator',
    (tester) async {
      when(
        () => mockDailyWordsBloc.state,
      ).thenReturn(const DailyWordsState(status: DailyWordsStatus.loading));

      await tester.pumpWidget(wrap());
      await tester.pump();

      expect(find.byType(WordBankShimmerLoading), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    },
  );

  testWidgets(
    'prioritizes Due Now words first under filter=practice using Swiss Bento cards',
    (tester) async {
      when(() => mockDailyWordsBloc.state).thenReturn(
        const DailyWordsState(
          status: DailyWordsStatus.loaded,
          wordBankEntries: [scheduledWord, dueWord, masteredWord],
        ),
      );

      await tester.pumpWidget(
        wrap(
          initialFilter: 'practice',
          theme: AppTheme.darkTheme,
          size: const Size(375, 812),
          textScale: 1.0,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(MeshGradientBackground), findsNothing);
      expect(find.byType(GlassTile), findsNothing);
      expect(find.byType(VowlBentoCard), findsNWidgets(2));
      expect(find.text('DUE NOW'), findsOneWidget);
      expect(find.text('LEARNING'), findsOneWidget);
      expect(find.text('receipt'), findsNothing);

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, AppColors.canvasDark);
      expectNoAppTextEllipsis(tester);

      final dueY = tester.getTopLeft(find.text('aisle')).dy;
      final learningY = tester.getTopLeft(find.text('cashier')).dy;
      expect(dueY, lessThan(learningY));
    },
  );

  testWidgets(
    'renders WordBankScreen cleanly on 320x568 2.0x Midnight with zero overflow or ellipsis',
    (tester) async {
      when(() => mockDailyWordsBloc.state).thenReturn(
        const DailyWordsState(
          status: DailyWordsStatus.loaded,
          wordBankEntries: [dueWord, scheduledWord, masteredWord],
        ),
      );

      await tester.pumpWidget(
        wrap(
          initialFilter: 'all',
          theme: AppTheme.midnightTheme,
          size: const Size(320, 568),
          textScale: 2.0,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, AppColors.black);
      expectNoAppTextEllipsis(tester);
    },
  );

  testWidgets(
    'prioritizes Due Now first above Learning and Mastered in All tab',
    (tester) async {
      when(() => mockDailyWordsBloc.state).thenReturn(
        const DailyWordsState(
          status: DailyWordsStatus.loaded,
          wordBankEntries: [masteredWord, scheduledWord, dueWord],
        ),
      );

      await tester.pumpWidget(
        wrap(
          initialFilter: 'all',
          theme: AppTheme.lightTheme,
          size: const Size(375, 812),
          textScale: 1.0,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('DUE NOW'), findsOneWidget);
      expect(find.text('LEARNING'), findsOneWidget);
      expect(find.text('MASTERED'), findsOneWidget);

      final dueY = tester.getTopLeft(find.text('aisle')).dy;
      final learningY = tester.getTopLeft(find.text('cashier')).dy;
      final masteredY = tester.getTopLeft(find.text('receipt')).dy;
      expect(dueY, lessThan(learningY));
      expect(learningY, lessThan(masteredY));
    },
  );
}
