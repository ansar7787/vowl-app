import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/buddy_rename_dialog.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/onboarding/domain/placement_engine.dart';
import 'package:vowl/features/onboarding/presentation/pages/hatching_page.dart';
import 'package:vowl/features/onboarding/presentation/widgets/pre_home_step_header.dart';
import 'package:vowl/features/onboarding/presentation/widgets/progressive_egg_widget.dart';

class MockHapticService extends Mock implements HapticService {}

class MockTtsService extends Mock implements TtsService {}

class MockLocaleService extends Mock implements LocaleService {}

class MockAuthBloc extends Mock implements AuthBloc {}

class MockSoundService extends Mock implements SoundService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockHapticService mockHaptic;
  late MockTtsService mockTts;
  late MockLocaleService mockLocale;
  late MockAuthBloc mockAuthBloc;
  late MockSoundService mockSound;

  const testUser = UserEntity(
    id: 'user_aria',
    email: 'aria@vowl.app',
    displayName: 'Aria',
  );

  setUpAll(() {
    registerFallbackValue(const Locale('en'));
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    TtsVoiceHelper.invalidatePresetCache();
    TtsVoiceHelper.invalidateVoiceStudioCache();
    await PreAuthOnboardingCache.clear();
    mockHaptic = MockHapticService();
    mockTts = MockTtsService();
    mockLocale = MockLocaleService();
    mockAuthBloc = MockAuthBloc();
    mockSound = MockSoundService();

    // Default mock behaviors
    when(() => mockHaptic.selection()).thenAnswer((_) async {});
    when(() => mockHaptic.success()).thenAnswer((_) async {});
    when(() => mockHaptic.rhythmicTick()).thenAnswer((_) async {});
    when(() => mockHaptic.heavy()).thenAnswer((_) async {});
    when(() => mockSound.playEggHatchBuildup()).thenAnswer((_) async {});
    when(() => mockSound.playEggHatchBurst()).thenAnswer((_) async {});
    when(() => mockSound.precacheEggSounds()).thenAnswer((_) async {});
    when(() => mockSound.stopAudio()).thenAnswer((_) async {});
    when(
      () => mockTts.speak(
        any(),
        rate: any(named: 'rate'),
        locale: any(named: 'locale'),
        pauseMarkers: any(named: 'pauseMarkers'),
        forcedPreset: any(named: 'forcedPreset'),
      ),
    ).thenAnswer((_) async {});
    when(() => mockTts.stop()).thenAnswer((_) async {});
    when(
      () => mockTts.isSpeakingNotifier,
    ).thenReturn(ValueNotifier<bool>(false));
    when(() => mockTts.isSpeaking).thenReturn(false);
    when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));
    when(
      () => mockLocale.tr(
        any(),
        args: any(named: 'args'),
        fallback: any(named: 'fallback'),
      ),
    ).thenAnswer((invocation) {
      final fallback = invocation.namedArguments[#fallback] as String?;
      final args = invocation.namedArguments[#args] as List<String>? ?? [];
      var res = fallback ?? invocation.positionalArguments[0] as String;
      for (var i = 0; i < args.length; i++) {
        res = res.replaceAll('{$i}', args[i]);
      }
      return res;
    });

    when(
      () => mockAuthBloc.state,
    ).thenReturn(AuthState.authenticated(testUser));
    when(() => mockAuthBloc.stream).thenAnswer((_) => const Stream.empty());

    // Register into di.sl
    if (di.sl.isRegistered<HapticService>()) {
      di.sl.unregister<HapticService>();
    }
    di.sl.registerLazySingleton<HapticService>(() => mockHaptic);

    if (di.sl.isRegistered<TtsService>()) {
      di.sl.unregister<TtsService>();
    }
    di.sl.registerLazySingleton<TtsService>(() => mockTts);

    if (di.sl.isRegistered<LocaleService>()) {
      di.sl.unregister<LocaleService>();
    }
    di.sl.registerLazySingleton<LocaleService>(() => mockLocale);

    if (di.sl.isRegistered<SoundService>()) {
      di.sl.unregister<SoundService>();
    }
    di.sl.registerLazySingleton<SoundService>(() => mockSound);

    initLocaleServiceReference(mockLocale);
  });

  tearDown(() async {
    TtsVoiceHelper.invalidatePresetCache();
    TtsVoiceHelper.invalidateVoiceStudioCache();
    await PreAuthOnboardingCache.clear();
    if (di.sl.isRegistered<HapticService>()) di.sl.unregister<HapticService>();
    if (di.sl.isRegistered<TtsService>()) di.sl.unregister<TtsService>();
    if (di.sl.isRegistered<LocaleService>()) di.sl.unregister<LocaleService>();
    if (di.sl.isRegistered<SoundService>()) di.sl.unregister<SoundService>();
  });

  Widget buildHatchingHarness({
    String userName = 'Aria',
    ThemeMode themeMode = ThemeMode.light,
    Size viewport = const Size(390, 844),
  }) {
    final router = GoRouter(
      initialLocation: '/hatching',
      routes: [
        GoRoute(
          path: '/hatching',
          builder: (context, state) => HatchingPage(userName: userName),
        ),
        GoRoute(
          path: '/home',
          builder: (context, state) =>
              const Scaffold(body: Center(child: Text('HOME_SCREEN_REACHED'))),
        ),
        GoRoute(
          path: AppRouter.signupRoute,
          builder: (context, state) =>
              const Scaffold(body: Center(child: Text('SIGNUP_SCREEN_REACHED'))),
        ),
      ],
    );

    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) => BlocProvider<AuthBloc>.value(
        value: mockAuthBloc,
        child: MaterialApp.router(
          routerConfig: router,
          themeMode: themeMode,
          theme: ThemeData.light(),
          darkTheme: ThemeData.dark(),
        ),
      ),
    );
  }

  // =========================================================================
  // GROUP 1: Initial Rendering & Stage 0 (Egg Display)
  // =========================================================================
  group('Group 1: Initial Rendering & Stage 0 (Egg Display)', () {
    testWidgets('renders MeshGradientBackground and stylized egg container', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildHatchingHarness());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(MeshGradientBackground), findsOneWidget);
      expect(find.byType(ProgressiveEggWidget), findsOneWidget);
      final eggWidget = tester.widget<ProgressiveEggWidget>(
        find.byType(ProgressiveEggWidget),
      );
      expect(eggWidget.crackStage, 3);
      expect(eggWidget.isShaking, isFalse);
      expect(eggWidget.dramaticHatch, isTrue);
      expect(find.text('Egg cracked! Tap to hatch your buddy!'), findsOneWidget);
      expect(
        tester.getTopLeft(find.byType(PreHomeStepHeader)).dy,
        lessThan(80.0),
      );

      // Verify Semantics for initial egg state
      final semanticsFinder = find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label == 'An egg is hatching',
      );
      expect(semanticsFinder, findsOneWidget);

      // Start learning button and tier spoiler should NOT appear in stage 0
      expect(find.text('Mystery Buddy Inside'), findsOneWidget);
      expect(find.text('Beginner Level'), findsNothing);
      expect(find.text('Beginner Match'), findsNothing);
      expect(find.text('Start Learning!'), findsNothing);
      expect(find.byType(BuddyAvatar), findsNothing);
    });
  });

  // =========================================================================
  // GROUP 2: Egg Tapping & Cracking State (Stage 0 -> Stage 1)
  // =========================================================================
  group('Group 2: Egg Tapping & Cracking State (Stage 0 -> Stage 1)', () {
    testWidgets(
      'tapping egg triggers selection haptic and transitions to cracking stage',
      (tester) async {
        tester.view.physicalSize = const Size(390 * 3, 844 * 3);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(buildHatchingHarness());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // Tap on the egg
        await tester.tap(find.byType(ProgressiveEggWidget));
        await tester.pump();

        // Selection haptic should fire immediately
        verify(() => mockHaptic.selection()).called(1);

        // Text updates to cracking message
        expect(find.text('Something is happening...'), findsOneWidget);

        // EggCrackPainter is active
        expect(find.byType(CustomPaint), findsWidgets);
        final hasCrackPainter = find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is EggCrackPainter,
        );
        expect(hasCrackPainter, findsOneWidget);

        // Tapping again during stage 1 does not re-trigger selection haptics
        await tester.tap(
          find.byType(ProgressiveEggWidget),
          warnIfMissed: false,
        );
        await tester.pump();
        verifyNever(() => mockHaptic.selection());

        // Settle pending timer
        await tester.pump(const Duration(milliseconds: 1600));
        await tester.pump(const Duration(milliseconds: 200));
      },
    );
  });

  // =========================================================================
  // GROUP 3: Hatching Animation, Mascot Reveal & Audio (Stage 1 -> Stage 2)
  // =========================================================================
  group(
    'Group 3: Hatching Animation, Mascot Reveal & Audio (Stage 1 -> Stage 2)',
    () {
      testWidgets(
        'advancing timer hatches companion, triggers confetti, TTS and reveals Ollie',
        (tester) async {
          tester.view.physicalSize = const Size(390 * 3, 844 * 3);
          tester.view.devicePixelRatio = 3.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          await tester.pumpWidget(buildHatchingHarness(userName: 'Aria'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));

          // Tap egg to start cracking
          await tester.tap(find.byType(ProgressiveEggWidget));
          await tester.pump();

          // Advance through 1400ms hatch timer
          await tester.pump(const Duration(milliseconds: 1500));
          await tester.pump();

          // Synced hatch audio & multi-beat haptic sequence fire across the buildup and burst
          verify(() => mockSound.precacheEggSounds()).called(1);
          verify(() => mockSound.playEggHatchBuildup()).called(1);
          verify(() => mockHaptic.rhythmicTick()).called(1);
          verify(() => mockHaptic.heavy()).called(1);
          verify(() => mockSound.playEggHatchBurst()).called(1);
          verify(() => mockHaptic.success()).called(1);

          // BuddyAvatar is now revealed
          expect(find.byType(BuddyAvatar), findsOneWidget);

          // Speech synthesis is triggered with both buddy name (Ollie) and userName
          verify(
            () => mockTts.speak(
              any(that: allOf(contains('Ollie'), contains('Aria'))),
              locale: 'en-US',
              rate: 0.5,
            ),
          ).called(1);

          // Ollie dialogue box is shown
          expect(find.text('Ollie'), findsOneWidget);
          expect(find.byIcon(Icons.format_quote_rounded), findsOneWidget);

          // Pump typewriter text animation and button animation
          await tester.pump(const Duration(milliseconds: 1000));
          await tester.pump(const Duration(milliseconds: 600));

          // Start Learning button becomes visible
          expect(find.text('Start Learning!'), findsOneWidget);

          // Clean up before test completes
          await tester.pump(const Duration(seconds: 3));
        },
      );

      testWidgets(
        'hatches Luna for Intermediate tier and routes unauth users to Save Luna -> /signup',
        (tester) async {
          tester.view.physicalSize = const Size(390 * 3, 844 * 3);
          tester.view.devicePixelRatio = 3.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          await PreAuthOnboardingCache.savePlacementResult(
            const PlacementResult(
              tier: SkillTier.intermediate,
              score: 62,
              matchedMascotId: 'crystal_swan',
              starterCoins: 75,
            ),
          );
          when(() => mockAuthBloc.state)
              .thenReturn(const AuthState.unauthenticated());

          await tester.pumpWidget(buildHatchingHarness(userName: 'Aria'));
          await tester.pump();
          await tester.tap(find.byType(ProgressiveEggWidget));
          await tester.pump(const Duration(milliseconds: 1500));
          await tester.pump(const Duration(milliseconds: 800));

          expect(find.text('Luna'), findsOneWidget);
          expect(find.text('Intermediate Level'), findsOneWidget);
          expect(find.byType(VowlCoinIcon), findsOneWidget);
          expect(find.text('Starter 75'), findsOneWidget);
          expect(find.textContaining('Match'), findsNothing);
          expect(find.text('Save Luna & Start'), findsOneWidget);

          await tester.tap(find.text('Save Luna & Start'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.text('SIGNUP_SCREEN_REACHED'), findsOneWidget);
          await tester.pump(const Duration(seconds: 3));
        },
      );
    },
  );

  // =========================================================================
  // GROUP 4: Locale & TTS Language Mapping Matrix
  // =========================================================================
  group('Group 4: Locale & TTS Language Mapping Matrix', () {
    testWidgets('Spanish locale correctly sets es-ES TTS language', (
      tester,
    ) async {
      when(() => mockLocale.currentLocale).thenReturn(const Locale('es'));

      await tester.pumpWidget(buildHatchingHarness());
      await tester.pump();
      await tester.tap(find.byType(ProgressiveEggWidget));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1600));

      verify(() => mockTts.speak(any(), locale: 'es-ES', rate: 0.5)).called(1);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('Hindi locale correctly sets hi-IN TTS language', (
      tester,
    ) async {
      when(() => mockLocale.currentLocale).thenReturn(const Locale('hi'));

      await tester.pumpWidget(buildHatchingHarness());
      await tester.pump();
      await tester.tap(find.byType(ProgressiveEggWidget));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1600));

      verify(() => mockTts.speak(any(), locale: 'hi-IN', rate: 0.5)).called(1);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('Japanese locale correctly sets ja-JP TTS language', (
      tester,
    ) async {
      when(() => mockLocale.currentLocale).thenReturn(const Locale('ja'));

      await tester.pumpWidget(buildHatchingHarness());
      await tester.pump();
      await tester.tap(find.byType(ProgressiveEggWidget));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1600));

      verify(() => mockTts.speak(any(), locale: 'ja-JP', rate: 0.5)).called(1);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('Unsupported locale code falls back to en-US TTS language', (
      tester,
    ) async {
      when(() => mockLocale.currentLocale).thenReturn(const Locale('xx'));

      await tester.pumpWidget(buildHatchingHarness());
      await tester.pump();
      await tester.tap(find.byType(ProgressiveEggWidget));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1600));

      verify(() => mockTts.speak(any(), locale: 'en-US', rate: 0.5)).called(1);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets(
      'English locale honors saved Pronunciation Voice preset (Indian English -> en-IN)',
      (tester) async {
        await TtsVoiceHelper.savePreset(TtsVoicePreset.indianEnglish);
        when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));

        await tester.pumpWidget(buildHatchingHarness());
        await tester.pump();
        await tester.tap(find.byType(ProgressiveEggWidget));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1600));

        verify(
          () => mockTts.speak(any(), locale: 'en-IN', rate: 0.5),
        ).called(1);
        await tester.pump(const Duration(seconds: 3));
      },
    );

    testWidgets(
      'English locale honors saved British Accent preset (British Accent -> en-GB)',
      (tester) async {
        await TtsVoiceHelper.savePreset(TtsVoicePreset.britishAccent);
        when(() => mockLocale.currentLocale).thenReturn(const Locale('en'));

        await tester.pumpWidget(buildHatchingHarness());
        await tester.pump();
        await tester.tap(find.byType(ProgressiveEggWidget));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1600));

        verify(
          () => mockTts.speak(any(), locale: 'en-GB', rate: 0.5),
        ).called(1);
        await tester.pump(const Duration(seconds: 3));
      },
    );
  });

  // =========================================================================
  // GROUP 5: CTA Button Interaction & Navigation Flow
  // =========================================================================
  group('Group 5: CTA Button Interaction & Navigation Flow', () {
    testWidgets('tapping Start Learning stops TTS and navigates to /home', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildHatchingHarness());
      await tester.pump();

      // Tap egg and hatch
      await tester.tap(find.byType(ProgressiveEggWidget));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump(const Duration(milliseconds: 800));

      // Find CTA button
      final ctaFinder = find.widgetWithText(ScaleButton, 'Start Learning!');
      expect(ctaFinder, findsOneWidget);

      await tester.tap(ctaFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // TTS stop should be called
      verify(() => mockTts.stop()).called(1);

      // Home screen reached
      expect(find.text('HOME_SCREEN_REACHED'), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
    });
  });

  // =========================================================================
  // GROUP 6: Responsive Viewports, Themes & Safe Disposal
  // =========================================================================
  group('Group 6: Responsive Viewports, Themes & Safe Disposal', () {
    testWidgets('compact mobile layout (320x568) renders without overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320 * 2, 568 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildHatchingHarness(viewport: const Size(320, 568)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(tester.takeException(), isNull);
      expect(find.text('Egg cracked! Tap to hatch your buddy!'), findsOneWidget);
    });

    testWidgets('tablet viewport (800x1280) renders without overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800 * 1.5, 1280 * 1.5);
      tester.view.devicePixelRatio = 1.5;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildHatchingHarness(viewport: const Size(800, 1280)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(tester.takeException(), isNull);
      expect(find.text('Egg cracked! Tap to hatch your buddy!'), findsOneWidget);
    });

    testWidgets('dark theme renders with dark background palette', (
      tester,
    ) async {
      await tester.pumpWidget(buildHatchingHarness(themeMode: ThemeMode.dark));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, AppColors.slate900);
    });

    testWidgets('light theme renders with light background palette', (
      tester,
    ) async {
      await tester.pumpWidget(buildHatchingHarness(themeMode: ThemeMode.light));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, AppColors.white);
    });

    testWidgets('disposing widget stops TTS and clears timer safely', (
      tester,
    ) async {
      await tester.pumpWidget(buildHatchingHarness());
      await tester.pump();

      // Trigger cracking timer
      await tester.tap(find.byType(ProgressiveEggWidget));
      await tester.pump(const Duration(milliseconds: 200));

      // Unmount page prior to timer expiration
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 3));

      // Verify TTS stop was called on disposal
      verify(() => mockTts.stop()).called(greaterThanOrEqualTo(1));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'BuddyEditChip opens BuddyRenameDialog and saves/cancels without TextEditingController disposal crash',
      (tester) async {
        await tester.pumpWidget(buildHatchingHarness());
        await tester.pump();
        await tester.tap(find.byType(ProgressiveEggWidget));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1600));

        expect(find.byType(BuddyEditChip), findsOneWidget);

        // Ensure chip is scrolled into view, then open rename dialog, enter custom name, and press Save
        await tester.ensureVisible(find.byType(BuddyEditChip));
        await tester.pump();
        await tester.tap(find.byType(BuddyEditChip));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(BuddyRenameDialog), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'Sparky');
        await tester.pump();
        await tester.tap(find.text('Save'));
        await tester.pump();
        // Pump past dialog exit animation (~200ms) where old code threw used-after-disposed
        await tester.pump(const Duration(milliseconds: 400));

        expect(tester.takeException(), isNull);
        expect(find.text('Sparky'), findsOneWidget);
        expect(PreAuthOnboardingCache.buddyNicknameCached, equals('Sparky'));

        await tester.pump(const Duration(seconds: 3));
      },
    );

    testWidgets(
      'background layout and hero elements do not jump when keyboard opens and closes for BuddyRenameDialog',
      (tester) async {
        tester.view.physicalSize = const Size(390 * 3, 844 * 3);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(() {
          tester.view.resetViewInsets();
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildHatchingHarness());
        await tester.pump();
        await tester.tap(find.byType(ProgressiveEggWidget));
        await tester.pump();
        // Fire the 1400ms hatch timer, then pump multiple frames so flutter_animate
        // entrance animations complete cleanly before snapshotting layout rects.
        await tester.pump(const Duration(milliseconds: 1500));
        for (int i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 300));
        }

        final backgroundFinder = find.descendant(
          of: find.byType(HatchingPage),
          matching: find.byType(MeshGradientBackground),
        );
        final headerFinder = find.descendant(
          of: find.byType(HatchingPage),
          matching: find.byType(PreHomeStepHeader),
        );
        final avatarFinder = find.descendant(
          of: find.byType(HatchingPage),
          matching: find.byType(BuddyAvatar),
        );
        final ctaFinder = find.descendant(
          of: find.byType(HatchingPage),
          matching: find.byType(ScaleButton),
        );

        final Rect initialBgRect = tester.getRect(backgroundFinder);
        final Rect initialHeaderRect = tester.getRect(headerFinder);
        final Rect initialAvatarRect = tester.getRect(avatarFinder);
        final Rect initialCtaRect = tester.getRect(ctaFinder);

        // Tap EDIT to open BuddyRenameDialog
        await tester.ensureVisible(find.byType(BuddyEditChip));
        await tester.pump();
        await tester.tap(find.byType(BuddyEditChip));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(BuddyRenameDialog), findsOneWidget);

        // Simulate soft keyboard opening (~300dp * 3.0 dpr = 900px)
        tester.view.viewInsets = const FakeViewPadding(bottom: 900);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(tester.takeException(), isNull);
        expect(tester.getRect(backgroundFinder), equals(initialBgRect));
        expect(tester.getRect(headerFinder), equals(initialHeaderRect));
        expect(tester.getRect(avatarFinder), equals(initialAvatarRect));
        expect(tester.getRect(ctaFinder), equals(initialCtaRect));

        // Enter name and tap Save, then simulate keyboard closing back to 0
        await tester.enterText(find.byType(TextField), 'Pippin');
        await tester.pump();
        await tester.tap(find.text('Save'));
        await tester.pump();

        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(tester.takeException(), isNull);
        expect(find.byType(BuddyRenameDialog), findsNothing);
        expect(find.text('Pippin'), findsOneWidget);
        expect(tester.getRect(backgroundFinder), equals(initialBgRect));
        expect(tester.getRect(headerFinder), equals(initialHeaderRect));
        expect(tester.getRect(avatarFinder), equals(initialAvatarRect));
        expect(tester.getRect(ctaFinder), equals(initialCtaRect));

        await tester.pump(const Duration(seconds: 3));
      },
    );

    testWidgets(
      'CTA button clears 3-button Android nav bar (48dp) and gesture bar (24dp)',
      (tester) async {
        tester.view.physicalSize = const Size(390 * 2, 844 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.view.resetPadding();
          tester.view.resetViewPadding();
        });

        for (final bottomInset in [48.0, 24.0]) {
          tester.view.padding = FakeViewPadding(
            top: 24 * 2,
            bottom: bottomInset * 2,
          );
          tester.view.viewPadding = FakeViewPadding(
            top: 24 * 2,
            bottom: bottomInset * 2,
          );

          await tester.pumpWidget(buildHatchingHarness());
          await tester.pump();
          await tester.tap(find.byType(ProgressiveEggWidget));
          await tester.pump(const Duration(milliseconds: 1500));
          await tester.pump(const Duration(milliseconds: 700));

          final ctaBottom =
              tester.getBottomLeft(find.text('Start Learning!')).dy;
          expect(
            ctaBottom,
            lessThanOrEqualTo(844.0 - bottomInset),
            reason: 'CTA must stay above $bottomInset dp system bar',
          );
          expect(tester.takeException(), isNull);
          await tester.pump(const Duration(seconds: 3));
        }
      },
    );
  });
}
