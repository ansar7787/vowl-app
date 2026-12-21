import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/notification_permission_sheet.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/notification_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_reward_helper.dart';

/// Real OS notification authorization state.
enum NotificationOsStatus { granted, denied, permanentlyDenied }

/// Single source of truth for OS notification permission sync, contextual
/// 2-step soft-primer eligibility, cooldown tracking, and App Settings recovery.
class NotificationPermissionHelper {
  NotificationPermissionHelper._();

  static const String _kDismissedAtMsKey = 'notif_prompt_dismissed_at_ms';
  static const String _kDismissCountKey = 'notif_prompt_dismiss_count';
  static const String _kContextualShownKey = 'notif_contextual_prompt_shown';
  static const int _kCooldownDays = 14;
  static const int _kMaxDismissals = 2;
  static final ValueNotifier<int> permissionRevision = ValueNotifier<int>(0);
  static bool _promptInFlight = false;

  @visibleForTesting
  static Future<NotificationOsStatus> Function()? testStatusOverride;

  @visibleForTesting
  static Future<bool> Function()? testRequestOverride;

  @visibleForTesting
  static Future<bool> Function()? testOpenSettingsOverride;

  static Future<NotificationOsStatus> checkOsStatus() async {
    if (testStatusOverride != null) return testStatusOverride!();
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS || Platform.isMacOS)) {
      return NotificationOsStatus.granted;
    }
    try {
      final status = await Permission.notification.status;
      if (status.isGranted || status.isProvisional) {
        return NotificationOsStatus.granted;
      }
      if (status.isPermanentlyDenied || status.isRestricted) {
        return NotificationOsStatus.permanentlyDenied;
      }
      return NotificationOsStatus.denied;
    } on MissingPluginException {
      return NotificationOsStatus.granted;
    } on PlatformException {
      return NotificationOsStatus.granted;
    } catch (_) {
      return NotificationOsStatus.denied;
    }
  }

  static Future<bool> isCooldownActive({int days = _kCooldownDays}) async {
    final prefs = await SharedPreferences.getInstance();
    final dismissedMs = prefs.getInt(_kDismissedAtMsKey);
    if (dismissedMs == null) return false;
    final elapsed = DateTime.now().millisecondsSinceEpoch - dismissedMs;
    return elapsed < Duration(days: days).inMilliseconds;
  }

  static Future<void> recordDismissed() async {
    final prefs = await SharedPreferences.getInstance();
    final count = (prefs.getInt(_kDismissCountKey) ?? 0) + 1;
    await prefs.setInt(_kDismissCountKey, count);
    await prefs.setInt(_kDismissedAtMsKey, DateTime.now().millisecondsSinceEpoch);
    await prefs.setBool(_kContextualShownKey, true);
    permissionRevision.value++;
  }

  static Future<void> clearDismissedState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kDismissedAtMsKey);
    await prefs.remove(_kDismissCountKey);
    permissionRevision.value++;
  }

  static Future<bool> shouldShowHomeBanner() async {
    final osStatus = await checkOsStatus();
    if (osStatus != NotificationOsStatus.denied) return false;
    final prefs = await SharedPreferences.getInstance();
    if ((prefs.getInt(_kDismissCountKey) ?? 0) >= _kMaxDismissals) return false;
    if (await isCooldownActive()) return false;
    return true;
  }

  static Future<bool> shouldShowContextualSheet(UserEntity user) async {
    if (user.currentStreak < 1 && user.totalLevelsCompleted < 1) return false;
    if (WeeklyLeagueRewardHelper.hasUnclaimedReward(user) || user.isVipGiftAvailable) {
      return false;
    }
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_kContextualShownKey) == true) return false;
    if ((prefs.getInt(_kDismissCountKey) ?? 0) >= _kMaxDismissals) return false;
    if (await isCooldownActive()) return false;
    final osStatus = await checkOsStatus();
    return osStatus == NotificationOsStatus.denied;
  }

  /// Requests OS notification permission via [NotificationService], falling back
  /// cleanly if DI is not registered, and tracks dismissed state when denied.
  static Future<({bool granted, bool permanentlyDenied})> requestPermission() async {
    if (testRequestOverride != null) {
      final granted = await testRequestOverride!();
      if (granted) await clearDismissedState();
      final status = granted ? NotificationOsStatus.granted : await checkOsStatus();
      return (granted: granted, permanentlyDenied: status == NotificationOsStatus.permanentlyDenied);
    }

    var granted = false;
    if (di.sl.isRegistered<NotificationService>()) {
      granted = await di.sl<NotificationService>().requestPermissions();
    } else {
      try {
        final status = await Permission.notification.request();
        granted = status.isGranted || status.isProvisional;
      } catch (_) {
        granted = false;
      }
    }

    if (granted) {
      await clearDismissedState();
      return (granted: true, permanentlyDenied: false);
    }
    permissionRevision.value++;
    final status = await checkOsStatus();
    return (granted: false, permanentlyDenied: status == NotificationOsStatus.permanentlyDenied);
  }

  static Future<bool> openDeviceNotificationSettings() async {
    if (testOpenSettingsOverride != null) return testOpenSettingsOverride!();
    try {
      return await openAppSettings();
    } catch (_) {
      return false;
    }
  }

  /// Shows the contextual Clean-White Swiss Bento soft-primer sheet once after
  /// the learner engages (streak >= 1 or levels >= 1) and OS permission is off.
  static Future<void> maybePromptOnHome(BuildContext context, UserEntity user) async {
    if (_promptInFlight) return;
    _promptInFlight = true;
    try {
      if (!await shouldShowContextualSheet(user)) return;
      if (!context.mounted) return;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kContextualShownKey, true);
      if (!context.mounted) return;
      await NotificationPermissionSheet.show(context);
    } finally {
      _promptInFlight = false;
    }
  }
}
