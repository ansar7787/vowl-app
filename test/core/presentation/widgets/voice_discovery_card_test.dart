import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/voice_discovery_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/feature_badge_service.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/voice_discovery_service.dart';
import 'package:vowl/features/settings/presentation/widgets/tts_voice_selection_bottom_sheet.dart';

class _StubHapticService implements HapticService {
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

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await VoiceDiscoveryService.reset();
    await FeatureBadgeService.resetAll();

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (
          call,
        ) async {
          if (call.method == 'getVoices') return <Map<String, String>>[];
          return 1;
        });

    if (!di.sl.isRegistered<AppLogger>()) {
      di.sl.registerLazySingleton<AppLogger>(() => const DebugAppLogger());
    }
    if (!di.sl.isRegistered<HapticService>()) {
      di.sl.registerLazySingleton<HapticService>(() => _StubHapticService());
    }
    if (!di.sl.isRegistered<TtsService>()) {
      di.sl.registerLazySingleton<TtsService>(() => TtsService());
    }
  });

  Widget buildHarness(
    Widget Function(BuildContext ctx) bodyBuilder, {
    ThemeData? theme,
    Size viewport = const Size(390, 844),
    double textScale = 1.0,
    TextDirection dir = TextDirection.ltr,
  }) {
    return MediaQuery(
      data: MediaQueryData(
        size: viewport,
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        theme: theme ?? AppTheme.lightTheme,
        home: Directionality(
          textDirection: dir,
          child: Scaffold(body: Builder(builder: bodyBuilder)),
        ),
      ),
    );
  }

  testWidgets(
    'Explore Voices shows US/UK/AU/IN preview chips and opens voice sheet without ScreenUtil',
    (tester) async {
      await tester.pumpWidget(
        buildHarness(
          (ctx) => ElevatedButton(
            onPressed: () => VoiceDiscoveryCard.show(ctx),
            child: const Text('Trigger'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Trigger'));
      await tester.pumpAndSettle();

      expect(VoiceDiscoveryService.hasSeenCached, isTrue);
      expect(find.text('Did you know?'), findsOneWidget);
      for (final code in ['US', 'UK', 'AU', 'IN']) {
        expect(find.text(code), findsOneWidget);
      }

      await tester.tap(find.text('Explore Voices'));
      await tester.pumpAndSettle();

      expect(find.byType(TtsVoiceSelectionBottomSheet), findsOneWidget);
      expect(
        FeatureBadgeService.isNewCached(FeatureBadgeService.voicePreset),
        isFalse,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Later dismisses cleanly on 320x568 Midnight 2.0x RTL', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildHarness(
        (ctx) => ElevatedButton(
          onPressed: () => VoiceDiscoveryCard.show(ctx),
          child: const Text('Trigger'),
        ),
        theme: AppTheme.midnightTheme,
        viewport: const Size(320, 568),
        textScale: 2.0,
        dir: TextDirection.rtl,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Trigger'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();

    expect(find.byType(VoiceDiscoveryCard), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
