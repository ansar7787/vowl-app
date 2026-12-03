import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_tts_helper.dart';

/// Defensive TTS helper for Context Clues with budget-device pre-warming.
class ContextCluesTtsHelper {
  const ContextCluesTtsHelper._();

  /// Pre-warms the native TTS engine non-blockingly for [locale] (or the
  /// learner's saved English voice preset when [locale] is null).
  static void preWarm({String? locale}) =>
      VocabularyTtsHelper.preWarm(locale: locale);

  /// Pre-warms the learner's English voice preset and saved native language voice.
  static Future<void> preWarmConfiguredLanguages() =>
      VocabularyTtsHelper.preWarmConfiguredLanguages();

  /// Stops active speaker button indicators and the TTS engine.
  static void stopAll() => VocabularyTtsHelper.stopAll();

  /// Speaks [text] on demand after silencing any active speaker button.
  static void speak(String text, {String? locale}) =>
      VocabularyTtsHelper.speak(text, locale: locale);
}
