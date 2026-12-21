import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/features/settings/presentation/widgets/tts_voice_selection_bottom_sheet.dart';
import 'package:vowl/features/settings/presentation/widgets/tts_voice_sheet_extras.dart';

class _MockHapticService extends Mock implements HapticService {}

class _MockTtsService extends Mock implements TtsService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockHapticService hapticService;
  late _MockTtsService ttsService;

  setUpAll(() {
    registerFallbackValue(TtsVoicePreset.clearGuide);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    TtsVoiceHelper.invalidatePresetCache();
    TtsVoiceHelper.invalidateVoiceStudioCache();

    hapticService = _MockHapticService();
    ttsService = _MockTtsService();

    when(() => hapticService.light()).thenAnswer((_) async {});
    when(() => hapticService.selection()).thenAnswer((_) async {});
    when(() => ttsService.engineStatus).thenReturn(TtsEngineStatus.ready);
    when(() => ttsService.stop()).thenAnswer((_) async {});
    when(() => ttsService.reloadVoice()).thenAnswer((_) async {});
    when(
      () => ttsService.previewPreset(
        any(),
        onStart: any(named: 'onStart'),
        onDone: any(named: 'onDone'),
        onError: any(named: 'onError'),
      ),
    ).thenAnswer((_) async {});

    await di.sl.reset();
    di.sl.registerSingleton<HapticService>(hapticService);
    di.sl.registerSingleton<TtsService>(ttsService);
    di.sl.registerSingleton<LocaleService>(LocaleService());
  });

  tearDown(() async => di.sl.reset());

  Widget buildApp({bool isPremium = false, bool showUpgradePaywall = true}) {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: ElevatedButton(
              onPressed: () => TtsVoiceSelectionBottomSheet.show(
                context,
                currentPreset: TtsVoicePreset.clearGuide,
                isPremium: isPremium,
                showUpgradePaywall: showUpgradePaywall,
              ),
              child: const Text('Open Sheet'),
            ),
          ),
        ),
        GoRoute(
          path: AppRouter.premiumRoute,
          builder: (_, _) => const Scaffold(body: Text('PREMIUM_PAYWALL')),
        ),
      ],
    );

    return MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router);
  }

  group('TtsVoiceSelectionBottomSheet', () {
    testWidgets('shows all 6 voice presets, Pro Voice Studio lock icons for free users, and saves selection', (tester) async {
      await tester.pumpWidget(buildApp(isPremium: false));
      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      for (final preset in TtsVoicePreset.values) {
        expect(find.text(preset.title), findsOneWidget);
      }
      expect(find.text('PRO'), findsOneWidget);
      expect(find.byIcon(LucideIcons.lock), findsNWidgets(2));

      await tester.ensureVisible(find.text('British Accent'));
      await tester.tap(find.text('British Accent'));
      await tester.pumpAndSettle();
      verify(() => ttsService.reloadVoice()).called(1);

      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(await TtsVoiceHelper.getSavedPreset(), TtsVoicePreset.britishAccent);
    });

    testWidgets('free user tapping Pro Voice Studio sees info dialog when showUpgradePaywall=false or navigates when true', (tester) async {
      await tester.pumpWidget(buildApp(isPremium: false, showUpgradePaywall: false));
      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Slow Practice Mode'));
      await tester.tap(find.text('Slow Practice Mode'));
      await tester.pumpAndSettle();
      expect(find.text('Got It'), findsOneWidget);
      await tester.tap(find.text('Got It'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(buildApp(isPremium: false, showUpgradePaywall: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('PRO'));
      await tester.tap(find.text('PRO'));
      await tester.pumpAndSettle();
      expect(find.text('PREMIUM_PAYWALL'), findsOneWidget);
    });

    testWidgets('premium user unlocks Slow Practice Mode and speech speed chips', (tester) async {
      await tester.pumpWidget(buildApp(isPremium: true));
      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      expect(find.text('UNLOCKED'), findsOneWidget);
      expect(find.byIcon(LucideIcons.lock), findsNothing);

      await tester.ensureVisible(find.text('1.25x'));
      await tester.tap(find.text('1.25x'));
      await tester.pumpAndSettle();
      expect(await TtsVoiceHelper.getSavedSpeedMultiplier(isPremium: true), 1.25);

      await tester.ensureVisible(find.text('Slow Practice Mode'));
      await tester.tap(find.text('Slow Practice Mode'));
      await tester.pumpAndSettle();
      expect(await TtsVoiceHelper.isSlowPracticeMode(isPremium: true), isTrue);
    });

    testWidgets('shows TtsNoEngineBanner when no TTS engine is detected and Check Again reloads voice', (tester) async {
      when(() => ttsService.engineStatus).thenReturn(TtsEngineStatus.noEngine);
      await tester.pumpWidget(buildApp(isPremium: false));
      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      expect(find.byType(TtsNoEngineBanner), findsOneWidget);
      expect(find.text('Check Again'), findsOneWidget);

      await tester.tap(find.text('Check Again'));
      await tester.pumpAndSettle();
      verify(() => ttsService.reloadVoice()).called(1);
    });
  });
}
