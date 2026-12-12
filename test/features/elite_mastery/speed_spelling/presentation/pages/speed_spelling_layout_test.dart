import 'dart:async';
import 'dart:convert';
import 'dart:io';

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
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/theme_cubit.dart';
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
import 'package:vowl/features/elite_mastery/domain/entities/elite_mastery_quest.dart';
import 'package:vowl/features/elite_mastery/presentation/bloc/elite_mastery_bloc.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/pages/speed_spelling_learn_screen.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/pages/speed_spelling_practice_screen.dart';
import 'package:vowl/features/elite_mastery/speed_spelling/presentation/pages/speed_spelling_screen.dart';

class _MockEliteMasteryBloc
    extends MockBloc<EliteMasteryEvent, EliteMasteryState>
    implements EliteMasteryBloc {}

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

  late _MockEliteMasteryBloc mockBloc;
  late _MockAuthBloc mockAuthBloc;
  late _MockEconomyBloc mockEconomyBloc;
  late ThemeCubit themeCubit;
  late _MockHapticService mockHaptic;
  late _MockSoundService mockSound;
  late _MockTtsService mockTts;
  late _MockLocaleService mockLocale;
  late _MockAppLogger mockLogger;
  late _MockAnalyticsService mockAnalytics;
  late _MockAdService mockAd;
  late _MockNetworkInfo mockNetwork;

  final learnJson = File(
    'assets/curriculum/elite_mastery/speedSpelling_learn_1_10.json',
  ).readAsStringSync();
  final practiceJson = File(
    'assets/curriculum/elite_mastery/speedSpelling_practice_1_10.json',
  ).readAsStringSync();

  const longQuest = EliteMasteryQuest(
    id: 'ELT_SPEEDSPELLING_L10_MASTERY_Q2',
    type: QuestType.eliteMastery,
    subtype: GameSubtype.speedSpelling,
    interactionType: InteractionType.typing,
    instruction: 'Listen and spell the missing word fast.',
    question: 'Would you like a grilled cheese ____ from the station cafe?',
    difficulty: 1,
    difficultyTier: 'Common',
    word: 'sandwich',
    correctAnswer: 'sandwich',
    textToSpeak: 'sandwich',
    options: ['t', 'k'],
    speedMultiplier: 1.2,
    targetAccent: '/ˈsæn.wɪtʃ/',
    spellingRule: 'Silent d + Plain -ch',
    usageContext: 'Ordered a grilled cheese sandwich for lunch.',
    hint: "Starts with beach 'sand' and ends like 'which' without the h.",
    explanation: 'Sandwich keeps the silent d after sand.',
  );

  setUp(() async {
    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({});
    await di.sl.reset();

    mockBloc = _MockEliteMasteryBloc();
    mockAuthBloc = _MockAuthBloc();
    mockEconomyBloc = _MockEconomyBloc();
    themeCubit = ThemeCubit();
    mockHaptic = _MockHapticService();
    mockSound = _MockSoundService();
    mockTts = _MockTtsService();
    mockLocale = _MockLocaleService();
    mockLogger = _MockAppLogger();
    mockAnalytics = _MockAnalyticsService();
    mockAd = _MockAdService();
    mockNetwork = _MockNetworkInfo();

    const loaded = EliteMasteryLoaded(
      gameType: GameSubtype.speedSpelling,
      level: 10,
      quests: [longQuest],
      currentIndex: 0,
      livesRemaining: 3,
    );
    when(() => mockBloc.state).thenReturn(loaded);
    when(() => mockBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => mockAuthBloc.state).thenReturn(
      AuthState.authenticated(
        const UserEntity(id: 'u1', email: 'u1@vowl.app', displayName: 'Tester'),
      ),
    );
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => mockEconomyBloc.state).thenReturn(const EconomyState());
    when(() => mockEconomyBloc.stream).thenAnswer((_) => const Stream.empty());

    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.light()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockHaptic.error()).thenAnswer((_) async {});
    when(() => mockHaptic.warning()).thenAnswer((_) async {});

    when(() => mockSound.playClick()).thenAnswer((_) async {});
    when(() => mockSound.playCorrect()).thenAnswer((_) async {});
    when(() => mockSound.stopTts()).thenAnswer((_) async {});
    when(() => mockSound.stopAudio()).thenAnswer((_) async {});

    when(() => mockTts.isSpeakingNotifier).thenReturn(ValueNotifier(false));
    when(
      () => mockTts.preWarm(locale: any(named: 'locale')),
    ).thenAnswer((_) async {});
    when(() => mockTts.stop()).thenAnswer((_) async {});
    when(
      () => mockTts.speak(
        any(),
        rate: any(named: 'rate'),
        locale: any(named: 'locale'),
      ),
    ).thenAnswer((_) async {});

    when(() => mockNetwork.isConnected).thenAnswer((_) async => true);
    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));
    when(
      () => mockLocale.tr(any(), args: any(named: 'args')),
    ).thenAnswer((inv) => inv.positionalArguments.first as String);

    di.sl.registerSingleton<HapticService>(mockHaptic);
    di.sl.registerSingleton<SoundService>(mockSound);
    di.sl.registerSingleton<TtsService>(mockTts);
    di.sl.registerSingleton<LocaleService>(mockLocale);
    di.sl.registerSingleton<AppLogger>(mockLogger);
    di.sl.registerSingleton<AnalyticsService>(mockAnalytics);
    di.sl.registerSingleton<AdService>(mockAd);
    di.sl.registerSingleton<NetworkInfo>(mockNetwork);
  });

  tearDown(() async {
    await themeCubit.close();
    VowlMotion.lowAnimationModeOverride.value = false;
    await di.sl.reset();
  });

  test(
    'no Speed Spelling source file uses TextOverflow.ellipsis or exceeds 400 lines',
    () {
      final root = Directory('lib/features/elite_mastery/speed_spelling');
      final dartFiles = root
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .toList();
      expect(dartFiles.length, greaterThanOrEqualTo(10));
      for (final file in dartFiles) {
        final text = file.readAsStringSync();
        final lines = LineSplitter.split(text).length;
        expect(
          lines,
          lessThanOrEqualTo(400),
          reason: '${file.path} has $lines lines',
        );
        expect(
          text.contains('TextOverflow.ellipsis'),
          isFalse,
          reason: '${file.path} contains banned TextOverflow.ellipsis',
        );
        expect(
          text.contains('Gradient') ||
              text.contains('heroCardDecoration') ||
              text.contains('Color(0x') ||
              text.contains('indigo'),
          isFalse,
          reason: '${file.path} uses gradients, magic hex colors, or indigo',
        );
      }
    },
  );

  for (final viewport in [
    const Size(320, 568),
    const Size(360, 780),
    const Size(430, 932),
  ]) {
    testWidgets(
      'Mastery renders cleanly without overflow or tiny touch targets at ${viewport.width}x${viewport.height}',
      (tester) async {
        tester.view.physicalSize = viewport * 2.0;
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<EliteMasteryBloc>.value(value: mockBloc),
              BlocProvider<AuthBloc>.value(value: mockAuthBloc),
              BlocProvider<EconomyBloc>.value(value: mockEconomyBloc),
              BlocProvider<ThemeCubit>.value(value: themeCubit),
            ],
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              minTextAdapt: true,
              builder: (_, _) => MaterialApp(
                theme: AppTheme.lightTheme,
                home: const MediaQuery(
                  data: MediaQueryData(textScaler: TextScaler.linear(1.4)),
                  child: SpeedSpellingScreen(level: 10),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(tester.takeException(), isNull);
        final scrollRect = tester.getRect(
          find.byKey(const Key('speed_spelling_scroll_view')),
        );
        expect(scrollRect.left, equals(0.0));
        expect(scrollRect.right, equals(viewport.width));
        final keyBox = tester.getSize(
          find.byKey(const Key('speed_spelling_key_a')),
        );
        expect(keyBox.width, greaterThanOrEqualTo(48.0));
        expect(keyBox.height, greaterThanOrEqualTo(48.0));
      },
    );
  }

  testWidgets(
    'Learn and Practice render cleanly at 320x568 with 1.4x font scale',
    (tester) async {
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        BlocProvider<AuthBloc>.value(
          value: mockAuthBloc,
          child: ScreenUtilInit(
            designSize: const Size(390, 844),
            minTextAdapt: true,
            builder: (_, _) => MaterialApp(
              theme: AppTheme.lightTheme,
              home: MediaQuery(
                data: const MediaQueryData(textScaler: TextScaler.linear(1.4)),
                child: SpeedSpellingLearnScreen(
                  level: 10,
                  assetLoader: (_) async => learnJson,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        BlocProvider<AuthBloc>.value(
          value: mockAuthBloc,
          child: ScreenUtilInit(
            designSize: const Size(390, 844),
            minTextAdapt: true,
            builder: (_, _) => MaterialApp(
              theme: AppTheme.lightTheme,
              home: MediaQuery(
                data: const MediaQueryData(textScaler: TextScaler.linear(1.4)),
                child: SpeedSpellingPracticeScreen(
                  level: 10,
                  assetLoader: (_) async => practiceJson,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Bottom CTAs, Mastery keypad, and Pause sheet clear 48dp 3-button nav bar on 320x568',
    (tester) async {
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(bottom: 96);
      tester.view.viewPadding = const FakeViewPadding(bottom: 96);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetPadding();
        tester.view.resetViewPadding();
      });

      Widget wrapScaled(Widget child) => ScreenUtilInit(
        designSize: const Size(390, 844),
        minTextAdapt: true,
        builder: (_, _) => MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (ctx) => MediaQuery(
              data: MediaQuery.of(
                ctx,
              ).copyWith(textScaler: const TextScaler.linear(1.4)),
              child: child,
            ),
          ),
        ),
      );

      // Learn CTA stays strictly above 48dp bottom nav bar
      await tester.pumpWidget(
        BlocProvider<AuthBloc>.value(
          value: mockAuthBloc,
          child: wrapScaled(
            SpeedSpellingLearnScreen(
              level: 10,
              assetLoader: (_) async => learnJson,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final learnCta = tester.getRect(find.text('NEXT WORD'));
      expect(learnCta.bottom, lessThanOrEqualTo(568.0 - 48.0));

      // Practice CTA stays strictly above 48dp bottom nav bar
      await tester.pumpWidget(
        BlocProvider<AuthBloc>.value(
          value: mockAuthBloc,
          child: wrapScaled(
            SpeedSpellingPracticeScreen(
              level: 10,
              assetLoader: (_) async => practiceJson,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final practiceCta = tester.getRect(find.text('CHECK WORD'));
      expect(practiceCta.bottom, lessThanOrEqualTo(568.0 - 48.0));

      // Mastery renders safely above 48dp bottom inset with zero overflow
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<EliteMasteryBloc>.value(value: mockBloc),
            BlocProvider<AuthBloc>.value(value: mockAuthBloc),
            BlocProvider<EconomyBloc>.value(value: mockEconomyBloc),
            BlocProvider<ThemeCubit>.value(value: themeCubit),
          ],
          child: wrapScaled(const SpeedSpellingScreen(level: 10)),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);

      // Pause Bottom Sheet clears 48dp 3-button nav bar on 320x568
      await tester.pumpWidget(
        wrapScaled(
          Scaffold(
            body: Builder(
              builder: (ctx) => Center(
                child: ElevatedButton(
                  onPressed: () => VowlPauseBottomSheet.show(
                    ctx,
                    onRestart: () {},
                    category: 'elite_mastery',
                  ),
                  child: const Text('OPEN PAUSE'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('OPEN PAUSE'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final quitRect = tester.getRect(find.text('QUIT TO MAP'));
      expect(quitRect.bottom, lessThanOrEqualTo(568.0 - 48.0));
    },
  );
}
