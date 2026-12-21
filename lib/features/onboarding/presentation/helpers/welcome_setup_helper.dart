import 'dart:async';
import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/core/utils/translation_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/core/utils/user_preferences_sync.dart';
import 'package:vowl/core/utils/welcome_setup_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Stateless coordination helpers for [WelcomeSetupPage].
abstract final class WelcomeSetupHelper {
  static LocaleService? get localeService =>
      di.sl.isRegistered<LocaleService>() ? di.sl<LocaleService>() : null;

  static void triggerLightHaptic() {
    try {
      if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().light();
    } catch (_) {}
  }

  static Future<void> stopActiveVoice() async {
    try {
      if (di.sl.isRegistered<TtsService>()) await di.sl<TtsService>().stop();
    } catch (_) {}
  }

  static Future<void> autoDetectAppLocaleIfUnset() async {
    final service = localeService;
    if (service == null) return;
    if (await WelcomeSetupService.hasSavedAppLocale()) return;
    final detected = WelcomeSetupService.detectSupportedLocale(
      PlatformDispatcher.instance.locale,
    );
    if (detected.locale.languageCode != service.currentLocale.languageCode) {
      await service.setLocale(detected.locale, syncRemote: false);
    }
  }

  static Future<String?> loadTranslationLanguage() async {
    try {
      final service = di.sl.isRegistered<TranslationService>()
          ? di.sl<TranslationService>()
          : TranslationService();
      return await service.getConfiguredLanguageName();
    } catch (_) {
      return null;
    }
  }

  static bool isAuthenticated(BuildContext context) {
    try {
      return context.read<AuthBloc>().state.status == AuthStatus.authenticated;
    } catch (_) {
      try {
        return di.sl.isRegistered<AuthBloc>() &&
            di.sl<AuthBloc>().state.status == AuthStatus.authenticated;
      } catch (_) {
        return false;
      }
    }
  }

  static bool shouldSkipHatchingForReturningUser(bool explicitReturning) {
    if (explicitReturning) return true;
    try {
      if (di.sl.isRegistered<AuthBloc>()) {
        final user = di.sl<AuthBloc>().state.user;
        if (user != null &&
            (user.totalLevelsCompleted > 0 || user.totalExp > 0)) {
          return true;
        }
      }
      if (di.sl.isRegistered<FirebaseAuth>()) {
        final fbUser = di.sl<FirebaseAuth>().currentUser;
        if (WelcomeSetupService.isReturningAccountTimestamps(
          creationTime: fbUser?.metadata.creationTime,
          lastSignInTime: fbUser?.metadata.lastSignInTime,
        )) {
          return true;
        }
      }
    } catch (_) {}
    return false;
  }

  static Future<String> persistAndPrewarm({
    required String rawNickname,
    required String fallbackUserName,
    required String? translationLangName,
    required TtsVoicePreset voicePreset,
  }) async {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().success();
      } else {
        HapticFeedback.lightImpact();
      }
    } catch (_) {}

    await WelcomeSetupService.completeSetup();
    final enteredNick = rawNickname.replaceAll(RegExp(r'\s+'), ' ').trim();
    await PreAuthOnboardingCache.saveUserNickname(
      enteredNick.isNotEmpty ? enteredNick : null,
    );

    final targetBcp = TranslationService.bcpCodeForLanguageName(
      translationLangName,
    );
    UserPreferencesSync.syncCompletedSetup(
      appLocale: localeService?.currentLocale.languageCode,
      translationTargetLang: targetBcp,
      ttsVoicePreset: voicePreset.id,
    );
    if (di.sl.isRegistered<TtsService>()) {
      unawaited(di.sl<TtsService>().preWarm(preset: voicePreset));
    }
    if (di.sl.isRegistered<TranslationService>()) {
      unawaited(
        di.sl<TranslationService>().preDownloadConfiguredModelIfNeeded(),
      );
    }
    return enteredNick.isNotEmpty ? enteredNick : fallbackUserName;
  }
}
