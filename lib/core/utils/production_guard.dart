import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;

/// Startup guard that asserts production environment variable integrity,
/// ensuring payment and AdMob credentials match release builds.
class ProductionGuard {
  const ProductionGuard._();

  static const String _googleTestAdMobPrefix = 'ca-app-pub-3940256099942544/';

  static String? _readEnv(String key) {
    final fromDotEnv = dotenv.env[key];
    if (fromDotEnv != null && fromDotEnv.trim().isNotEmpty) {
      return fromDotEnv.trim();
    }
    return null;
  }

  static void checkConfiguration() {
    final logger = di.sl<AppLogger>();
    final razorpayKey =
        _readEnv('RAZORPAY_KEY_ID') ??
        (const String.fromEnvironment('RAZORPAY_KEY_ID').isNotEmpty
            ? const String.fromEnvironment('RAZORPAY_KEY_ID')
            : null);

    if (kReleaseMode) {
      const isProductionEnv =
          String.fromEnvironment('ENV') == 'production';
      validateReleaseConfiguration(
        logger: logger,
        platform: defaultTargetPlatform,
        isProductionEnv: isProductionEnv,
        razorpayKey: razorpayKey,
        interstitialAndroid: _readEnv('ADMOB_INTERSTITIAL_ANDROID'),
        rewardedAndroid: _readEnv('ADMOB_REWARDED_ANDROID'),
        interstitialIos: _readEnv('ADMOB_INTERSTITIAL_IOS'),
        rewardedIos: _readEnv('ADMOB_REWARDED_IOS'),
      );
    } else {
      if (razorpayKey != null && razorpayKey.startsWith('rzp_test_')) {
        logger.debug(
          'Using test keys (expected in debug mode).',
          tag: 'ProductionGuard',
        );
      }
    }
  }

  /// Validates release-mode payment and AdMob unit keys for [platform].
  /// Exposed for unit testing so production assertions stay verified in CI.
  @visibleForTesting
  static void validateReleaseConfiguration({
    required AppLogger logger,
    required TargetPlatform platform,
    required bool isProductionEnv,
    required String? razorpayKey,
    String? interstitialAndroid,
    String? rewardedAndroid,
    String? interstitialIos,
    String? rewardedIos,
  }) {
    if (razorpayKey == null || razorpayKey.isEmpty) {
      const msg =
          'CRITICAL: RAZORPAY_KEY_ID is missing or empty in production.';
      logger.error(msg, tag: 'ProductionGuard');
      throw AssertionError(msg);
    }

    if (razorpayKey.startsWith('rzp_test_')) {
      if (isProductionEnv) {
        const msg =
            'CRITICAL: Using a test Razorpay key in production release mode!';
        logger.error(msg, tag: 'ProductionGuard');
        throw AssertionError(msg);
      } else {
        logger.warning(
          'WARNING: Using a test Razorpay key in a release build. This is okay for Razorpay reviewers or staging testing.',
          tag: 'ProductionGuard',
        );
      }
    }

    if (razorpayKey.startsWith('rzp_live_YOUR_')) {
      logger.warning(
        'WARNING: Placeholder Razorpay key detected in production.',
        tag: 'ProductionGuard',
      );
    }

    if (platform == TargetPlatform.android) {
      _validateAdMobUnit(
        logger: logger,
        keyName: 'ADMOB_INTERSTITIAL_ANDROID',
        value: interstitialAndroid,
        isProductionEnv: isProductionEnv,
      );
      _validateAdMobUnit(
        logger: logger,
        keyName: 'ADMOB_REWARDED_ANDROID',
        value: rewardedAndroid,
        isProductionEnv: isProductionEnv,
      );
    } else if (platform == TargetPlatform.iOS) {
      _validateAdMobUnit(
        logger: logger,
        keyName: 'ADMOB_INTERSTITIAL_IOS',
        value: interstitialIos,
        isProductionEnv: isProductionEnv,
      );
      _validateAdMobUnit(
        logger: logger,
        keyName: 'ADMOB_REWARDED_IOS',
        value: rewardedIos,
        isProductionEnv: isProductionEnv,
      );
    }
  }

  static void _validateAdMobUnit({
    required AppLogger logger,
    required String keyName,
    required String? value,
    required bool isProductionEnv,
  }) {
    if (value == null || value.isEmpty) {
      final msg = 'CRITICAL: $keyName is missing or empty in release mode.';
      if (isProductionEnv) {
        logger.error(msg, tag: 'ProductionGuard');
        throw AssertionError(msg);
      }
      logger.warning(msg, tag: 'ProductionGuard');
      return;
    }

    if (value.startsWith(_googleTestAdMobPrefix)) {
      final msg = 'CRITICAL: Using a Google test AdMob ID for $keyName in production!';
      if (isProductionEnv) {
        logger.error(msg, tag: 'ProductionGuard');
        throw AssertionError(msg);
      }
      logger.warning(msg, tag: 'ProductionGuard');
    }
  }
}
