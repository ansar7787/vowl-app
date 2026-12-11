import 'dart:async';

import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/translation_service.dart';
import 'package:vowl/core/utils/tts_service.dart';

/// Shared defensive TTS helper for 3-phase Learn, Practice, and Mastery screens
/// with budget-device voice pre-warming and non-overlapping speaker playback.
class PhaseTtsHelper {
  const PhaseTtsHelper._();

  /// Safely resolves the registered [TtsService] instance if available.
  static TtsService? resolve() {
    try {
      return di.sl.isRegistered<TtsService>() ? di.sl<TtsService>() : null;
    } catch (_) {
      return null;
    }
  }

  /// Pre-warms the native TTS engine non-blockingly for [locale], or the
  /// learner's saved English voice preset when [locale] is null or empty.
  static void preWarm({String? locale}) {
    try {
      final service = resolve();
      if (service == null) return;
      final normalized = locale?.trim();
      final Future<void> future =
          (normalized != null && normalized.isNotEmpty)
          ? service.preWarm(locale: normalized)
          : service.preWarm();
      unawaited(future.catchError((_) {}));
    } catch (_) {}
  }

  /// Pre-warms the learner's English preset and configured native language voice.
  static Future<void> preWarmConfiguredLanguages() async {
    final service = resolve();
    if (service == null) return;
    preWarm();
    try {
      final targetBcp = await TranslationService().getTargetLanguageBcpCode();
      final clean = targetBcp?.trim();
      if (clean != null &&
          clean.isNotEmpty &&
          !clean.toLowerCase().startsWith('en')) {
        await service.preWarm(locale: clean);
        await service.preWarm();
      }
    } catch (_) {}
  }

  /// Stops active [TtsSpeakerButtonWidget] indicators and optionally the
  /// underlying [TtsService] engine.
  static void stopAll({bool stopService = false}) {
    try {
      unawaited(TtsSpeakerButtonWidget.stopAll().catchError((_) {}));
    } catch (_) {}
    if (!stopService) return;
    try {
      final future = resolve()?.stop();
      if (future != null) {
        unawaited(future.catchError((_) {}));
      }
    } catch (_) {}
  }

  /// Speaks [text] on demand after silencing any active speaker button.
  static void speak(String text, {String? locale, double? rate}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    stopAll();
    try {
      final service = resolve();
      if (service == null) return;
      final cleanLocale = locale?.trim();
      final Future<void> future =
          (cleanLocale != null && cleanLocale.isNotEmpty)
          ? service.speak(trimmed, locale: cleanLocale, rate: rate)
          : service.speak(trimmed, rate: rate);
      unawaited(future.catchError((_) {}));
    } catch (_) {}
  }
}
