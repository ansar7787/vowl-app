import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/features/settings/presentation/widgets/tts_voice_selection_bottom_sheet.dart';

class MockHapticService implements HapticService {
  @override
  bool isHapticsEnabled = true;

  @override
  Future<void> error() async {}

  @override
  Future<void> heavy() async {}

  @override
  Future<void> light() async {}

  @override
  Future<void> rhythmicTick() async {}

  @override
  Future<void> selection() async {}

  @override
  Future<void> success() async {}

  @override
  Future<void> warning() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (
          call,
        ) async {
          if (call.method == 'getVoices') {
            return <Map<String, String>>[];
          }
          return 1;
        });

    SharedPreferences.setMockInitialValues({});
    TtsVoiceHelper.invalidatePresetCache();
    TtsVoiceHelper.invalidateVoiceStudioCache();
    if (!di.sl.isRegistered<AppLogger>()) {
      di.sl.registerLazySingleton<AppLogger>(() => const DebugAppLogger());
    }
    if (!di.sl.isRegistered<HapticService>()) {
      di.sl.registerLazySingleton<HapticService>(() => MockHapticService());
    }
    if (!di.sl.isRegistered<TtsService>()) {
      di.sl.registerLazySingleton<TtsService>(() => TtsService());
    }
  });

  Widget buildTestableWidget({
    Size screenSize = const Size(360, 690),
    TtsVoicePreset initialPreset = TtsVoicePreset.clearGuide,
    bool isPremium = true,
  }) {
    return ScreenUtilInit(
      designSize: const Size(360, 690),
      builder: (context, child) => MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(size: screenSize),
            child: TtsVoiceSelectionBottomSheet(
              initialPreset: initialPreset,
              isPremium: isPremium,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'renders all voice options and badges without any render overflow',
    (tester) async {
      await tester.pumpWidget(buildTestableWidget());
      await tester.pumpAndSettle();

      expect(find.text('Pronunciation Voice'), findsOneWidget);
      expect(find.text('Friendly Teacher'), findsOneWidget);
      expect(find.text('Clear Guide'), findsOneWidget);
      expect(find.text('British Accent'), findsOneWidget);
      expect(find.text('Australian Accent'), findsOneWidget);
      expect(find.text('Indian English'), findsOneWidget);
      expect(find.text('Device Default'), findsOneWidget);
      expect(find.byIcon(LucideIcons.lock), findsNothing);
      expect(find.text('PRO'), findsNothing);
      expect(find.text('Done'), findsOneWidget);

      // Verify no RenderFlex overflow error was triggered
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(milliseconds: 500));
    },
  );

  testWidgets(
    'renders correctly on narrow 320px width device without overflow',
    (tester) async {
      await tester.pumpWidget(
        buildTestableWidget(screenSize: const Size(320, 640)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Friendly Teacher'), findsOneWidget);
      expect(find.text('Australian Accent'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('selecting another preset updates active card smoothly', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestableWidget(initialPreset: TtsVoicePreset.friendlyTeacher),
    );
    await tester.pumpAndSettle();

    // Tap Clear Guide
    await tester.tap(find.text('Clear Guide'));
    await tester.pumpAndSettle();

    // Sheet should still be open
    expect(find.text('Pronunciation Voice'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Verify it was persisted
    final saved = await TtsVoiceHelper.getSavedPreset();
    expect(saved, TtsVoicePreset.clearGuide);
  });

  testWidgets(
    'tapping preview button starts audio wave animation and toggle stops it',
    (tester) async {
      await tester.pumpWidget(
        buildTestableWidget(initialPreset: TtsVoicePreset.friendlyTeacher),
      );
      await tester.pumpAndSettle();

      // Find the preview button
      final previewBtnFinder = find.byTooltip('Listen to voice sample').first;
      expect(previewBtnFinder, findsOneWidget);

      // Tap preview
      await tester.tap(previewBtnFinder);
      await tester.pump();

      // Verify tooltip updated to stop
      expect(find.byTooltip('Stop voice sample'), findsOneWidget);

      // Tap to stop
      await tester.tap(find.byTooltip('Stop voice sample').first);
      await tester.pump();

      expect(find.byTooltip('Listen to voice sample'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'premium user can select British Accent and tap Done to return it',
    (tester) async {
      tester.view.physicalSize = const Size(400, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      TtsVoicePreset? selectedResult;

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(400, 1100),
          builder: (context, child) => MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () async {
                    selectedResult = await TtsVoiceSelectionBottomSheet.show(
                      ctx,
                      currentPreset: TtsVoicePreset.friendlyTeacher,
                      isPremium: true,
                    );
                  },
                  child: const Text('Open Sheet'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open sheet
      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      // Select British Accent
      await tester.tap(find.text('British Accent'));
      await tester.pumpAndSettle();

      // Ensure Done is visible and tap
      await tester.ensureVisible(find.text('Done'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      // Sheet dismissed
      expect(find.text('Pronunciation Voice'), findsNothing);
      expect(selectedResult, TtsVoicePreset.britishAccent);
    },
  );

  testWidgets(
    'free user can select all 6 accents freely while Pro Voice Studio shows PRO gate',
    (tester) async {
      TtsVoiceHelper.invalidateVoiceStudioCache();
      await tester.pumpWidget(
        buildTestableWidget(
          initialPreset: TtsVoicePreset.britishAccent,
          isPremium: false,
        ),
      );
      await tester.pumpAndSettle();

      // Accents remain free; Pro Voice Studio carries the PRO badge & locks
      expect(find.text('Pro Voice Studio'), findsOneWidget);
      expect(find.text('Slow Practice Mode'), findsOneWidget);
      expect(find.text('PRO'), findsOneWidget);
      expect(find.byIcon(LucideIcons.lock), findsNWidgets(2));

      // Select Indian English as a free user without paywall interruption
      await tester.ensureVisible(find.text('Indian English'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Indian English'));
      await tester.pumpAndSettle();

      final saved = await TtsVoiceHelper.getSavedPreset();
      expect(saved, TtsVoicePreset.indianEnglish);

      // Verify sheet renders cleanly with zero overflow or errors
      expect(find.text('Pronunciation Voice'), findsOneWidget);
      expect(find.text('Clear Guide'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'premium user can toggle Slow Practice Mode and pick custom speech speed chips',
    (tester) async {
      TtsVoiceHelper.invalidateVoiceStudioCache();
      await tester.pumpWidget(
        buildTestableWidget(
          initialPreset: TtsVoicePreset.clearGuide,
          isPremium: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('UNLOCKED'), findsOneWidget);
      expect(find.byTooltip('Test studio voice speed'), findsOneWidget);
      expect(find.byIcon(LucideIcons.lock), findsNothing);

      // Enable Slow Practice Mode
      await tester.ensureVisible(find.text('Slow Practice Mode'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Slow Practice Mode'));
      await tester.pumpAndSettle();

      expect(await TtsVoiceHelper.isSlowPracticeMode(isPremium: true), isTrue);
      expect(find.text('0.65x'), findsOneWidget);

      // Tap 1.25x preset speed chip -> turns off slow mode and saves 1.25x
      await tester.ensureVisible(find.text('1.25x'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1.25x'));
      await tester.pumpAndSettle();

      expect(await TtsVoiceHelper.isSlowPracticeMode(isPremium: true), isFalse);
      expect(
        await TtsVoiceHelper.getSavedSpeedMultiplier(isPremium: true),
        equals(1.25),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Pro Voice Studio renders cleanly on narrow 320px device in both free and Pro modes',
    (tester) async {
      TtsVoiceHelper.invalidateVoiceStudioCache();
      await tester.pumpWidget(
        buildTestableWidget(
          screenSize: const Size(320, 640),
          initialPreset: TtsVoicePreset.clearGuide,
          isPremium: false,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pro Voice Studio'), findsOneWidget);
      expect(find.text('PRO'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        buildTestableWidget(
          screenSize: const Size(320, 640),
          initialPreset: TtsVoicePreset.clearGuide,
          isPremium: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pro Voice Studio'), findsOneWidget);
      expect(find.text('UNLOCKED'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'free user in discovery mode tapping locked Slow Practice Mode sees gentle Pro info dialog',
    (tester) async {
      TtsVoiceHelper.invalidateVoiceStudioCache();
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 690),
          builder: (context, child) => const MaterialApp(
            home: Scaffold(
              body: TtsVoiceSelectionBottomSheet(
                initialPreset: TtsVoicePreset.clearGuide,
                isPremium: false,
                showUpgradePaywall: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Slow Practice Mode'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Slow Practice Mode'));
      await tester.pumpAndSettle();

      expect(find.text('Got it'), findsOneWidget);
      expect(
        await TtsVoiceHelper.isSlowPracticeMode(isPremium: false),
        isFalse,
      );
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
