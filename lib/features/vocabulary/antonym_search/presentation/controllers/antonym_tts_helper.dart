import 'dart:async';

import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/translation_service.dart';
import 'package:vowl/core/utils/tts_service.dart';

/// Defensive TTS helper for Antonym Search with budget-device pre-warming.
///
/// Pre-warms both the English voice and any configured native-language locale
/// asynchronously so budget devices avoid first-tap synthesis stalls, and
/// stops overlapping speakers cleanly when switching languages or screens.
class AntonymTtsHelper {
  const AntonymTtsHelper._();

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
      if (normalized != null && normalized.isNotEmpty) {
        unawaited(service.preWarm(locale: normalized));
      } else {
        unawaited(service.preWarm());
      }
    } catch (_) {}
  }

  /// Pre-warms the learner's English preset and configured native language voice.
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

  /// Stops both [TtsSpeakerButtonWidget] indicators and the active TTS engine.
  static void stopAll() {
    try {
      unawaited(TtsSpeakerButtonWidget.stopAll());
    } catch (_) {}
  }

  /// Speaks [text] on demand after silencing any active speaker button.
  static void speak(String text, {String? locale}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    try {
      unawaited(TtsSpeakerButtonWidget.stopAll());
    } catch (_) {}
    try {
      final service = _resolve();
      if (service == null) return;
      if (locale != null && locale.isNotEmpty) {
        unawaited(service.speak(trimmed, locale: locale));
      } else {
        unawaited(service.speak(trimmed));
      }
    } catch (_) {}
  }
}
