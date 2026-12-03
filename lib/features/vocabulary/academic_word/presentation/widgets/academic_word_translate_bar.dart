import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/features/vocabulary/academic_word/academic_word_constants.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_translate_bar.dart';

/// Inline native-language translation toggle + translated TTS for Academic Word Learn & Practice.
class AcademicWordTranslateBar extends StatelessWidget {
  final String originalText;
  final Color accentColor;
  final String label;

  const AcademicWordTranslateBar({
    super.key,
    required this.originalText,
    required this.accentColor,
    this.label = 'Translate',
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return VocabularyTranslateBar(
      originalText: originalText,
      accentColor: accentColor,
      label: label,
      buttonKey: const Key('academic_learn_translate_btn'),
      toggleKey: const Key('academic_learn_toggle_translation_btn'),
      translatedBoxKey: const Key('academic_learn_translated_box'),
      minTouchTarget: AcademicWordConstants.minTouchTarget,
      allowTapBoxToCollapse: false,
      buttonPadding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
      boxPadding: EdgeInsets.all(12.r),
      bodyFontSize: 13.5.sp,
      bodyLineHeight: 1.4,
      emeraldColor: AcademicWordPalette.validEmerald,
      lightBodyColor: AcademicWordPalette.primaryText(false),
      labelColor: AcademicWordPalette.secondaryText(isDark),
      toggleRadius: 10,
      togglePadding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
      toggleDebounceDuration: const Duration(milliseconds: 160),
    );
  }
}
