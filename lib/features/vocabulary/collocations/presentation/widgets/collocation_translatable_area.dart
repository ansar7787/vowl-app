import 'package:flutter/material.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/controllers/collocations_tts_helper.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_translatable_area.dart';

/// Callback signature for custom or test-injected translation triggers.
typedef CollocationTranslationRunner = VocabularyTranslationRunner;

/// Thin wrapper around [VocabularyTranslatableArea] for Collocations.
class CollocationTranslatableArea extends StatelessWidget {
  final String textToTranslate;
  final Object? resetKey;
  final Color primaryColor;
  final double buttonSize;
  final EdgeInsetsGeometry? bannerMargin;
  final CollocationTranslationRunner? translationRunnerOverride;
  final Widget Function(
    BuildContext context,
    Widget translateAction,
    Widget? translatedBanner,
  )
  builder;

  const CollocationTranslatableArea({
    super.key,
    required this.textToTranslate,
    this.resetKey,
    required this.primaryColor,
    this.buttonSize = 18,
    this.bannerMargin,
    this.translationRunnerOverride,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    return VocabularyTranslatableArea(
      textToTranslate: textToTranslate,
      resetKey: resetKey,
      primaryColor: primaryColor,
      buttonSize: buttonSize,
      bannerMargin: bannerMargin,
      translationRunnerOverride: translationRunnerOverride,
      onPreWarmLocale: (locale) =>
          CollocationsTtsHelper.preWarm(locale: locale),
      onStopAudio: CollocationsTtsHelper.stopAll,
      translateTooltip: context.tr(
        'collocations_ui.translate_tooltip',
        fallback: 'Translate',
      ),
      backToEnglishSemantic: context.tr(
        'collocations_ui.back_to_en',
        fallback: 'Back to English',
      ),
      showTranslationSemantic: context.tr(
        'collocations_ui.show_translation',
        fallback: 'Show translation',
      ),
      shortEnglishLabel: context.tr('collocations_ui.short_en', fallback: 'EN'),
      translatedBadgeLabel: context.tr(
        'collocations_ui.translated_badge',
        fallback: 'Translated',
      ),
      originalEnglishLabel: context.tr(
        'collocations_ui.original_en',
        fallback: 'Original (EN)',
      ),
      builder: builder,
    );
  }
}
