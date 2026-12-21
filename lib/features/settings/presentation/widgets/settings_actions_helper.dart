import 'dart:io';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vowl/core/constants/app_urls.dart';
import 'package:vowl/core/presentation/widgets/app_update_dialog.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_update_service.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/notification_permission_helper.dart';
import 'package:vowl/core/utils/review_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';

/// Immutable snapshot of persisted user preferences for [SettingsScreen].
class SettingsInitialSnapshot {
  final String appVersion;
  final bool notificationsEnabled;
  final bool soundEnabled;
  final bool gameSoundsEnabled;
  final bool hapticsEnabled;
  final bool reduceGestures;
  final bool lowAnimationMode;
  final bool analyticsEnabled;
  final TtsVoicePreset ttsPreset;
  final double cacheSizeMB;

  const SettingsInitialSnapshot({
    required this.appVersion,
    required this.notificationsEnabled,
    required this.soundEnabled,
    required this.gameSoundsEnabled,
    required this.hapticsEnabled,
    required this.reduceGestures,
    required this.lowAnimationMode,
    required this.analyticsEnabled,
    required this.ttsPreset,
    required this.cacheSizeMB,
  });
}

/// Shared non-UI settings side-effects (`<= 220` lines).
class SettingsActionsHelper {
  SettingsActionsHelper._();

  static const String _supportEmail = 'support.vowl.app@gmail.com';

  static Future<SettingsInitialSnapshot> loadInitialState() async {
    String version = '1.0.0';
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.trim().isNotEmpty) version = info.version.trim();
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    final preset = await TtsVoiceHelper.getSavedPreset();
    final cacheMb = await calculateCacheSizeMB();
    final osStatus = await NotificationPermissionHelper.checkOsStatus();
    final storedNotif = prefs.getBool('notifications_enabled') ?? true;

    return SettingsInitialSnapshot(
      appVersion: version,
      notificationsEnabled: osStatus == NotificationOsStatus.granted ? storedNotif : false,
      soundEnabled: prefs.getBool('sound_enabled') ?? true,
      gameSoundsEnabled: prefs.getBool('game_sounds_enabled') ?? true,
      hapticsEnabled: prefs.getBool('haptics_enabled') ?? true,
      reduceGestures: prefs.getBool('reduce_complex_gestures') ?? false,
      lowAnimationMode: prefs.getBool('low_animation_mode') ?? VowlMotion.lowAnimationModeOverride.value,
      analyticsEnabled: prefs.getBool('analytics_enabled') ?? true,
      ttsPreset: preset,
      cacheSizeMB: cacheMb,
    );
  }

  static Future<double> calculateCacheSizeMB() async {
    try {
      final tempDir = await getTemporaryDirectory();
      return _sumDirBytes(tempDir) / (1024 * 1024);
    } catch (_) {
      return 0.0;
    }
  }

  static int _sumDirBytes(Directory dir) {
    if (!dir.existsSync()) return 0;
    int bytes = 0;
    try {
      for (final entity in dir.listSync(recursive: true, followLinks: false)) {
        if (entity is File) {
          try {
            bytes += entity.lengthSync();
          } catch (_) {}
        }
      }
    } catch (_) {}
    return bytes;
  }

  static Future<double> clearAllCaches(BuildContext context) async {
    try {
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
      final tempDir = await getTemporaryDirectory();
      if (tempDir.existsSync()) {
        for (final entity in tempDir.listSync(followLinks: false)) {
          try {
            entity.deleteSync(recursive: true);
          } catch (_) {}
        }
      }
      final remaining = await calculateCacheSizeMB();
      if (context.mounted) {
        CustomSnackBar.show(
          context: context,
          message: context.tr('settings.cache_cleared', fallback: 'Temporary cache cleared.'),
          type: CustomSnackBarType.success,
        );
      }
      return remaining;
    } catch (_) {
      if (context.mounted) {
        CustomSnackBar.show(
          context: context,
          message: context.tr('settings.cache_clear_failed', fallback: 'Could not clear temporary files right now.'),
          type: CustomSnackBarType.error,
        );
      }
      return calculateCacheSizeMB();
    }
  }

  static Future<void> openSupportEmail(BuildContext context, {String? appVersion}) async {
    final suffix = (appVersion == null || appVersion.isEmpty) ? '' : ' (v$appVersion)';
    final uri = Uri(
      scheme: 'mailto',
      path: _supportEmail,
      queryParameters: {'subject': 'Vowl Support Request$suffix'},
    );
    await _launchExternal(context, uri, errorFallback: 'Could not open your email app.');
  }

  static Future<void> openLegalUrl(BuildContext context, {required bool isTerms}) {
    final url = isTerms ? AppUrls.termsOfService : AppUrls.privacyPolicy;
    return _launchExternal(context, Uri.parse(url), errorFallback: 'Could not open link.');
  }

  static Future<void> openRateStore(BuildContext context) async {
    try {
      bool launched = false;
      if (di.sl.isRegistered<ReviewService>()) {
        launched = await di.sl<ReviewService>().openStoreListing();
      }
      if (!launched && context.mounted) {
        await _launchExternal(
          context,
          Uri.parse(AppUrls.playStoreWebUrl),
          errorFallback: 'Could not open the app store.',
        );
      }
    } catch (_) {
      if (context.mounted) {
        await _launchExternal(
          context,
          Uri.parse(AppUrls.playStoreWebUrl),
          errorFallback: 'Could not open the app store.',
        );
      }
    }
  }

  static Future<void> checkForUpdates(BuildContext context) async {
    if (!di.sl.isRegistered<AppUpdateService>()) return;
    try {
      final info = await di.sl<AppUpdateService>().checkForUpdate(
        ignoreFrequencyCap: true,
        forceRemoteRefresh: true,
      );
      if (!context.mounted) return;
      if (info.hasUpdate) {
        await AppUpdateDialog.show(context, updateInfo: info);
      } else {
        CustomSnackBar.show(
          context: context,
          message: context.tr('settings.up_to_date', fallback: 'You are on the latest version of Vowl.'),
          type: CustomSnackBarType.success,
        );
      }
    } catch (_) {
      if (context.mounted) {
        CustomSnackBar.show(
          context: context,
          message: context.tr('settings.update_check_failed', fallback: 'Could not check for updates right now.'),
          type: CustomSnackBarType.warning,
        );
      }
    }
  }

  static Future<void> _launchExternal(
    BuildContext context,
    Uri uri, {
    required String errorFallback,
  }) async {
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) {
        CustomSnackBar.show(context: context, message: errorFallback, type: CustomSnackBarType.error);
      }
    } catch (_) {
      if (context.mounted) {
        CustomSnackBar.show(context: context, message: errorFallback, type: CustomSnackBarType.error);
      }
    }
  }
}
