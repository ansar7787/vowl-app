import 'package:flutter/material.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_tts_helper.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_translatable_area.dart';

/// Callback signature for custom or test-injected translation triggers.
typedef AntonymTranslationRunner = VocabularyTranslationRunner;

/// Thin wrapper around [VocabularyTranslatableArea] for Antonym Search.
class AntonymTranslatableArea extends StatelessWidget {
  final String textToTranslate;
  final Color primaryColor;
  final double buttonSize;
  final EdgeInsetsGeometry? bannerMargin;
  final AntonymTranslationRunner? translationRunnerOverride;
  final Widget Function(
    BuildContext context,
    Widget translateAction,
    Widget? translatedBanner,
  )
  builder;

  const AntonymTranslatableArea({
    super.key,
    required this.textToTranslate,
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
      primaryColor: primaryColor,
      buttonSize: buttonSize,
      bannerMargin: bannerMargin,
      translationRunnerOverride: translationRunnerOverride,
      onPreWarmLocale: (locale) => AntonymTtsHelper.preWarm(locale: locale),
      onStopAudio: AntonymTtsHelper.stopAll,
      builder: builder,
    );
  }
}
