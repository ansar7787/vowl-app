import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/features/onboarding/data/egg_challenge_loader.dart';
import 'package:vowl/features/onboarding/data/egg_challenge_models.dart';
import 'package:vowl/features/onboarding/domain/placement_engine.dart';

/// Pure utility helpers for audio, haptics, randomization, and placement state
/// transitions used by [EggChallengePage].
abstract final class EggChallengeHelpers {
  static Future<(EggChallengeBundle, SharedPreferences?, bool)> loadStage({
    required EggChallengeBundle fallback,
    required EggChallengeBundle? initialBundle,
  }) async {
    SharedPreferences? prefs;
    var isMuted = false;
    try {
      prefs = await SharedPreferences.getInstance();
      isMuted = !(prefs.getBool('sound_enabled') ?? true);
    } catch (_) {}
    triggerSound(isMuted, (s) => s.precacheEggSounds());
    final bundle = initialBundle ?? await EggChallengeLoader.load();
    return (bundle, prefs, isMuted);
  }

  static Future<void> persistEvaluatedResult({
    required List<RoundPerformance> performances,
    required String glitchBranch,
    required String runeBranch,
  }) {
    final result = PlacementEngine.evaluate(
      rounds: performances,
      glitchBranch: glitchBranch,
      runeBranch: runeBranch,
    );
    return PreAuthOnboardingCache.savePlacementResult(result);
  }

  static T pickFromPool<T>({
    required List<T> pool,
    required String prefKey,
    required String Function(T) idOf,
    required SharedPreferences? prefs,
    required math.Random rng,
  }) {
    if (pool.length <= 1) return pool.first;
    final lastId = prefs?.getString(prefKey);
    final candidates = lastId == null
        ? pool
        : pool.where((item) => idOf(item) != lastId).toList();
    final source = candidates.isNotEmpty ? candidates : pool;
    final picked = source[rng.nextInt(source.length)];
    try {
      unawaited(prefs?.setString(prefKey, idOf(picked)));
    } catch (_) {}
    return picked;
  }

  static List<T> shuffledDifferentOrder<T>(List<T> items, math.Random rng) {
    final copy = List<T>.from(items);
    if (copy.length < 2) return copy;
    for (var attempt = 0; attempt < 10; attempt++) {
      copy.shuffle(rng);
      if (!listEquals(copy, items)) return copy;
    }
    copy.add(copy.removeAt(0));
    return copy;
  }

  static Future<void> speakLine({
    required String text,
    required bool isMuted,
    required VoidCallback onStart,
    required VoidCallback onEnd,
  }) async {
    if (isMuted || text.trim().isEmpty) return;
    try {
      if (!di.sl.isRegistered<TtsService>()) return;
      final tts = di.sl<TtsService>();
      final preset = await TtsVoiceHelper.getSavedPreset();
      final locale = TtsVoiceHelper.resolveLocaleForPreset(preset);
      onStart();
      await tts.speak(
        text,
        locale: locale,
        rate: TtsVoiceHelper.scaleExplicitRate(0.5),
      );
    } catch (_) {
    } finally {
      onEnd();
    }
  }

  static void triggerLightHaptic() {
    try {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().light();
      } else {
        HapticFeedback.lightImpact();
      }
    } catch (_) {}
  }

  static void triggerCrackHaptic(int stage) {
    try {
      if (!di.sl.isRegistered<HapticService>()) return;
      final h = di.sl<HapticService>();
      if (stage <= 1) {
        h.rhythmicTick();
      } else if (stage == 2) {
        h.success();
      } else {
        h.heavy();
      }
    } catch (_) {}
  }

  static void triggerSound(
    bool isMuted,
    Future<void> Function(SoundService sound) action,
  ) {
    if (isMuted) return;
    try {
      if (di.sl.isRegistered<SoundService>()) {
        unawaited(action(di.sl<SoundService>()));
      }
    } catch (_) {}
  }

  static void stopAudio({bool includeSoundService = true}) {
    try {
      if (includeSoundService && di.sl.isRegistered<SoundService>()) {
        di.sl<SoundService>().stopAudio();
      }
      if (di.sl.isRegistered<TtsService>()) {
        di.sl<TtsService>().stop();
      }
    } catch (_) {}
  }

  static String resolveHint(
    BuildContext context,
    String specific,
    String fallbackKey,
  ) {
    final isEn = !di.sl.isRegistered<LocaleService>() ||
        di.sl<LocaleService>().currentLocale.languageCode == 'en';
    return isEn ? specific : context.tr(fallbackKey, fallback: specific);
  }
}
