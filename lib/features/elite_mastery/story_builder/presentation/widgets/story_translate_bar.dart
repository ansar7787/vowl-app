import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import 'package:vowl/features/elite_mastery/presentation/widgets/elite_translate_bar.dart';

/// Compact native-language translation bar with cached `Back to English` toggle,
/// translated TTS playback, and automatic budget-device voice pre-warming.
class StoryTranslateBar extends StatelessWidget {
  final String text;
  final Color? accentColor;
  final String? label;
  final EdgeInsetsGeometry? margin;

  const StoryTranslateBar({
    super.key,
    required this.text,
    this.accentColor,
    this.label,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    if (text.trim().isEmpty) return const SizedBox.shrink();
    final ink =
        accentColor ??
        ElitePhaseHelper.accentInk(
          context,
          AppColors.indigo400,
          AppColors.indigo600,
        );

    return Padding(
      padding: margin ?? EdgeInsets.only(top: 6.h),
      child: EliteTranslateBar(
        originalText: text,
        accentColor: ink,
        label: label ?? context.tr('common.translate', fallback: 'Translate'),
        backToEnglishLabel: context.tr(
          'common.back_to_english',
          fallback: 'Back to English',
        ),
        showTranslationLabel: context.tr(
          'common.show_translation',
          fallback: 'Show translation',
        ),
        preWarmOnTranslate: true,
        stopAudioOnToggle: true,
        minTouchTarget: 40,
        bodyFontSize: 13.sp,
        buttonPadding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 4.h),
      ),
    );
  }
}
