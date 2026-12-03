import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/controllers/context_clues_tts_helper.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_translatable_area.dart';

/// Optional test/override translation runner returning translated text and BCP code.
typedef ContextCluesTranslationRunner = VocabularyTranslationRunner;

/// Thin wrapper around [VocabularyTranslatableArea] for Context Clues.
class ContextCluesTranslatableArea extends StatelessWidget {
  final String textToTranslate;
  final Color primaryColor;
  final double buttonSize;
  final EdgeInsetsGeometry? bannerMargin;
  final ContextCluesTranslationRunner? translationRunnerOverride;
  final Widget Function(
    BuildContext context,
    Widget translateAction,
    Widget? translatedBanner,
  )
  builder;

  const ContextCluesTranslatableArea({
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
      bannerRadius: 14.r,
      bodyTextHeight: 1.45,
      showTtsWhenLocaleMissing: true,
      translationRunnerOverride: translationRunnerOverride,
      onPreWarmLocale: (locale) =>
          ContextCluesTtsHelper.preWarm(locale: locale),
      onStopAudio: ContextCluesTtsHelper.stopAll,
      builder: builder,
    );
  }
}
