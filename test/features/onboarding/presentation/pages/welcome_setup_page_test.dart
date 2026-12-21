import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/glass_tile.dart';
import 'package:vowl/core/presentation/widgets/vowl_brand_badge.dart';
import 'package:vowl/core/presentation/widgets/vowl_mascot.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/feature_badge_service.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/core/utils/voice_discovery_service.dart';
import 'package:vowl/core/utils/welcome_setup_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/onboarding/presentation/pages/welcome_setup_page.dart';
import 'package:vowl/features/settings/presentation/widgets/tts_voice_selection_bottom_sheet.dart';

class MockHapticService extends Mock implements HapticService {}

class MockTtsService extends Mock implements TtsService {}

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockHapticService mockHaptic;
  late MockTtsService mockTtsService;
  late MockAuthBloc mockAuthBloc;

  setUpAll(() async {
    registerFallbackValue(TtsVoicePreset.clearGuide);
    final loader = FontLoader('Outfit');
    const paths = [
      'assets/fonts/Outfit-Regular.ttf',
      'assets/fonts/Outfit-Medium.ttf',
      'assets/fonts/Outfit-SemiBold.ttf',
      'assets/fonts/Outfit-Bold.ttf',
      'assets/fonts/Outfit-ExtraBold.ttf',
    ];
    for (final path in paths) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  });

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (
          call,
        ) async {
          if (call.method == 'getVoices') {
            return <Map<String, String>>[];
          }
          return 1;
        });

    VowlMotion.lowAnimationModeOverride.value = true;
    SharedPreferences.setMockInitialValues({});
    TtsVoiceHelper.invalidatePresetCache();
    TtsVoiceHelper.invalidateVoiceStudioCache();
    await FeatureBadgeService.resetAll();
    await VoiceDiscoveryService.reset();
    await WelcomeSetupService.resetSetup();
    await PreAuthOnboardingCache.clear();

    mockHaptic = MockHapticService();
    mockTtsService = MockTtsService();
    mockAuthBloc = MockAuthBloc();

    when(() => mockHaptic.light()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockTtsService.engineStatus).thenReturn(TtsEngineStatus.ready);
    when(() => mockTtsService.isSpeaking).thenReturn(false);
    when(
      () => mockTtsService.isSpeakingNotifier,
    ).thenReturn(ValueNotifier<bool>(false));
    when(
      () => mockTtsService.previewPreset(
        any(),
        onStart: any(named: 'onStart'),
        onDone: any(named: 'onDone'),
        onError: any(named: 'onError'),
      ),
    ).thenAnswer((_) async {});
    when(() => mockTtsService.stop()).thenAnswer((_) async {});
    when(() => mockTtsService.reloadVoice()).thenAnswer((_) async {});
    when(
      () => mockTtsService.preWarm(preset: any(named: 'preset')),
    ).thenAnswer((_) async {});

    when(() => mockAuthBloc.state).thenReturn(
      AuthState.authenticated(
        const UserEntity(id: 'u1', email: 'aria@vowl.app', displayName: 'Aria'),
      ),
    );

    if (di.sl.isRegistered<HapticService>()) {
      di.sl.unregister<HapticService>();
    }
    if (di.sl.isRegistered<TtsService>()) {
      di.sl.unregister<TtsService>();
    }
    if (di.sl.isRegistered<AppLogger>()) {
      di.sl.unregister<AppLogger>();
    }
    di.sl.registerSingleton<HapticService>(mockHaptic);
    di.sl.registerSingleton<TtsService>(mockTtsService);
    di.sl.registerLazySingleton<AppLogger>(() => const DebugAppLogger());
  });

  tearDown(() async {
    VowlMotion.lowAnimationModeOverride.value = false;
    TtsVoiceHelper.invalidatePresetCache();
    TtsVoiceHelper.invalidateVoiceStudioCache();
    await FeatureBadgeService.resetAll();
    await VoiceDiscoveryService.reset();
    await PreAuthOnboardingCache.clear();
    if (di.sl.isRegistered<HapticService>()) {
      di.sl.unregister<HapticService>();
    }
    if (di.sl.isRegistered<TtsService>()) {
      di.sl.unregister<TtsService>();
    }
    if (di.sl.isRegistered<AppLogger>()) {
      di.sl.unregister<AppLogger>();
    }
  });

  Widget buildHarness({
    Size size = const Size(390, 844),
    double textScale = 1.0,
    bool isReturningUser = false,
    ThemeData? theme,
  }) {
    final router = GoRouter(
      initialLocation: AppRouter.welcomeSetupRoute,
      routes: [
        GoRoute(
          path: AppRouter.welcomeSetupRoute,
          builder: (context, state) => WelcomeSetupPage(
            userName: 'Aria',
            isReturningUser: isReturningUser,
          ),
        ),
        GoRoute(
          path: AppRouter.eggChallengeRoute,
          builder: (context, state) => Scaffold(
            body: Text('EGG_CHALLENGE_${state.uri.queryParameters['name']}'),
          ),
        ),
        GoRoute(
          path: AppRouter.hatchingRoute,
          builder: (context, state) => Scaffold(
            body: Text('HATCHING_${state.uri.queryParameters['name']}'),
          ),
        ),
        GoRoute(
          path: AppRouter.homeRoute,
          builder: (context, state) => const Scaffold(
            body: Text('HOME_SCREEN'),
          ),
        ),
      ],
    );

    return ScreenUtilInit(
      designSize: size,
      builder: (context, _) => BlocProvider<AuthBloc>.value(
        value: mockAuthBloc,
        child: MediaQuery(
          data: MediaQueryData(
            size: size,
            disableAnimations: true,
            textScaler: TextScaler.linear(textScale),
          ),
          child: MaterialApp.router(theme: theme, routerConfig: router),
        ),
      ),
    );
  }

  group('WelcomeSetupPage', () {
    testWidgets(
      'renders all 3 cards, modern chevrons, All Free voice badge, and zero ellipses',
      (tester) async {
        tester.view.physicalSize = const Size(390 * 2, 844 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();
        // Reset mock interactions triggered by unmounting the prior test widget.
        clearInteractions(mockTtsService);

        expect(find.byType(VowlMascot), findsNothing);
        expect(find.byType(VowlBrandBadge), findsOneWidget);
        expect(find.text('Vowl'), findsOneWidget);
        final subtitleFinder = find.text(
          'Choose your languages and learning voice.',
        );
        expect(subtitleFinder, findsOneWidget);
        expect(
          tester.widget<Text>(subtitleFinder).textAlign,
          TextAlign.center,
        );

        expect(WelcomeSetupService.isPendingCached, isTrue);
        expect(WelcomeSetupService.isCompletedCached, isFalse);

        expect(find.text('App Language'), findsOneWidget);
        expect(find.text('Text & Voice Translation'), findsOneWidget);
        expect(find.text('58 Languages'), findsOneWidget);
        expect(find.textContaining('58'), findsOneWidget);
        expect(find.text('Tap to choose'), findsOneWidget);
        expect(find.text('Pronunciation Voice'), findsOneWidget);
        expect(find.text('All Free'), findsOneWidget);
        expect(find.text('Clear Guide'), findsOneWidget);
        expect(find.text('Test'), findsOneWidget);
        expect(find.text('Continue'), findsOneWidget);
        expect(
          find.byIcon(Icons.person_outline_rounded),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.auto_awesome_rounded), findsNothing);
        expect(
          find.textContaining('Already have an account?'),
          findsNothing,
        );
        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(scaffold.resizeToAvoidBottomInset, isFalse);
        expect(
          find.text('You can change any of these in Settings anytime'),
          findsOneWidget,
        );

        // Old pen icon replaced by modern chevron icons across all 3 cards
        expect(find.byIcon(Icons.edit_rounded), findsNothing);
        expect(find.byIcon(Icons.chevron_right_rounded), findsNWidgets(3));

        // All 3 preference cards share uniform width and height
        final cards = find.byType(GlassTile);
        expect(cards, findsNWidgets(3));
        final card1Size = tester.getSize(cards.at(0));
        final card2Size = tester.getSize(cards.at(1));
        final card3Size = tester.getSize(cards.at(2));
        expect((card1Size.width - card2Size.width).abs(), lessThan(0.5));
        expect((card1Size.width - card3Size.width).abs(), lessThan(0.5));
        expect((card1Size.height - card2Size.height).abs(), lessThan(0.5));
        expect((card1Size.height - card3Size.height).abs(), lessThan(0.5));

        // Both Card 2 and Card 3 pills share compact identical height
        final pill2Container = find
            .ancestor(
              of: find.text('58 Languages'),
              matching: find.byType(Container),
            )
            .first;
        final pill3Container = find
            .ancestor(
              of: find.text('All Free'),
              matching: find.byType(Container),
            )
            .first;
        expect(
          (tester.getSize(pill2Container).height -
                  tester.getSize(pill3Container).height)
              .abs(),
          lessThan(0.5),
        );

        // Tight vertical grouping between label and value inside each card
        final appGap =
            tester.getTopLeft(find.textContaining('English').first).dy -
            tester.getBottomLeft(find.text('App Language')).dy;
        final transGap =
            tester.getTopLeft(find.text('Tap to choose')).dy -
            tester.getBottomLeft(find.text('Text & Voice Translation')).dy;
        final voiceGap =
            tester.getTopLeft(find.text('Clear Guide')).dy -
            tester.getBottomLeft(find.text('Pronunciation Voice')).dy;
        expect(appGap, lessThan(8.0));
        expect(transGap, lessThan(8.0));
        expect(voiceGap, lessThan(8.0));

        // Badges & Test pill sit on the same row as their respective titles/values
        expect(
          (tester.getCenter(find.text('Text & Voice Translation')).dy -
                  tester.getCenter(find.text('58 Languages')).dy)
              .abs(),
          lessThan(4.0),
        );
        expect(
          (tester.getCenter(find.text('Pronunciation Voice')).dy -
                  tester.getCenter(find.text('All Free')).dy)
              .abs(),
          lessThan(4.0),
        );
        expect(
          (tester.getCenter(find.text('Clear Guide')).dy -
                  tester.getCenter(find.text('Test')).dy)
              .abs(),
          lessThan(4.0),
        );

        // Zero TextOverflow.ellipsis and zero maxLines truncation on Vowl UI copy/cards
        for (final element in find.byType(Text).evaluate()) {
          final hasInputDecorator =
              find
                  .ancestor(
                    of: find.byWidget(element.widget),
                    matching: find.byType(InputDecorator),
                  )
                  .evaluate()
                  .isNotEmpty;
          if (hasInputDecorator) continue;
          final textWidget = element.widget as Text;
          expect(textWidget.overflow, isNot(TextOverflow.ellipsis));
          expect(textWidget.maxLines, isNull);
        }

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'inline voice Test button previews audio, keeps exact same size when Playing, and stops cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(390 * 2, 844 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);

        VoidCallback? capturedOnDone;
        when(
          () => mockTtsService.previewPreset(
            any(),
            onStart: any(named: 'onStart'),
            onDone: any(named: 'onDone'),
            onError: any(named: 'onError'),
          ),
        ).thenAnswer((invocation) async {
          capturedOnDone =
              invocation.namedArguments[#onDone] as VoidCallback?;
        });

        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();
        // Reset mock interactions triggered by unmounting the prior test widget.
        clearInteractions(mockTtsService);

        final testPillFinder = find.ancestor(
          of: find.text('Test'),
          matching: find.byType(Container),
        );
        final testPillSize = tester.getSize(testPillFinder.first);

        await tester.tap(find.text('Test'));
        await tester.pumpAndSettle();

        verify(
          () => mockTtsService.previewPreset(
            TtsVoicePreset.clearGuide,
            onDone: any(named: 'onDone'),
            onError: any(named: 'onError'),
          ),
        ).called(1);
        expect(find.text('Playing'), findsOneWidget);

        final playingPillFinder = find.ancestor(
          of: find.text('Playing'),
          matching: find.byType(Container),
        );
        final playingPillSize = tester.getSize(playingPillFinder.first);
        expect(
          (testPillSize.width - playingPillSize.width).abs(),
          lessThan(0.5),
        );
        expect(
          (testPillSize.height - playingPillSize.height).abs(),
          lessThan(0.5),
        );

        // Completing playback restores Test state
        capturedOnDone?.call();
        await tester.pumpAndSettle();
        expect(find.text('Test'), findsOneWidget);

        // Wait past debounce and test manual Stop tap
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.text('Test'));
        await tester.pumpAndSettle();
        expect(find.text('Playing'), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.text('Playing'));
        await tester.pumpAndSettle();

        verify(() => mockTtsService.stop()).called(1);
        expect(find.text('Test'), findsOneWidget);
      },
    );

    testWidgets(
      'tapping Pronunciation Voice card opens free voice picker and updates selection',
      (tester) async {
        tester.view.physicalSize = const Size(390 * 2, 844 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();
        // Reset mock interactions triggered by unmounting the prior test widget.
        clearInteractions(mockTtsService);

        await tester.tap(find.text('Clear Guide'));
        await tester.pumpAndSettle();

        expect(find.byType(TtsVoiceSelectionBottomSheet), findsOneWidget);
        expect(find.text('Friendly Teacher'), findsOneWidget);
        expect(find.text('British Accent'), findsOneWidget);
        expect(find.text('Australian Accent'), findsOneWidget);
        expect(find.text('Indian English'), findsOneWidget);
        expect(find.text('Device Default'), findsOneWidget);
        // Only the 2 Pro Voice Studio speed controls are locked; all 6 voices are free
        expect(find.byIcon(LucideIcons.lock), findsNWidgets(2));

        await tester.ensureVisible(find.text('British Accent'));
        await tester.tap(find.text('British Accent'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Done'));
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();

        expect(find.byType(TtsVoiceSelectionBottomSheet), findsNothing);
        expect(find.text('British Accent'), findsOneWidget);
        expect(
          FeatureBadgeService.isNewCached(FeatureBadgeService.voicePreset),
          isFalse,
        );
        expect(VoiceDiscoveryService.hasSeenCached, isTrue);

        // Testing voice now previews newly selected preset
        await tester.tap(find.text('Test'));
        await tester.pumpAndSettle();
        verify(
          () => mockTtsService.previewPreset(
            TtsVoicePreset.britishAccent,
            onDone: any(named: 'onDone'),
            onError: any(named: 'onError'),
          ),
        ).called(1);
      },
    );

    testWidgets(
      'keeps uniform 3-card geometry with Indian English and badges on 360x640 phone',
      (tester) async {
        await TtsVoiceHelper.savePreset(TtsVoicePreset.indianEnglish);
        tester.view.physicalSize = const Size(360 * 2, 640 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(buildHarness(size: const Size(360, 640)));
        await tester.pumpAndSettle();

        expect(find.text('Indian English'), findsOneWidget);
        expect(find.text('58 Languages'), findsOneWidget);
        expect(find.text('All Free'), findsOneWidget);
        expect(
          (tester.getCenter(find.text('Text & Voice Translation')).dy -
                  tester.getCenter(find.text('58 Languages')).dy)
              .abs(),
          lessThan(4.0),
        );
        expect(
          (tester.getCenter(find.text('Indian English')).dy -
                  tester.getCenter(find.text('Test')).dy)
              .abs(),
          lessThan(4.0),
        );

        final cards = find.byType(GlassTile);
        final card1Size = tester.getSize(cards.at(0));
        final card2Size = tester.getSize(cards.at(1));
        final card3Size = tester.getSize(cards.at(2));
        expect((card1Size.height - card2Size.height).abs(), lessThan(0.5));
        expect((card1Size.height - card3Size.height).abs(), lessThan(0.5));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'renders cleanly on compact 320x568 phone with enlarged text scale without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320 * 2, 568 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          buildHarness(size: const Size(320, 568), textScale: 1.25),
        );
        await tester.pumpAndSettle();

        expect(find.text('Pronunciation Voice'), findsOneWidget);
        expect(find.text('All Free'), findsOneWidget);
        expect(find.text('Continue'), findsOneWidget);
        expect(
          find.byIcon(Icons.person_outline_rounded),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.auto_awesome_rounded), findsNothing);
        expect(
          find.textContaining('Already have an account?'),
          findsNothing,
        );
        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(scaffold.resizeToAvoidBottomInset, isFalse);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'wraps voice Test action cleanly on 320x568 at 2.0x accessibility text scale',
      (tester) async {
        tester.view.physicalSize = const Size(320 * 2, 568 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          buildHarness(size: const Size(320, 568), textScale: 2.0),
        );
        await tester.pumpAndSettle();

        expect(find.text('Pronunciation Voice'), findsOneWidget);
        expect(find.text('All Free'), findsOneWidget);
        expect(find.text('Test'), findsOneWidget);
        expect(find.text('Continue'), findsOneWidget);
        expect(
          find.byIcon(Icons.person_outline_rounded),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.auto_awesome_rounded), findsNothing);
        expect(
          find.textContaining('Already have an account?'),
          findsNothing,
        );
        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(scaffold.resizeToAvoidBottomInset, isFalse);
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(find.text('Test'));
        await tester.tap(find.text('Test'));
        await tester.pumpAndSettle();
        expect(find.text('Playing'), findsOneWidget);
        expect(find.byType(TtsVoiceSelectionBottomSheet), findsNothing);
      },
    );

    testWidgets(
      'tapping Wake Up Your Egg stops active audio, marks setup completed, and routes to egg challenge',
      (tester) async {
        tester.view.physicalSize = const Size(390 * 2, 844 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();
        // Reset mock interactions triggered by unmounting the prior test widget.
        clearInteractions(mockTtsService);

        await tester.tap(find.text('Test'));
        await tester.pumpAndSettle();
        expect(find.text('Playing'), findsOneWidget);

        await tester.ensureVisible(find.text('Continue'));
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        verify(
          () => mockTtsService.stop(),
        ).called(greaterThanOrEqualTo(1));
        expect(WelcomeSetupService.isCompletedCached, isTrue);
        expect(WelcomeSetupService.isPendingCached, isFalse);
        expect(find.text('EGG_CHALLENGE_Aria'), findsOneWidget);
      },
    );

    testWidgets(
      'nickname field keeps hint visible on focus, dismisses on outside tap, and never jumps on keyboard open',
      (tester) async {
        tester.view.physicalSize = const Size(390 * 2, 844 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetViewInsets);

        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();

        final fieldFinder = find.byType(TextField);
        final focusNode = tester.widget<TextField>(fieldFinder).focusNode!;
        final initialFieldTop = tester.getTopLeft(fieldFinder).dy;
        final initialHeaderTop = tester.getTopLeft(find.text('1 of 3')).dy;

        // Hint is visible before tap AND remains visible when focused until typing.
        expect(find.text('Your nickname (optional)'), findsOneWidget);

        await tester.tap(fieldFinder);
        tester.view.viewInsets = const FakeViewPadding(bottom: 600);
        await tester.pumpAndSettle();
        expect(focusNode.hasFocus, isTrue);
        expect(find.text('Your nickname (optional)'), findsOneWidget);
        expect(tester.getTopLeft(fieldFinder).dy, initialFieldTop);
        expect(tester.getTopLeft(find.text('1 of 3')).dy, initialHeaderTop);

        // Typing removes the hint text cleanly.
        await tester.enterText(fieldFinder, 'Alex');
        await tester.pump();
        final hintWidget = tester.widget<Text>(
          find.text('Your nickname (optional)'),
        );
        final hintEditable = tester.widget<EditableText>(
          find.byType(EditableText),
        );
        expect(hintEditable.controller.text, 'Alex');
        expect(hintWidget.data, 'Your nickname (optional)');

        // Tap outside on the header title to dismiss the keyboard cleanly.
        await tester.tap(find.text('Vowl'));
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        expect(focusNode.hasFocus, isFalse);

        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(scaffold.resizeToAvoidBottomInset, isFalse);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'returning legacy user skips hatching on Start Learning and syncs setup completion to AuthBloc',
      (tester) async {
        tester.view.physicalSize = const Size(390 * 2, 844 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);

        await TtsVoiceHelper.savePreset(TtsVoicePreset.indianEnglish);
        if (di.sl.isRegistered<AuthBloc>()) {
          await di.sl.unregister<AuthBloc>();
        }
        di.sl.registerSingleton<AuthBloc>(mockAuthBloc);
        addTearDown(() async {
          if (di.sl.isRegistered<AuthBloc>()) {
            await di.sl.unregister<AuthBloc>();
          }
        });

        await tester.pumpWidget(buildHarness(isReturningUser: true));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Start Learning!'));
        await tester.tap(find.text('Start Learning!'));
        await tester.pumpAndSettle();

        expect(WelcomeSetupService.isCompletedCached, isTrue);
        expect(find.text('HOME_SCREEN'), findsOneWidget);
        expect(find.text('HATCHING_Aria'), findsNothing);
        verify(
          () => mockAuthBloc.add(
            const AuthUpdateUserPreferencesRequested(
              ttsVoicePreset: 'indian_english',
              hasCompletedWelcomeSetup: true,
            ),
          ),
        ).called(1);
      },
    );

    testWidgets(
      'renders VowlBrandBadge and Indigo Vowl accent cleanly in Light, Dark, and Midnight modes',
      (tester) async {
        tester.view.physicalSize = const Size(390 * 2, 844 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);

        Future<void> verifyTheme({
          required ThemeData theme,
          required Color expectedBadgeBg,
          required Color expectedTitleColor,
          required Color expectedBrandColor,
        }) async {
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(buildHarness(theme: theme));
          await tester.pumpAndSettle();

          expect(find.byType(VowlMascot), findsNothing);
          expect(find.byType(VowlBrandBadge), findsOneWidget);

          final badgeContainer = tester.widget<Container>(
            find
                .descendant(
                  of: find.byType(VowlBrandBadge),
                  matching: find.byType(Container),
                )
                .first,
          );
          final badgeDecoration = badgeContainer.decoration! as BoxDecoration;
          expect(badgeDecoration.color, expectedBadgeBg);

          final logoImage = tester.widget<Image>(
            find.descendant(
              of: find.byType(VowlBrandBadge),
              matching: find.byType(Image),
            ),
          );
          final logoProvider = logoImage.image is ResizeImage
              ? (logoImage.image as ResizeImage).imageProvider
              : logoImage.image;
          expect(
            (logoProvider as AssetImage).assetName,
            'assets/images/vowl_logo.webp',
          );

          final brandWordmark = tester.widget<Text>(find.text('Vowl'));
          expect(brandWordmark.style!.color, expectedBrandColor);
          final subtitleWidget = tester.widget<Text>(
            find.text('Choose your languages and learning voice.'),
          );
          expect(subtitleWidget.style!.color, expectedTitleColor);
          expect(tester.takeException(), isNull);
        }

        await verifyTheme(
          theme: AppTheme.lightTheme,
          expectedBadgeBg: AppColors.indigo50,
          expectedTitleColor: AppColors.slate600,
          expectedBrandColor: AppColors.indigo500,
        );
        await verifyTheme(
          theme: AppTheme.darkTheme,
          expectedBadgeBg: AppColors.indigo950.withValues(alpha: 0.75),
          expectedTitleColor: Colors.white.withValues(alpha: 0.72),
          expectedBrandColor: AppColors.indigo400,
        );
        await verifyTheme(
          theme: AppTheme.midnightTheme,
          expectedBadgeBg: AppColors.midnightSurface,
          expectedTitleColor: Colors.white.withValues(alpha: 0.72),
          expectedBrandColor: AppColors.indigo400,
        );
      },
    );
  });
}
