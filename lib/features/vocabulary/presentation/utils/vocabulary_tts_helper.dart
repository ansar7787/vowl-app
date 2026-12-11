import 'package:vowl/core/presentation/phases/phase_tts_helper.dart';
import 'package:vowl/core/utils/tts_service.dart';

/// Shared defensive TTS helper for Vocabulary games.
///
/// Delegates directly to [PhaseTtsHelper].
class VocabularyTtsHelper {
  const VocabularyTtsHelper._();

  static TtsService? resolve() => PhaseTtsHelper.resolve();

  static void preWarm({String? locale}) =>
      PhaseTtsHelper.preWarm(locale: locale);

  static Future<void> preWarmConfiguredLanguages() =>
      PhaseTtsHelper.preWarmConfiguredLanguages();

  static void stopAll({bool stopService = false}) =>
      PhaseTtsHelper.stopAll(stopService: stopService);

  static void speak(String text, {String? locale}) =>
      PhaseTtsHelper.speak(text, locale: locale);
}
