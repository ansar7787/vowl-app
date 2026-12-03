import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_tts_helper.dart';

/// Shared safe TTS (including budget-device pre-warming) and haptic helpers.
abstract final class AcademicWordTts {
  static void preWarm({String locale = 'en-US'}) =>
      VocabularyTtsHelper.preWarm(locale: locale);

  static void speak(String text) => VocabularyTtsHelper.speak(text);

  static void stop() => VocabularyTtsHelper.stopAll(stopService: true);

  static void hapticSelection() {
    if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().selection();
  }

  static void hapticOutcome(bool passed) {
    if (!di.sl.isRegistered<HapticService>()) return;
    passed ? di.sl<HapticService>().success() : di.sl<HapticService>().error();
  }
}
