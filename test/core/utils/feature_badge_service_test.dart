import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/utils/feature_badge_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await FeatureBadgeService.resetAll();
  });

  group('FeatureBadgeService', () {
    test('marks badges seen, bumps version, and persists to SharedPreferences', () async {
      expect(FeatureBadgeService.isNewCached(FeatureBadgeService.voicePreset), isTrue);
      final initialVersion = FeatureBadgeService.version.value;

      await FeatureBadgeService.markSeen(FeatureBadgeService.voicePreset);
      expect(FeatureBadgeService.isNewCached(FeatureBadgeService.voicePreset), isFalse);
      expect(FeatureBadgeService.version.value, equals(initialVersion + 1));

      await FeatureBadgeService.loadCached();
      expect(FeatureBadgeService.isNewCached(FeatureBadgeService.voicePreset), isFalse);
      expect(
        FeatureBadgeService.isNewCached(FeatureBadgeService.translationLanguage),
        isTrue,
      );
    });
  });
}
