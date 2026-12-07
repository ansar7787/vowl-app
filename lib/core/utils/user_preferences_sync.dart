import 'dart:async';
import 'dart:ui';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/utils/feature_badge_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/translation_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/core/utils/voice_discovery_service.dart';
import 'package:vowl/core/utils/welcome_setup_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Synchronizes account-level learning preferences (`appLocale`,
/// `translationTargetLang`, `ttsVoicePreset`, and `hasCompletedWelcomeSetup`)
/// between Firestore-backed [UserEntity] state and local on-device services.
///
/// Designed for zero extra Firestore reads (piggybacks on existing `users/{uid}`
/// fetches/snapshots) and minimal writes:
/// - Restores silently with `syncRemote: false` on sign-in / reinstall.
/// - Batches first-time setup completion into one Firestore merge write.
/// - Syncs Settings updates only after setup is completed and only when values change.
class UserPreferencesSync {
  UserPreferencesSync._();

  static const String _prefsKeyTargetLang = 'translation_target_lang';

  /// Returns whether [user] carries any persisted setup state or preference
  /// worth restoring locally on a fresh install or device switch.
  static bool hasRestorableData(UserEntity user) {
    return user.hasCompletedWelcomeSetup ||
        user.appLocale != null ||
        user.translationTargetLang != null ||
        user.ttsVoicePreset != null ||
        user.skillTier != null ||
        user.buddyNickname != null ||
        user.buddyNicknames.isNotEmpty;
  }

  /// Applies [user]'s remote learning preferences locally without writing back
  /// to Firestore.
  static Future<void> restoreFromUser(
    UserEntity user, {
    LocaleService? localeService,
    TranslationService? translationService,
  }) async {
    if (user.hasCompletedWelcomeSetup) {
      WelcomeSetupService.refreshCacheFromValue(true);
      await WelcomeSetupService.completeSetup();
    }

    final remoteLocale = user.appLocale?.trim();
    if (remoteLocale != null && remoteLocale.isNotEmpty) {
      final isSupported = LocaleService.supportedLocales.any(
        (l) => l.locale.languageCode == remoteLocale,
      );
      if (isSupported) {
        final resolvedLocale = localeService ??
            (di.sl.isRegistered<LocaleService>()
                ? di.sl<LocaleService>()
                : null);
        if (resolvedLocale != null) {
          try {
            await resolvedLocale.setLocale(
              Locale(remoteLocale),
              syncRemote: false,
            );
          } catch (_) {}
        }
        // Ensure SharedPreferences persists explicit locale even when matching
        // default 'en' so fresh-install key checks recognize the saved choice.
        try {
          final prefs = await SharedPreferences.getInstance();
          if (prefs.getString('vowl_app_locale') != remoteLocale) {
            await prefs.setString('vowl_app_locale', remoteLocale);
          }
        } catch (_) {}
      }
    }

    final remoteTarget = user.translationTargetLang?.trim();
    if (remoteTarget != null && remoteTarget.isNotEmpty) {
      final resolvedTranslation = translationService ??
          (di.sl.isRegistered<TranslationService>()
              ? di.sl<TranslationService>()
              : null);
      if (resolvedTranslation != null) {
        try {
          await resolvedTranslation.restorePersistedTargetLanguage(
            remoteTarget,
          );
          unawaited(resolvedTranslation.preDownloadConfiguredModelIfNeeded());
        } catch (_) {}
      } else {
        if (TranslationService.isSupportedTargetBcpCode(remoteTarget)) {
          try {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString(_prefsKeyTargetLang, remoteTarget);
          } catch (_) {}
        }
      }
      if (TranslationService.isSupportedTargetBcpCode(remoteTarget)) {
        await FeatureBadgeService.markSeen(
          FeatureBadgeService.translationLanguage,
        );
      }
    }

    final remotePreset = user.ttsVoicePreset?.trim();
    if (remotePreset != null && remotePreset.isNotEmpty) {
      await TtsVoiceHelper.savePreset(
        TtsVoicePreset.fromId(remotePreset),
        syncRemote: false,
      );
      await FeatureBadgeService.markSeen(FeatureBadgeService.voicePreset);
      await VoiceDiscoveryService.markSeen();
    }
  }

  /// Syncs a post-setup incremental change in one of the three learning
  /// preferences to Firestore when an authenticated, setup-completed user
  /// actively updates a setting.
  static void syncIncrementalChange({
    String? appLocale,
    String? translationTargetLang,
    String? ttsVoicePreset,
  }) {
    final authBloc = _activeAuthBlocOrNull();
    if (authBloc == null) return;

    final user = authBloc.state.user;
    if (authBloc.state.status != AuthStatus.authenticated ||
        user == null ||
        !user.hasCompletedWelcomeSetup) {
      return;
    }

    final event = AuthUpdateUserPreferencesRequested(
      appLocale: appLocale,
      translationTargetLang: translationTargetLang,
      ttsVoicePreset: ttsVoicePreset,
    );
    try {
      authBloc.add(event);
    } catch (_) {}
  }

  /// Batches all WelcomeSetup selections plus `hasCompletedWelcomeSetup: true`
  /// into one Firestore merge write when the user finishes Welcome Setup.
  static void syncCompletedSetup({
    String? appLocale,
    String? translationTargetLang,
    String? ttsVoicePreset,
    String? skillTier,
    int? placementScore,
    String? buddyNickname,
    String? vowlMascot,
    int starterCoins = 0,
  }) {
    final authBloc = _activeAuthBlocOrNull();
    if (authBloc == null) return;
    if (authBloc.state.status != AuthStatus.authenticated ||
        authBloc.state.user == null) {
      return;
    }

    try {
      authBloc.add(
        AuthUpdateUserPreferencesRequested(
          appLocale: appLocale,
          translationTargetLang: translationTargetLang,
          ttsVoicePreset: ttsVoicePreset,
          hasCompletedWelcomeSetup: true,
          skillTier: skillTier,
          placementScore: placementScore,
          buddyNickname: buddyNickname,
          vowlMascot: vowlMascot,
          starterCoins: starterCoins,
        ),
      );
    } catch (_) {}
  }

  /// Syncs a custom buddy nickname update to Firestore for authenticated users.
  static void syncBuddyNickname(String? buddyNickname, {String? mascotId}) {
    final authBloc = _activeAuthBlocOrNull();
    if (authBloc == null) return;
    if (authBloc.state.status != AuthStatus.authenticated ||
        authBloc.state.user == null) {
      return;
    }
    try {
      authBloc.add(
        AuthUpdateUserPreferencesRequested(
          buddyNickname: buddyNickname,
          clearBuddyNickname: buddyNickname == null,
          buddyNicknameTargetMascotId: mascotId,
        ),
      );
    } catch (_) {}
  }

  static AuthBloc? _activeAuthBlocOrNull() {
    try {
      if (di.sl.isRegistered<AuthBloc>()) {
        return di.sl<AuthBloc>();
      }
    } catch (_) {}
    return null;
  }
}
