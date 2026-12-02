import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';

/// Shared safe TTS helper for Academic Word Learn, Practice, and Mastery screens.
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
}
