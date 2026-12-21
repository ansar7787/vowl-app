import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/speech_service.dart';
import 'package:vowl/core/utils/translation_service.dart';
import 'package:vowl/core/utils/tts_service.dart';

/// Audio, dictation, and clipboard actions for [TranslateScreen].
abstract final class TranslateActionsHelper {
  static void hapticLight() {
    try {
      if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().light();
    } catch (_) {}
  }

  static void stopAudioAndSpeech() {
    if (di.sl.isRegistered<TtsService>()) di.sl<TtsService>().stop();
    if (di.sl.isRegistered<SpeechService>()) di.sl<SpeechService>().cancel();
  }

  static Future<void> toggleMic({
    required bool Function() isMounted,
    required ValueNotifier<bool> isListening,
    required TextEditingController inputController,
    required FocusNode focusNode,
    required String sourceLang,
    required ValueChanged<String> onPartialResult,
    required VoidCallback onFinalResult,
  }) async {
    if (!di.sl.isRegistered<SpeechService>()) return;
    final speech = di.sl<SpeechService>();
    if (isListening.value) {
      await speech.stop();
      if (isMounted()) isListening.value = false;
      return;
    }
    focusNode.unfocus();
    final ready = await speech.initializeStt();
    if (!ready || !isMounted()) return;

    final bcp = TranslationService.bcpCodeForLanguageName(sourceLang) ?? 'en';
    isListening.value = true;
    await speech.listen(
      localeId: bcp,
      onResult: (candidates, isFinal) {
        if (!isMounted() || candidates.isEmpty) return;
        final phrase = candidates.first;
        inputController.text = phrase;
        inputController.selection = TextSelection.collapsed(
          offset: phrase.length,
        );
        if (isFinal) {
          onFinalResult();
        } else {
          onPartialResult(phrase);
        }
      },
      onDone: () {
        if (isMounted()) {
          isListening.value = false;
          if (inputController.text.trim().isNotEmpty) onFinalResult();
        }
      },
    );
  }

  static Future<void> speakText({
    required bool Function() isMounted,
    required String text,
    required String languageName,
    required ValueNotifier<bool> activeFlag,
    required ValueNotifier<bool> otherFlag,
  }) async {
    if (text.trim().isEmpty || !di.sl.isRegistered<TtsService>()) return;
    final tts = di.sl<TtsService>();
    otherFlag.value = false;
    if (activeFlag.value) {
      await tts.stop();
      if (isMounted()) activeFlag.value = false;
      return;
    }
    final locale = TranslationService.bcpCodeForLanguageName(languageName) ?? 'en-US';
    activeFlag.value = true;
    try {
      await tts.speak(text, locale: locale);
    } finally {
      if (isMounted()) activeFlag.value = false;
    }
  }

  static Future<void> pasteClipboard({
    required bool Function() isMounted,
    required TextEditingController controller,
    required ValueChanged<String> onChanged,
  }) async {
    final data = await Clipboard.getData('text/plain');
    final pasted = data?.text ?? '';
    if (pasted.isEmpty || !isMounted()) return;
    controller.text = pasted;
    controller.selection = TextSelection.collapsed(offset: pasted.length);
    onChanged(pasted);
    hapticLight();
  }

  static Future<void> copyTranslation(
    BuildContext context,
    String translatedText,
  ) async {
    await Clipboard.setData(ClipboardData(text: translatedText));
    if (!context.mounted) return;
    CustomSnackBar.show(
      context: context,
      message: context.tr('translation.copied', fallback: 'Translation copied!'),
      type: CustomSnackBarType.success,
    );
  }
}
