import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_models.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/controllers/phrasal_verbs_learn_controller.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/phrasal_translate_bar.dart';

/// Interactive split-order sandbox letting learners test noun vs. pronoun placement.
class LearnSplitTester extends StatelessWidget {
  final PhrasalLearnItem item;
  final LearnSplitMode splitMode;
  final bool showPronounTrap;
  final Color primaryColor;
  final ValueChanged<LearnSplitMode> onSelectMode;
  final VoidCallback onToggleTrap;
  final ValueChanged<String>? onSpeak;

  const LearnSplitTester({
    super.key,
    required this.item,
    required this.splitMode,
    required this.showPronounTrap,
    required this.primaryColor,
    required this.onSelectMode,
    required this.onToggleTrap,
    this.onSpeak,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final demo = item.splitDemo;

    final String previewSentence = switch (splitMode) {
      LearnSplitMode.nounSplit => demo.nounSplit,
      LearnSplitMode.nounTogether => demo.nounTogether,
      LearnSplitMode.pronoun => demo.pronounValid,
    };

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isDark ? AppColors.slate800 : AppColors.slate200,
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                item.separable ? Icons.call_split_rounded : Icons.link_rounded,
                size: 18.r,
                color: primaryColor,
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  item.separable ? 'Word order' : 'Keep together',
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: primaryColor,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),

          // Mode pills
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: [
              if (item.separable) ...[
                _ModeChip(
                  label: 'Split "${demo.nounLabel}"',
                  selected: splitMode == LearnSplitMode.nounSplit,
                  primaryColor: primaryColor,
                  isDark: isDark,
                  onTap: () => onSelectMode(LearnSplitMode.nounSplit),
                ),
                _ModeChip(
                  label: 'Together "${demo.nounLabel}"',
                  selected: splitMode == LearnSplitMode.nounTogether,
                  primaryColor: primaryColor,
                  isDark: isDark,
                  onTap: () => onSelectMode(LearnSplitMode.nounTogether),
                ),
              ] else
                _ModeChip(
                  label: 'With "${demo.nounLabel}"',
                  selected: splitMode != LearnSplitMode.pronoun,
                  primaryColor: primaryColor,
                  isDark: isDark,
                  onTap: () => onSelectMode(LearnSplitMode.nounTogether),
                ),
              _ModeChip(
                label: 'Test "${demo.pronounLabel}"',
                selected: splitMode == LearnSplitMode.pronoun,
                primaryColor: AppColors.emerald500,
                isDark: isDark,
                onTap: () => onSelectMode(LearnSplitMode.pronoun),
              ),
            ],
          ),

          SizedBox(height: 12.h),

          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Container(
              key: ValueKey('${splitMode.name}_$showPronounTrap'),
              width: double.infinity,
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: AppColors.emerald500.withValues(
                  alpha: isDark ? 0.14 : 0.08,
                ),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                  color: AppColors.emerald500.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '✓ $previewSentence',
                          softWrap: true,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 14.5.sp,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : AppColors.slate900,
                          ),
                        ),
                      ),
                      if (onSpeak != null) ...[
                        SizedBox(width: 8.w),
                        ScaleButton(
                          debounceDuration: const Duration(milliseconds: 180),
                          onTap: () => onSpeak!(previewSentence),
                          child: Semantics(
                            label: 'Listen to $previewSentence',
                            button: true,
                            child: Container(
                              constraints: BoxConstraints(
                                minWidth: 48.w,
                                minHeight: 48.h,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.emerald500.withValues(
                                  alpha: 0.14,
                                ),
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              child: Icon(
                                Icons.volume_up_rounded,
                                size: 20.r,
                                color: AppColors.emerald500,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (showPronounTrap && demo.pronounInvalid.isNotEmpty) ...[
                    SizedBox(height: 6.h),
                    Text(
                      '✗ Avoid: ${demo.pronounInvalid}',
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.rose500,
                      ),
                    ),
                  ],
                  if (demo.rule.isNotEmpty) ...[
                    SizedBox(height: 6.h),
                    Text(
                      demo.rule,
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w400,
                        color: isDark ? AppColors.slate300 : AppColors.slate700,
                        height: 1.35,
                      ),
                    ),
                  ],
                  SizedBox(height: 6.h),
                  PhrasalTranslateBar(
                    originalText:
                        '$previewSentence${demo.rule.isNotEmpty ? '\n${demo.rule}' : ''}',
                    accentColor: primaryColor,
                    label: 'Translate example & rule',
                  ),
                ],
              ),
            ),
          ),

          if (demo.pronounInvalid.isNotEmpty) ...[
            SizedBox(height: 8.h),
            Align(
              alignment: Alignment.centerLeft,
              child: ScaleButton(
                debounceDuration: const Duration(milliseconds: 180),
                onTap: onToggleTrap,
                child: Container(
                  constraints: BoxConstraints(minHeight: 48.h),
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.rose500.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Text(
                    showPronounTrap
                        ? 'Hide common order trap'
                        : 'See wrong order trap',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.rose500,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color primaryColor;
  final bool isDark;
  final VoidCallback onTap;

  const _ModeChip({
    required this.label,
    required this.selected,
    required this.primaryColor,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ScaleButton(
      debounceDuration: const Duration(milliseconds: 180),
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: 48.h),
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: selected
              ? primaryColor
              : (isDark ? AppColors.slate800 : AppColors.slate100),
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 13.sp,
            fontWeight: FontWeight.w600,
            color: selected
                ? Colors.white
                : (isDark ? AppColors.slate200 : AppColors.slate800),
          ),
        ),
      ),
    );
  }
}
