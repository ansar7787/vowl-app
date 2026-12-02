import 'dart:async';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';

/// Shared safe TTS (including budget-device pre-warming) and haptic helpers.
abstract final class AcademicWordTts {
  static void preWarm({String locale = 'en-US'}) {
    if (!di.sl.isRegistered<TtsService>()) return;
    try {
      unawaited(di.sl<TtsService>().preWarm(locale: locale));
    } catch (_) {}
  }

  static void speak(String text) {
    if (text.trim().isEmpty || !di.sl.isRegistered<TtsService>()) return;
    try {
      TtsSpeakerButtonWidget.stopAll();
      di.sl<TtsService>().speak(text);
    } catch (_) {}
  }

  static void stop() {
    try {
      TtsSpeakerButtonWidget.stopAll();
    } catch (_) {}
    if (!di.sl.isRegistered<TtsService>()) return;
    try {
      di.sl<TtsService>().stop();
    } catch (_) {}
  }

  static void hapticSelection() {
    if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().selection();
  }

  static void hapticOutcome(bool passed) {
    if (!di.sl.isRegistered<HapticService>()) return;
    passed ? di.sl<HapticService>().success() : di.sl<HapticService>().error();
  }
}
