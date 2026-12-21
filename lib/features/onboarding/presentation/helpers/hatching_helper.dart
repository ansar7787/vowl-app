import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/utils/injection_container.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/translation_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/core/utils/user_preferences_sync.dart';
import 'package:vowl/core/utils/welcome_setup_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/onboarding/domain/placement_engine.dart';

/// Stateless TTS, audio, and preference sync utilities for [HatchingPage].
abstract final class HatchingHelper {
  static bool isAuthenticated(BuildContext context) {
    try {
      return context.read<AuthBloc>().state.status == AuthStatus.authenticated;
    } catch (_) {
      try {
        return sl.isRegistered<AuthBloc>() &&
            sl<AuthBloc>().state.status == AuthStatus.authenticated;
      } catch (_) {
        return false;
      }
    }
  }

  static Future<void> preWarmTts() async {
    try {
      if (!sl.isRegistered<TtsService>()) return;
      final locale = sl.isRegistered<LocaleService>()
          ? sl<LocaleService>().currentLocale
          : const Locale('en');
      final nonEn = TtsVoiceHelper.canonicalNonEnglishLocale(
        locale.languageCode,
      );
      if (nonEn != null) {
        await sl<TtsService>().preWarm(locale: nonEn);
      } else {
        final preset = await TtsVoiceHelper.getSavedPreset();
        await sl<TtsService>().preWarm(
          locale: TtsVoiceHelper.resolveLocaleForPreset(preset),
          preset: preset,
        );
      }
    } catch (_) {}
  }

  static void triggerSound(Future<void> Function(SoundService sound) action) {
    try {
      final prefs = sl.isRegistered<SharedPreferences>()
          ? sl<SharedPreferences>()
          : null;
      if (!(prefs?.getBool('sound_enabled') ?? true)) return;
      if (sl.isRegistered<SoundService>()) unawaited(action(sl<SoundService>()));
    } catch (_) {}
  }

  static String buildIntroMessage(
    BuildContext context, {
    required SkillTier skillTier,
    required String userName,
    required String buddyName,
  }) {
    return context.tr(
      'hatching.companion_greeting',
      fallback:
          "Hi $userName! I'm $buddyName, your Vowl companion. Let's build your English step by step!",
      args: [userName, buddyName],
    );
  }

  static Future<void> speakIntro({
    required BuildContext context,
    required String intro,
    required VoidCallback onStart,
    required VoidCallback onEnd,
  }) async {
    final prefs = sl.isRegistered<SharedPreferences>()
        ? sl<SharedPreferences>()
        : null;
    if (!(prefs?.getBool('sound_enabled') ?? true)) return;
    try {
      if (!sl.isRegistered<TtsService>()) return;
      final tts = sl<TtsService>();
      final locale = sl.isRegistered<LocaleService>()
          ? sl<LocaleService>().currentLocale
          : const Locale('en');
      final nonEn = TtsVoiceHelper.canonicalNonEnglishLocale(
        locale.languageCode,
      );
      final ttsLang = nonEn ??
          TtsVoiceHelper.resolveLocaleForPreset(
            await TtsVoiceHelper.getSavedPreset(),
          );
      onStart();
      await tts.speak(
        intro.replaceAll('—', ', '),
        locale: ttsLang,
        rate: TtsVoiceHelper.scaleExplicitRate(0.5),
      );
    } catch (e) {
      if (kDebugMode) debugPrint('HatchingHelper TTS error: $e');
    } finally {
      onEnd();
    }
  }

  static Future<void> completeAndSync({
    required bool isAuthenticated,
    required SkillTier skillTier,
    required String? buddyNickname,
    required String matchedMascotId,
    required int starterCoins,
  }) async {
    await PreAuthOnboardingCache.markHatchingCompleted();
    await WelcomeSetupService.completeSetup();
    if (!isAuthenticated) return;
    try {
      final localeService = sl.isRegistered<LocaleService>()
          ? sl<LocaleService>()
          : null;
      final translationService = sl.isRegistered<TranslationService>()
          ? sl<TranslationService>()
          : TranslationService();
      final configuredLang = await translationService
          .getConfiguredLanguageName();
      final targetBcp = TranslationService.bcpCodeForLanguageName(
        configuredLang,
      );
      final preset = await TtsVoiceHelper.getSavedPreset();
      UserPreferencesSync.syncCompletedSetup(
        appLocale: localeService?.currentLocale.languageCode,
        translationTargetLang: targetBcp,
        ttsVoicePreset: preset.id,
        skillTier: skillTier.id,
        placementScore: PreAuthOnboardingCache.placementScoreCached,
        buddyNickname: buddyNickname,
        vowlMascot: matchedMascotId,
        starterCoins: starterCoins,
      );
      await PreAuthOnboardingCache.clear(markSyncedIfHatched: true);
    } catch (_) {}
  }
}
