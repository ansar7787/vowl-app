import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/translation_monetization_controller.dart';
import 'package:vowl/core/utils/translation_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/widgets/language_selection_bottom_sheet.dart';
import 'package:vowl/core/utils/widgets/translation_download_sheet.dart';
import 'package:vowl/features/daily_words/domain/entities/daily_word.dart';
import 'package:vowl/features/home/presentation/widgets/home_power_word_logic.dart';
import 'package:vowl/features/home/presentation/widgets/home_power_word_parts.dart';

/// Cached on-device translation for a single [DailyWord] in `HomePowerWordCard`.
class PowerWordTranslationData {
  final String wordId;
  final String word;
  final String definition;
  final String example;
  final String? locale;

  const PowerWordTranslationData({
    required this.wordId,
    required this.word,
    required this.definition,
    required this.example,
    this.locale,
  });
}

/// UI bundle carrying optional cached translation state & loading flag.
class PowerWordTranslationUiState {
  final PowerWordTranslationData? data;
  final bool showingTranslated;
  final bool isTranslating;

  const PowerWordTranslationUiState({
    this.data,
    this.showingTranslated = false,
    this.isTranslating = false,
  });
}

/// On-device ML Kit translation and translated voice helpers for `HomePowerWordCard`.
class HomePowerWordTranslateHelper {
  const HomePowerWordTranslateHelper._();

  static Future<PowerWordTranslationData?> translateWord({
    required BuildContext context,
    required DailyWord word,
    required bool isPremium,
  }) async {
    if (!di.sl.isRegistered<TranslationService>()) return null;
    final service = di.sl<TranslationService>();
    try {
      var isConfigured = await service.isLanguageConfigured();
      if (!isConfigured) {
        if (!context.mounted) return null;
        await LanguageSelectionBottomSheet.show(context);
        isConfigured = await service.isLanguageConfigured();
        if (!isConfigured) return null;
      }

      final isDownloaded = await service.isTargetModelDownloaded();
      var permitted = isPremium;
      if (!permitted) {
        if (!context.mounted) return null;
        final gateCompleter = Completer<bool>();
        await TranslationMonetizationController.attemptTranslation(
          context,
          onSuccess: () {
            if (!gateCompleter.isCompleted) gateCompleter.complete(true);
          },
        );
        permitted = gateCompleter.isCompleted
            ? await gateCompleter.future
            : false;
      }
      if (!permitted) return null;

      if (!isDownloaded && context.mounted) {
        await TranslationDownloadSheet.show(
          context,
          service.ensureModelDownloaded(),
        );
      }

      final locale = await service.getTargetLanguageBcpCode();
      if (locale != null && locale.isNotEmpty && di.sl.isRegistered<TtsService>()) {
        unawaited(di.sl<TtsService>().preWarm(locale: locale));
      }

      final clozeSource = HomePowerWordLogic.formatClozePrompt(word);
      final tWord = await service.translate(word.word);
      final tDef = await service.translate(word.definition);
      final tEx = clozeSource.isNotEmpty
          ? await service.translate(clozeSource)
          : '';

      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().success();
      }
      return PowerWordTranslationData(
        wordId: word.id,
        word: tWord,
        definition: tDef,
        example: tEx,
        locale: locale,
      );
    } catch (_) {
      if (context.mounted) {
        CustomSnackBar.show(
          context: context,
          message: context.tr(
            'translation.error',
            fallback: 'Translation failed. Please check connection.',
          ),
          type: CustomSnackBarType.error,
        );
      }
      return null;
    }
  }
}

/// Fixed-height single-row Clean Swiss Bento audio & translation toolbar for
/// `HomePowerWordCard` (`Hear Clue` + unified `Translate` / `Voice | English` control).
class PowerWordActionStrip extends StatelessWidget {
  final bool showWordAudio;
  final bool isTranslating;
  final bool showingTranslated;
  final bool hasTranslation;
  final Color indigoInk;
  final Color emeraldInk;
  final Color defaultInk;
  final VoidCallback onSpeakClue;
  final VoidCallback onSpeakNormal;
  final VoidCallback onSpeakSlow;
  final VoidCallback onToggleTranslate;
  final VoidCallback onSpeakTranslated;

  const PowerWordActionStrip({
    super.key,
    required this.showWordAudio,
    required this.isTranslating,
    required this.showingTranslated,
    required this.hasTranslation,
    required this.indigoInk,
    required this.emeraldInk,
    required this.defaultInk,
    required this.onSpeakClue,
    required this.onSpeakNormal,
    required this.onSpeakSlow,
    required this.onToggleTranslate,
    required this.onSpeakTranslated,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    final translateControl = showingTranslated && hasTranslation
        ? Container(
            constraints: const BoxConstraints(minHeight: 34),
            decoration: BoxDecoration(
              color: tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: emeraldInk.withValues(alpha: 0.45)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  button: true,
                  label: context.tr('home.translated_voice_cta', fallback: 'Voice'),
                  child: InkWell(
                    onTap: onSpeakTranslated,
                    borderRadius: const BorderRadius.horizontal(left: Radius.circular(8)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                      child: Icon(Icons.record_voice_over_rounded, size: 15, color: emeraldInk),
                    ),
                  ),
                ),
                Container(width: 1, height: 14, color: tokens.divider),
                InkWell(
                  onTap: onToggleTranslate,
                  borderRadius: const BorderRadius.horizontal(right: Radius.circular(8)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.translate_rounded, size: 14, color: emeraldInk),
                        const SizedBox(width: 4),
                        Text(
                          context.tr('home.back_to_english_cta', fallback: 'English'),
                          style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700, color: emeraldInk),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          )
        : PowerWordAudioChip(
            icon: Icons.translate_rounded,
            label: isTranslating
                ? context.tr('common.loading', fallback: '...')
                : context.tr('home.translate_cta', fallback: 'Translate'),
            color: defaultInk,
            onTap: onToggleTranslate,
          );

    if (!showWordAudio) {
      return Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          PowerWordAudioChip(
            icon: Icons.volume_up_rounded,
            label: context.tr('home.hear_clue_cta', fallback: 'Hear Clue'),
            color: indigoInk,
            onTap: onSpeakClue,
          ),
          translateControl,
        ],
      );
    }

    final listenChip = PowerWordAudioChip(
      icon: Icons.volume_up_rounded,
      label: context.tr('home.listen_cta', fallback: 'Listen'),
      color: indigoInk,
      onTap: onSpeakNormal,
    );
    final slowChip = PowerWordAudioChip(
      icon: Icons.speed_rounded,
      label: '0.3×',
      color: defaultInk,
      onTap: onSpeakSlow,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final singleRow = constraints.maxWidth >= 250 && scale < 1.35;
        if (singleRow) {
          return Row(
            children: [
              listenChip,
              const SizedBox(width: 6),
              slowChip,
              const Spacer(),
              translateControl,
            ],
          );
        }
        return Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [listenChip, slowChip, translateControl],
        );
      },
    );
  }
}
