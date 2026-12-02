import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';

/// Shared safe TTS and haptic helpers for Academic Word screens.
abstract final class AcademicWordTts {
  static void speak(String text) {
    if (text.trim().isEmpty || !di.sl.isRegistered<TtsService>()) return;
    try {
      di.sl<TtsService>().speak(text);
    } catch (_) {}
  }

  static void stop() {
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
