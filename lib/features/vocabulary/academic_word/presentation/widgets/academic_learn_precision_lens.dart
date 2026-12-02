import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/academic_word/academic_word_constants.dart';
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_models.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/widgets/academic_learn_contrast_panel.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/widgets/academic_word_callout_banner.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/widgets/academic_word_translate_bar.dart';

/// Precision Lens switcher (`In Real Writing` vs `Don't Confuse With`) for Learn.
class AcademicLearnPrecisionLens extends StatelessWidget {
  final AcademicLearnItem item;
  final Color primaryColor;
  final int activeTab;
  final int? quickCheckSelected;
  final ValueChanged<int> onTabChanged;
  final VoidCallback onSpeakSentence;
  final ValueChanged<int> onQuickCheckTap;

  const AcademicLearnPrecisionLens({
    super.key,
    required this.item,
    required this.primaryColor,
    required this.activeTab,
    required this.quickCheckSelected,
    required this.onTabChanged,
    required this.onSpeakSentence,
    required this.onQuickCheckTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: AcademicWordPalette.cardSurface(isDark),
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: AcademicWordPalette.cardBorder(isDark)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _LensTabButton(
                  key: const Key('academic_learn_tab_writing'),
                  label: 'In Real Writing',
                  icon: Icons.article_rounded,
                  isSelected: activeTab == 0,
                  primaryColor: primaryColor,
                  isDark: isDark,
                  onTap: () => onTabChanged(0),
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: _LensTabButton(
                  key: const Key('academic_learn_tab_contrast'),
                  label: "Don't Confuse",
                  icon: Icons.compare_arrows_rounded,
                  isSelected: activeTab == 1,
                  primaryColor: primaryColor,
                  isDark: isDark,
                  badgeDone: quickCheckSelected != null,
                  showPromptDot: quickCheckSelected == null && activeTab != 1,
                  onTap: () => onTabChanged(1),
                ),
              ),
            ],
          ),
          SizedBox(height: 14.h),
          if (activeTab == 0)
            _buildRealWritingView(isDark)
          else
            AcademicLearnContrastPanel(
              item: item,
              primaryColor: primaryColor,
              quickCheckSelected: quickCheckSelected,
              onQuickCheckTap: onQuickCheckTap,
            ),
        ],
      ),
    );
  }

  Widget _buildRealWritingView(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.definition,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 15.sp,
            fontWeight: FontWeight.w600,
            height: 1.4,
            color: AcademicWordPalette.primaryText(isDark),
          ),
        ),
        if (item.grammarFrame.isNotEmpty) ...[
          SizedBox(height: 12.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: isDark ? 0.14 : 0.08),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: primaryColor.withValues(alpha: 0.25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'GRAMMAR FRAME',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: primaryColor,
                  ),
                ),
                SizedBox(height: 3.h),
                Text(
                  item.grammarFrame,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.5.sp,
                    fontWeight: FontWeight.w700,
                    color: AcademicWordPalette.primaryText(isDark),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (item.exampleSentence.isNotEmpty) ...[
          SizedBox(height: 12.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(12.r),
            decoration: BoxDecoration(
              color: AcademicWordPalette.cardSubSurface(isDark),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: AcademicWordPalette.cardBorder(isDark)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _buildHighlightedSentence(isDark)),
                SizedBox(width: 8.w),
                ScaleButton(
                  key: const Key('academic_learn_speak_sentence_btn'),
                  debounceDuration: const Duration(milliseconds: 120),
                  onTap: onSpeakSentence,
                  child: Container(
                    constraints: BoxConstraints(
                      minWidth: AcademicWordConstants.minTouchTarget,
                      minHeight: AcademicWordConstants.minTouchTarget,
                    ),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Icon(
                      Icons.volume_up_rounded,
                      color: primaryColor,
                      size: 20.r,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        SizedBox(height: 10.h),
        AcademicWordTranslateBar(
          originalText: item.exampleSentence.isNotEmpty
              ? '${item.definition} "${item.exampleSentence}"'
              : item.definition,
          accentColor: primaryColor,
        ),
        if (item.familyWords.isNotEmpty) ...[
          SizedBox(height: 12.h),
          Text(
            'WORD FAMILY',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 10.sp,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: AcademicWordPalette.secondaryText(isDark),
            ),
          ),
          SizedBox(height: 6.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: item.familyWords.map((fw) {
              return Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: AcademicWordPalette.cardSubSurface(isDark),
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(
                    color: AcademicWordPalette.cardBorder(isDark),
                  ),
                ),
                child: Text(
                  fw,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w600,
                    color: AcademicWordPalette.primaryText(isDark),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
        if (item.commonMistake.isNotEmpty) ...[
          SizedBox(height: 12.h),
          AcademicWordCalloutBanner(
            icon: Icons.warning_amber_rounded,
            accentColor: AcademicWordPalette.cautionAmber,
            title: 'WATCH OUT',
            message: item.commonMistake,
          ),
        ],
        if (item.nativeTip.isNotEmpty) ...[
          SizedBox(height: 10.h),
          AcademicWordCalloutBanner(
            icon: Icons.tips_and_updates_rounded,
            accentColor: AcademicWordPalette.validEmerald,
            title: 'REAL-WORLD USE',
            message: item.nativeTip,
          ),
        ],
      ],
    );
  }

  Widget _buildHighlightedSentence(bool isDark) {
    final baseStyle = TextStyle(
      fontFamily: 'Outfit',
      fontSize: 13.5.sp,
      fontWeight: FontWeight.w500,
      fontStyle: FontStyle.italic,
      height: 1.45,
      color: AcademicWordPalette.primaryText(isDark),
    );
    final quoted = '"${item.exampleSentence}"';
    final word = item.word.trim();
    final matches = word.isEmpty
        ? const <RegExpMatch>[]
        : RegExp(
            '\\b${RegExp.escape(word)}\\b',
            caseSensitive: false,
          ).allMatches(quoted).toList();
    if (matches.isEmpty) return Text(quoted, style: baseStyle);

    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final m in matches) {
      if (m.start > cursor) {
        spans.add(TextSpan(text: quoted.substring(cursor, m.start)));
      }
      spans.add(
        TextSpan(
          text: quoted.substring(m.start, m.end),
          style: baseStyle.copyWith(
            fontWeight: FontWeight.w800,
            fontStyle: FontStyle.normal,
            color: primaryColor,
          ),
        ),
      );
      cursor = m.end;
    }
    if (cursor < quoted.length) {
      spans.add(TextSpan(text: quoted.substring(cursor)));
    }
    return Text.rich(TextSpan(style: baseStyle, children: spans));
  }
}

class _LensTabButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final Color primaryColor;
  final bool isDark;
  final bool badgeDone;
  final bool showPromptDot;
  final VoidCallback onTap;

  const _LensTabButton({
    super.key,
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.primaryColor,
    required this.isDark,
    this.badgeDone = false,
    this.showPromptDot = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ScaleButton(
      debounceDuration: const Duration(milliseconds: 120),
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(
          minHeight: AcademicWordConstants.minTouchTarget,
        ),
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: isSelected
              ? primaryColor.withValues(alpha: isDark ? 0.22 : 0.12)
              : AcademicWordPalette.cardSubSurface(isDark),
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: isSelected
                ? primaryColor
                : AcademicWordPalette.cardBorder(isDark),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16.r,
              color: isSelected
                  ? primaryColor
                  : AcademicWordPalette.secondaryText(isDark),
            ),
            SizedBox(width: 6.w),
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w700,
                  color: isSelected
                      ? primaryColor
                      : AcademicWordPalette.primaryText(isDark),
                ),
              ),
            ),
            if (badgeDone) ...[
              SizedBox(width: 4.w),
              Icon(
                Icons.check_circle_rounded,
                size: 14.r,
                color: AppColors.emerald500,
              ),
            ] else if (showPromptDot) ...[
              SizedBox(width: 5.w),
              Container(
                width: 7.r,
                height: 7.r,
                decoration: const BoxDecoration(
                  color: AcademicWordPalette.cautionAmber,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
