import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/utils/welcome_setup_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await WelcomeSetupService.resetSetup();
  });

  group('WelcomeSetupService', () {
    test('loadCached and completeSetup round-trip properly', () async {
      expect(WelcomeSetupService.isCompletedCached, isFalse);
      expect(WelcomeSetupService.isPendingCached, isFalse);

      await WelcomeSetupService.markPending();
      expect(WelcomeSetupService.isPendingCached, isTrue);
      expect(WelcomeSetupService.isCompletedCached, isFalse);

      WelcomeSetupService.refreshCacheFromValue(false);
      expect(WelcomeSetupService.isPendingCached, isFalse);
      await WelcomeSetupService.loadCached();
      expect(WelcomeSetupService.isPendingCached, isTrue);
      expect(WelcomeSetupService.isCompletedCached, isFalse);

      await WelcomeSetupService.completeSetup();
      expect(WelcomeSetupService.isCompletedCached, isTrue);
      expect(WelcomeSetupService.isPendingCached, isFalse);

      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getBool(WelcomeSetupService.prefsKeyCompletedWelcomeSetup),
        isTrue,
      );
      expect(
        prefs.getBool(WelcomeSetupService.prefsKeyPendingWelcomeSetup),
        isNull,
      );

      WelcomeSetupService.refreshCacheFromValue(false);
      await WelcomeSetupService.loadCached();
      expect(WelcomeSetupService.isCompletedCached, isTrue);
      expect(WelcomeSetupService.isPendingCached, isFalse);
    });

    test('detectSupportedLocale matches supported codes and defaults to English', () {
      expect(
        WelcomeSetupService.detectSupportedLocale(const Locale('hi', 'IN'))
            .locale
            .languageCode,
        'hi',
      );
      expect(
        WelcomeSetupService.detectSupportedLocale(const Locale('ta', 'IN'))
            .locale
            .languageCode,
        'ta',
      );
      expect(
        WelcomeSetupService.detectSupportedLocale(const Locale('xx', 'ZZ'))
            .locale
            .languageCode,
        'en',
      );
    });
  });
}
