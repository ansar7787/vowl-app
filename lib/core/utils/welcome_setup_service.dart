import 'dart:ui';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Central service managing the one-time post-signup welcome setup state.
///
/// Follows the synchronous memory-cache pattern of [OnboardingService] so
/// [AppRouter] evaluates setup redirects with zero async latency.
class WelcomeSetupService {
  WelcomeSetupService._();

  /// SharedPreferences key persisting whether the user has finished setup.
  static const String prefsKeyCompletedWelcomeSetup =
      'has_completed_welcome_setup';

  /// SharedPreferences key persisting whether a new user has entered the setup
  /// screen and has not yet tapped the Start Learning CTA.
  static const String prefsKeyPendingWelcomeSetup = 'has_pending_welcome_setup';

  /// SharedPreferences key written by [LocaleService] when a user explicitly
  /// selects an app interface locale.
  static const String _prefsKeyAppLocale = 'vowl_app_locale';

  static bool _cachedIsCompleted = false;
  static bool _cachedIsPending = false;

  /// Whether the first-time welcome setup screen has already been completed.
  static bool get isCompletedCached => _cachedIsCompleted;

  /// Whether welcome setup was opened after signup and still awaits completion.
  static bool get isPendingCached => _cachedIsPending;

  /// Updates the in-memory completion cache synchronously.
  static void refreshCacheFromValue(bool value) {
    _cachedIsCompleted = value;
    if (!value) {
      _cachedIsPending = false;
    }
  }

  /// Pre-loads setup completion and pending flags into memory at startup.
  static Future<void> loadCached() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _cachedIsCompleted =
          prefs.getBool(prefsKeyCompletedWelcomeSetup) ?? false;
      _cachedIsPending =
          !_cachedIsCompleted &&
          (prefs.getBool(prefsKeyPendingWelcomeSetup) ?? false);
    } catch (_) {
      _cachedIsCompleted = false;
      _cachedIsPending = false;
    }
  }

  /// Marks welcome setup as opened/pending so closing the app mid-setup
  /// returns the learner here until they finish setup.
  static Future<void> markPending() async {
    if (_cachedIsCompleted) return;
    _cachedIsPending = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(prefsKeyPendingWelcomeSetup, true);
    } catch (_) {}
  }

  /// Marks the welcome setup flow as completed and persists to disk.
  static Future<void> completeSetup() async {
    _cachedIsCompleted = true;
    _cachedIsPending = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(prefsKeyCompletedWelcomeSetup, true);
      await prefs.remove(prefsKeyPendingWelcomeSetup);
    } catch (_) {}
  }

  /// Resets the welcome setup completion state (for tests / debug).
  static Future<void> resetSetup() async {
    _cachedIsCompleted = false;
    _cachedIsPending = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(prefsKeyCompletedWelcomeSetup);
      await prefs.remove(prefsKeyPendingWelcomeSetup);
    } catch (_) {}
  }

  /// Matches [systemLocale] against Vowl's 18 supported app locales,
  /// defaulting to English when no language match is available.
  static LocaleInfo detectSupportedLocale(Locale systemLocale) {
    final code = systemLocale.languageCode.toLowerCase();
    for (final info in LocaleService.supportedLocales) {
      if (info.locale.languageCode == code) {
        return info;
      }
    }
    return LocaleService.supportedLocales.first;
  }

  /// Returns whether Firebase Auth timestamps indicate a newly created
  /// account (`creationTime` and `lastSignInTime` within 60 seconds).
  static bool isRecentAccountTimestamps({
    required DateTime? creationTime,
    required DateTime? lastSignInTime,
  }) {
    if (creationTime == null || lastSignInTime == null) return false;
    return creationTime.difference(lastSignInTime).inSeconds.abs() < 60;
  }

  /// Returns whether Firebase Auth timestamps indicate a returning account
  /// signed back in after initial signup (`creationTime` and `lastSignInTime`
  /// at least 60 seconds apart).
  static bool isReturningAccountTimestamps({
    required DateTime? creationTime,
    required DateTime? lastSignInTime,
  }) {
    if (creationTime == null || lastSignInTime == null) return false;
    return creationTime.difference(lastSignInTime).inSeconds.abs() >= 60;
  }

  /// Returns whether the user has previously persisted an app locale choice.
  static Future<bool> hasSavedAppLocale() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.containsKey(_prefsKeyAppLocale);
    } catch (_) {
      return false;
    }
  }
}
