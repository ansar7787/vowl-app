import 'package:flutter/material.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/translation_monetization_controller.dart';
import 'package:vowl/core/utils/translation_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/widgets/language_selection_bottom_sheet.dart';
import 'package:vowl/core/utils/widgets/translation_download_sheet.dart';
import 'package:vowl/features/daily_words/data/services/daily_words_service.dart';
import 'package:vowl/features/daily_words/domain/entities/daily_word.dart';
import 'package:vowl/features/daily_words/presentation/widgets/daily_words_gate_sheet.dart';

/// Stateless TTS, cap-gating, and translation helpers for [DailyWordsScreen].
abstract final class DailyWordsHelper {
  static int resolveInitialCap({
    required DailyWordsService service,
    required bool isPremium,
    required bool isSessionDone,
    required int currentIndex,
  }) {
    final cap = (service.unlockedWordLimitToday - 1).clamp(4, 9);
    if (isPremium || service.isTodayCompleted || isSessionDone || currentIndex >= 9) {
      return 9;
    }
    if (currentIndex >= 7) return cap > 8 ? cap : 8;
    if (currentIndex >= 5) return cap > 6 ? cap : 6;
    return cap;
  }

  static Future<bool> ensureGateUnlocked(
    BuildContext context, {
    required int currentIndex,
    required bool isPremium,
    required ValueNotifier<int> unlockedUpToIndex,
  }) async {
    if (isPremium) return true;
    final gate = currentIndex == 4 && unlockedUpToIndex.value < 6
        ? (1, 6)
        : (currentIndex == 6 && unlockedUpToIndex.value < 8
              ? (2, 8)
              : (currentIndex == 8 && unlockedUpToIndex.value < 9 ? (3, 9) : null));
    if (gate == null) return true;
    final unlocked = await DailyWordsGateSheet.show(context, gateStep: gate.$1);
    if (unlocked) unlockedUpToIndex.value = gate.$2;
    return unlocked;
  }

  static Future<void> speakWord(
    String text, {
    String? locale,
    double? rate,
  }) async {
    if (text.trim().isEmpty || !di.sl.isRegistered<TtsService>()) return;
    try {
      final tts = di.sl<TtsService>();
      await tts.stop();
      await tts.speak(
        text,
        locale: locale,
        rate: rate,
      );
    } catch (_) {}
  }

  static Future<void> translateWordCard({
    required BuildContext context,
    required DailyWord word,
    required bool isAlreadyUnlocked,
    required ValueNotifier<bool> translationUnlocked,
    required ValueNotifier<bool> isTranslating,
    required ValueNotifier<String?> translatedWord,
    required ValueNotifier<String?> translatedDefinition,
    required ValueNotifier<String?> translatedExample,
    required ValueChanged<String> onTargetLocaleResolved,
  }) async {
    if (isTranslating.value || translatedWord.value != null) return;
    final service = di.sl.isRegistered<TranslationService>()
        ? di.sl<TranslationService>()
        : TranslationService();

    void executeTranslation() async {
      if (!context.mounted) return;
      var targetBcp = await service.getTargetLanguageBcpCode();
      if (!await service.isLanguageConfigured() || targetBcp == null || targetBcp.isEmpty || targetBcp == 'en') {
        if (!context.mounted) return;
        final picked = await LanguageSelectionBottomSheet.show(context);
        if (picked == null || !context.mounted) return;
        targetBcp = await service.getTargetLanguageBcpCode();
        if (targetBcp == null || targetBcp.isEmpty || targetBcp == 'en') return;
      }
      if (!await service.isTargetModelDownloaded()) {
        if (!context.mounted) return;
        await TranslationDownloadSheet.show(
          context,
          service.ensureModelDownloaded(),
        );
        if (!context.mounted) return;
        if (!await service.isTargetModelDownloaded()) return;
      }

      isTranslating.value = true;
      try {
        final targetBcp = await service.getTargetLanguageBcpCode();
        if (targetBcp != null && targetBcp.isNotEmpty) {
          onTargetLocaleResolved(targetBcp);
        }
        final results = await Future.wait([
          service.translate(word.word),
          service.translate(word.definition),
          service.translate(word.example),
        ]);
        translatedWord.value = results[0];
        translatedDefinition.value = results[1];
        translatedExample.value = results[2];
      } catch (_) {
        if (context.mounted) {
          CustomSnackBar.show(
            context: context,
            message: context.tr(
              'translation.error_failed',
              fallback: 'Could not translate right now.',
            ),
            type: CustomSnackBarType.error,
          );
        }
      } finally {
        isTranslating.value = false;
      }
    }

    if (isAlreadyUnlocked) {
      executeTranslation();
      return;
    }

    await TranslationMonetizationController.attemptTranslation(
      context,
      onSuccess: () {
        translationUnlocked.value = true;
        executeTranslation();
      },
    );
  }
}
