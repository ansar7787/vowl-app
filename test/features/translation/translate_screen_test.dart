import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/ad_service.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/speech_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/translation/presentation/bloc/translation_bloc.dart';
import 'package:vowl/features/translation/presentation/pages/translate_screen.dart';
import 'package:vowl/features/translation/presentation/widgets/translate_io_cards.dart';
import 'package:vowl/features/translation/presentation/widgets/translate_language_pair_bar.dart';
import 'package:vowl/features/translation/presentation/widgets/translate_locked_banner.dart';

class _MockTranslationBloc extends MockBloc<TranslationEvent, TranslationState>
    implements TranslationBloc {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _MockTtsService extends Mock implements TtsService {}

class _MockSpeechService extends Mock implements SpeechService {}

class _MockAdService extends Mock implements AdService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockTranslationBloc mockTranslationBloc;
  late _MockAuthBloc mockAuthBloc;
  late _MockTtsService mockTts;
  late _MockSpeechService mockSpeech;

  setUpAll(() {
    registerFallbackValue(TranslationInitRequested());
    registerFallbackValue(const TranslationTextChanged(''));
  });

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    mockTranslationBloc = _MockTranslationBloc();
    mockAuthBloc = _MockAuthBloc();
    mockTts = _MockTtsService();
    mockSpeech = _MockSpeechService();

    when(() => mockTranslationBloc.state).thenReturn(
      const TranslationState(
        status: TranslationStatus.loaded,
        currentSourceLanguage: 'English',
        currentTargetLanguage: 'Spanish',
        downloadedLanguages: ['English', 'Spanish'],
        freeTranslationsRemaining: 3,
      ),
    );
    when(() => mockAuthBloc.state).thenReturn(const AuthState.unauthenticated());
    when(() => mockTts.stop()).thenAnswer((_) async {});
    when(() => mockSpeech.stop()).thenAnswer((_) async {});
    when(() => mockSpeech.cancel()).thenAnswer((_) async {});

    await di.sl.reset();
    di.sl.registerSingleton<LocaleService>(LocaleService());
    di.sl.registerSingleton<TtsService>(mockTts);
    di.sl.registerSingleton<SpeechService>(mockSpeech);
    di.sl.registerSingleton<AdService>(_MockAdService());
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
      initialLocation: AppRouter.translateRoute,
      routes: [
        GoRoute(
          path: AppRouter.translateRoute,
          builder: (_, _) => const TranslateScreen(),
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
        BlocProvider<TranslationBloc>.value(value: mockTranslationBloc),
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

  group('TranslateScreen', () {
    testWidgets('renders Clean-White Swiss Bento layout, quote pill, I/O cards, and exits without quit modal', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.byType(TranslateLanguagePairBar), findsOneWidget);
      expect(find.byType(TranslateIoCards), findsOneWidget);
      expect(find.text('Translate'), findsOneWidget);
      expect(find.text('3 free'), findsOneWidget);
      expect(find.text('English'), findsAtLeastNWidgets(1));
      expect(find.text('Spanish'), findsAtLeastNWidgets(1));

      await tester.enterText(find.byType(TextField), 'Hello world');
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();

      expect(find.text('QUIT TRANSLATION?'), findsNothing);
      expect(find.text('HOME_ROUTE'), findsOneWidget);
    });

    testWidgets('displays TranslateLockedBanner when quota limit reached & survives 320x568 2.0x RTL/Dark/Midnight', (tester) async {
      when(() => mockTranslationBloc.state).thenReturn(
        const TranslationState(
          status: TranslationStatus.loaded,
          currentSourceLanguage: 'English',
          currentTargetLanguage: 'Spanish',
          freeTranslationsRemaining: 0,
          isLimitReached: true,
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

      expect(find.byType(TranslateLockedBanner), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(buildApp(theme: AppTheme.midnightTheme));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
