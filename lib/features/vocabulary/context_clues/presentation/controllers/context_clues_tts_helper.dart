import 'dart:async';

import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/translation_service.dart';
import 'package:vowl/core/utils/tts_service.dart';

/// Defensive TTS helper for Context Clues with budget-device pre-warming.
///
/// Pre-warms both the English voice preset and the user's configured native
/// language voice asynchronously so budget phones avoid first-tap synthesis
/// delays when switching between English and translated audio.
class ContextCluesTtsHelper {
  const ContextCluesTtsHelper._();

  static TtsService? _resolve() {
    try {
      return di.sl.isRegistered<TtsService>() ? di.sl<TtsService>() : null;
    } catch (_) {
      return null;
    }
  }

  /// Pre-warms the native TTS engine non-blockingly for [locale] (or the
  /// learner's saved English voice preset when [locale] is null).
  static void preWarm({String? locale}) {
    try {
      final service = _resolve();
      if (service == null) return;
      final normalized = locale?.trim();
      final Future<void> future = (normalized != null && normalized.isNotEmpty)
          ? service.preWarm(locale: normalized)
          : service.preWarm();
      unawaited(future.catchError((_) {}));
    } catch (_) {}
  }

  /// Pre-warms the learner's English voice preset and saved native language voice.
  static Future<void> preWarmConfiguredLanguages() async {
    final service = _resolve();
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

  /// Stops active speaker button indicators and the TTS engine.
  static void stopAll() {
    try {
      unawaited(TtsSpeakerButtonWidget.stopAll().catchError((_) {}));
    } catch (_) {}
  }

  /// Speaks [text] on demand after silencing any active speaker button.
  static void speak(String text, {String? locale}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    try {
      final service = _resolve();
      if (service == null) return;
      stopAll();
      final cleanLocale = locale?.trim();
      final Future<void> future =
          (cleanLocale != null && cleanLocale.isNotEmpty)
          ? service.speak(trimmed, locale: cleanLocale)
          : service.speak(trimmed);
      unawaited(future.catchError((_) {}));
    } catch (_) {}
  }
}
