import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_tts_helper.dart';

/// Defensive TTS helper for Collocations with budget-device pre-warming.
class CollocationsTtsHelper {
  const CollocationsTtsHelper._();

  /// Pre-warms the native TTS engine non-blockingly for [locale], or the
  /// learner's saved English voice preset when [locale] is null.
  static void preWarm({String? locale}) =>
      VocabularyTtsHelper.preWarm(locale: locale);

  /// Pre-warms the learner's English preset and configured native language voice.
  static Future<void> preWarmConfiguredLanguages() =>
      VocabularyTtsHelper.preWarmConfiguredLanguages();

  /// Stops both [TtsSpeakerButtonWidget] indicators and the active TTS engine.
  static void stopAll() => VocabularyTtsHelper.stopAll();

  /// Speaks [text] on demand after silencing any active speaker button.
  static void speak(String text, {String? locale}) =>
      VocabularyTtsHelper.speak(text, locale: locale);
}
