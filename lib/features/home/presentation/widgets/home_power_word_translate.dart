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
  final String fullExample;
  final String? locale;

  const PowerWordTranslationData({
    required this.wordId,
    required this.word,
    required this.definition,
    required this.example,
    this.fullExample = '',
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
      var locale = await service.getTargetLanguageBcpCode();
      var isConfigured = await service.isLanguageConfigured();
      if (!isConfigured || locale == null || locale.isEmpty || locale == 'en') {
        if (!context.mounted) return null;
        await LanguageSelectionBottomSheet.show(context);
        isConfigured = await service.isLanguageConfigured();
        locale = await service.getTargetLanguageBcpCode();
        if (!isConfigured || locale == null || locale.isEmpty || locale == 'en') {
          return null;
        }
      }

      final isDownloaded = await service.isTargetModelDownloaded();
      var permitted = isPremium;
      if (!permitted) {
        if (!context.mounted) return null;
        final gateCompleter = Completer<bool>();
        void finish(bool value) {
          if (!gateCompleter.isCompleted) gateCompleter.complete(value);
        }

        await TranslationMonetizationController.attemptTranslation(
          context,
          isPremiumOverride: isPremium,
          onSuccess: () => finish(true),
          onCancel: () => finish(false),
        );
        permitted = await gateCompleter.future.timeout(
          const Duration(minutes: 2),
          onTimeout: () => false,
        );
      }
      if (!permitted) return null;

      if (!isDownloaded && context.mounted) {
        await TranslationDownloadSheet.show(
          context,
          service.ensureModelDownloaded(),
        );
      }

      if (locale.isNotEmpty && di.sl.isRegistered<TtsService>()) {
        unawaited(di.sl<TtsService>().preWarm(locale: locale));
      }

      final clozeSource = HomePowerWordLogic.formatClozePrompt(word);
      final rawExample = word.example.trim();
      final tWord = await service.translate(word.word);
      final tDef = await service.translate(word.definition);
      final tEx = clozeSource.isNotEmpty
          ? await service.translate(clozeSource)
          : '';
      final tFullEx = rawExample.isNotEmpty && rawExample != clozeSource
          ? await service.translate(rawExample)
          : tEx;

      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().success();
      }
      return PowerWordTranslationData(
        wordId: word.id,
        word: tWord,
        definition: tDef,
        example: tEx,
        fullExample: tFullEx,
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
/// `HomePowerWordCard`:
/// - Unsolved clue state: 1 compact segmented pill `[🔊 | 🌐 Translate]` / `[🔊 | 🌐 EN]`
/// - Solved word state: `[🔊 Listen]` `[⚡ 0.3×]` + `[🌐 Translate]` / `[🌐 EN]`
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
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isTranslated = showingTranslated && hasTranslation;

    if (!showWordAudio) {
      final accent = isTranslated ? emeraldInk : indigoInk;
      final rightLabel = isTranslated
          ? context.tr('home.back_to_en_short', fallback: 'EN')
          : (isTranslating
                ? context.tr('common.loading', fallback: '...')
                : context.tr('home.translate_cta', fallback: 'Translate'));

      return Container(
        constraints: const BoxConstraints(minHeight: 34),
        decoration: BoxDecoration(
          color: tokens.bentoCompartment,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: isTranslated ? emeraldInk.withValues(alpha: 0.45) : tokens.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              button: true,
              label: context.tr('home.hear_clue_cta', fallback: 'Hear Clue'),
              child: InkWell(
                onTap: onSpeakClue,
                borderRadius: const BorderRadius.horizontal(left: Radius.circular(8)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                  child: Icon(Icons.volume_up_rounded, size: 15, color: accent),
                ),
              ),
            ),
            Container(width: 1, height: 14, color: tokens.divider),
            InkWell(
              onTap: onToggleTranslate,
              borderRadius: const BorderRadius.horizontal(right: Radius.circular(8)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.translate_rounded, size: 14, color: isTranslated ? emeraldInk : defaultInk),
                    const SizedBox(width: 4),
                    Text(
                      rightLabel,
                      style: textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isTranslated ? emeraldInk : defaultInk,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final translateControl = isTranslated
        ? PowerWordAudioChip(
            icon: Icons.translate_rounded,
            label: context.tr('home.back_to_en_short', fallback: 'EN'),
            color: emeraldInk,
            onTap: onToggleTranslate,
          )
        : PowerWordAudioChip(
            icon: Icons.translate_rounded,
            label: isTranslating
                ? context.tr('common.loading', fallback: '...')
                : context.tr('home.translate_cta', fallback: 'Translate'),
            color: defaultInk,
            onTap: onToggleTranslate,
          );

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
        final singleRow = constraints.maxWidth >= 270 && scale < 1.35;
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
