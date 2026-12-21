import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import 'package:vowl/features/elite_mastery/presentation/widgets/elite_translate_bar.dart';

/// Shared Practice-phase hint banner across all 4 Elite Mastery games,
/// supporting adaptive Light/Dark/Midnight surfaces, optional leading icon,
/// and inline native-language translation.
class ElitePracticeHintBanner extends StatelessWidget {
  final String hint;
  final BoxDecoration? decoration;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final bool showIcon;
  final Color? iconColor;
  final double iconSize;
  final TextStyle? textStyle;
  final Color? translateAccentColor;
  final String? translateLabel;
  final Key? translateKey;
  final Key? translateButtonKey;
  final Key? translateToggleKey;
  final String? backToEnglishLabel;
  final String? showTranslationLabel;
  final double? translateMinTouchTarget;
  final double? translateBodyFontSize;
  final EdgeInsetsGeometry? translateButtonPadding;
  final double translateTopSpacing;

  const ElitePracticeHintBanner({
    super.key = const Key('practice_hint_banner'),
    required this.hint,
    this.decoration,
    this.padding,
    this.margin,
    this.showIcon = true,
    this.iconColor,
    this.iconSize = 16,
    this.textStyle,
    this.translateAccentColor,
    this.translateLabel,
    this.translateKey,
    this.translateButtonKey = const Key('practice_hint_translate_button'),
    this.translateToggleKey,
    this.backToEnglishLabel,
    this.showTranslationLabel,
    this.translateMinTouchTarget = 48,
    this.translateBodyFontSize,
    this.translateButtonPadding,
    this.translateTopSpacing = 4,
  });

  @override
  Widget build(BuildContext context) {
    if (hint.trim().isEmpty) return const SizedBox.shrink();
    final defaultInk = ElitePhaseHelper.accentInk(
      context,
      CategoryColors.accessibleAccent(
        CategoryColors.eliteMastery,
        isDark: true,
      ),
      CategoryColors.eliteMasteryDark,
    );
    final resolvedIconColor = iconColor ?? defaultInk;
    final resolvedTranslateAccent = translateAccentColor ?? resolvedIconColor;

    final body = Text(
      hint,
      softWrap: true,
      style:
          textStyle ??
          TextStyle(
            fontFamily: 'Outfit',
            fontSize: 12.5.sp,
            color: ElitePhaseHelper.primaryInk(context),
            height: 1.4,
          ),
    );

    return Container(
      margin: margin ?? EdgeInsets.only(bottom: 12.h),
      padding: padding ?? EdgeInsets.all(12.r),
      decoration:
          decoration ??
          ElitePhaseHelper.cardDecoration(
            context,
            borderAccent: CategoryColors.eliteMastery,
          ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showIcon)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.lightbulb_rounded,
                  size: iconSize.sp,
                  color: resolvedIconColor,
                ),
                SizedBox(width: 8.w),
                Expanded(child: body),
              ],
            )
          else
            body,
          if (translateTopSpacing > 0) SizedBox(height: translateTopSpacing.h),
          EliteTranslateBar(
            key: translateKey,
            buttonKey: translateButtonKey,
            toggleKey: translateToggleKey,
            originalText: hint,
            accentColor: resolvedTranslateAccent,
            label:
                translateLabel ??
                context.tr('common.translate', fallback: 'Translate hint'),
            backToEnglishLabel:
                backToEnglishLabel ??
                context.tr(
                  'common.back_to_english',
                  fallback: 'Back to English',
                ),
            showTranslationLabel:
                showTranslationLabel ??
                context.tr(
                  'common.show_translation',
                  fallback: 'Show translation',
                ),
            minTouchTarget: translateMinTouchTarget,
            bodyFontSize: translateBodyFontSize ?? 13.5,
            buttonPadding: translateButtonPadding,
            stopAudioOnToggle: true,
          ),
        ],
      ),
    );
  }
}
