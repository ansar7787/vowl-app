import 'package:vowl/features/vocabulary/presentation/utils/vocabulary_tts_helper.dart';

/// Defensive wrapper around the DI-registered [TtsService] singleton.
class SynonymTtsHelper {
  const SynonymTtsHelper._();

  /// Pre-warms the native TTS engine non-blockingly for [locale].
  static void preWarm({String? locale = 'en-US'}) {
    final normalized = locale?.trim();
    VocabularyTtsHelper.preWarm(
      locale: (normalized != null && normalized.isNotEmpty)
          ? normalized
          : 'en-US',
    );
  }

  static void stopAll() => VocabularyTtsHelper.stopAll(stopService: true);

  static void speak(String text, {String? locale}) =>
      VocabularyTtsHelper.speak(text, locale: locale);
}
