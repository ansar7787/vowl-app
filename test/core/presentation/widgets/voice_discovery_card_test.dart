import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/voice_discovery_card.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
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
    VowlMotion.lowAnimationModeOverride.value = true;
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

  tearDown(() {
    VowlMotion.lowAnimationModeOverride.value = false;
  });

  Widget buildHarness(Widget Function(BuildContext ctx) bodyBuilder) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (context, _) => MaterialApp(
        home: Scaffold(body: Builder(builder: bodyBuilder)),
      ),
    );
  }

  group('VoiceDiscoveryCard', () {
    testWidgets('Explore Voices marks seen and opens TtsVoiceSelectionBottomSheet', (
      tester,
    ) async {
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
      expect(find.text('Explore Voices'), findsOneWidget);

      await tester.tap(find.text('Explore Voices'));
      await tester.pumpAndSettle();

      expect(find.byType(TtsVoiceSelectionBottomSheet), findsOneWidget);
      expect(
        FeatureBadgeService.isNewCached(FeatureBadgeService.voicePreset),
        isFalse,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Later button dismisses card cleanly', (tester) async {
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

      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();

      expect(find.byType(VoiceDiscoveryCard), findsNothing);
      expect(find.byType(TtsVoiceSelectionBottomSheet), findsNothing);
      expect(VoiceDiscoveryService.hasSeenCached, isTrue);
    });
  });
}
