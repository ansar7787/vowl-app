import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_translatable_area.dart';
import 'package:vowl/features/vocabulary/synonym_search/presentation/controllers/synonym_tts_helper.dart';
import 'package:vowl/features/vocabulary/synonym_search/presentation/widgets/synonym_ui_tokens.dart';

/// Thin wrapper around [VocabularyTranslatableArea] for Synonym Search.
class SynonymTranslatableArea extends StatelessWidget {
  final String textToTranslate;
  final Color primaryColor;
  final double buttonSize;
  final Widget Function(
    BuildContext context,
    Widget translateAction,
    Widget? translatedBanner,
  )
  builder;

  const SynonymTranslatableArea({
    super.key,
    required this.textToTranslate,
    required this.primaryColor,
    this.buttonSize = 18,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return VocabularyTranslatableArea(
      textToTranslate: textToTranslate,
      primaryColor: primaryColor,
      buttonSize: buttonSize,
      bannerMargin: EdgeInsets.only(top: 8.h),
      bannerPadding: SynonymUiTokens.innerPanelPadding,
      bannerRadius: SynonymUiTokens.controlRadius,
      badgeRadius: SynonymUiTokens.badgeRadius,
      pillIconSize: 12.sp,
      bannerLeadingIconSize: 15.sp,
      badgeBgAlphaDark: 0.24,
      bannerBgAlphaDark: 0.16,
      bannerBgAlphaLight: 0.07,
      bodyTextStyle: SynonymUiTokens.supportBody(
        color: SynonymUiTokens.primaryText(isDark),
      ),
      badgeLabelStyle: SynonymUiTokens.badgeLabel(
        color: isDark ? AppColors.slate50 : primaryColor,
        fontWeight: FontWeight.w600,
      ),
      originalLabelStyle: SynonymUiTokens.badgeLabel(
        color: isDark ? AppColors.slate200 : primaryColor,
        fontWeight: FontWeight.w600,
      ),
      onPreWarmLocale: (locale) =>
          SynonymTtsHelper.preWarm(locale: locale ?? 'en-US'),
      onStopAudio: SynonymTtsHelper.stopAll,
      builder: builder,
    );
  }
}
