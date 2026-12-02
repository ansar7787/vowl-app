import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/features/vocabulary/academic_word/academic_word_constants.dart';
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_models.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/widgets/academic_word_callout_banner.dart';

/// Tab 1 ("Don't Confuse With") contrast view & 1-tap micro-check for Learn.
class AcademicLearnContrastPanel extends StatelessWidget {
  final AcademicLearnItem item;
  final Color primaryColor;
  final int? quickCheckSelected;
  final ValueChanged<int> onQuickCheckTap;

  const AcademicLearnContrastPanel({
    super.key,
    required this.item,
    required this.primaryColor,
    required this.quickCheckSelected,
    required this.onQuickCheckTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final contrast = item.lookalikeContrast;
    final answered = quickCheckSelected != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(12.r),
          decoration: BoxDecoration(
            color: primaryColor.withValues(alpha: isDark ? 0.14 : 0.08),
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: primaryColor.withValues(alpha: 0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${item.word}  vs.  ${contrast.confusableWord}',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w800,
                  color: primaryColor,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                contrast.differenceSummary,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.5.sp,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                  color: AcademicWordPalette.primaryText(isDark),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 14.h),
        Text(
          'QUICK CHECK',
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 10.5.sp,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
            color: primaryColor,
          ),
        ),
        SizedBox(height: 4.h),
        Text(
          contrast.quickCheckQuestion,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 14.sp,
            fontWeight: FontWeight.w700,
            height: 1.35,
            color: AcademicWordPalette.primaryText(isDark),
          ),
        ),
        SizedBox(height: 10.h),
        Row(
          children: List.generate(contrast.quickCheckOptions.length, (i) {
            final opt = contrast.quickCheckOptions[i];
            final isPicked = quickCheckSelected == i;
            final isRightOpt = i == contrast.quickCheckAnswerIndex;

            var borderColor = AcademicWordPalette.cardBorder(isDark);
            var bgColor = AcademicWordPalette.cardSubSurface(isDark);
            if (answered) {
              if (isRightOpt) {
                borderColor = AcademicWordPalette.validEmerald;
                bgColor = AcademicWordPalette.validEmerald.withValues(
                  alpha: isDark ? 0.2 : 0.12,
                );
              } else if (isPicked) {
                borderColor = AcademicWordPalette.flawRose;
                bgColor = AcademicWordPalette.flawRose.withValues(
                  alpha: isDark ? 0.2 : 0.12,
                );
              }
            }

            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: i < contrast.quickCheckOptions.length - 1 ? 8.w : 0,
                ),
                child: ScaleButton(
                  key: Key('academic_learn_check_opt_$i'),
                  debounceDuration: const Duration(milliseconds: 120),
                  onTap: () => onQuickCheckTap(i),
                  child: Container(
                    constraints: BoxConstraints(
                      minHeight: AcademicWordConstants.minTouchTarget,
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 12.h,
                    ),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(color: borderColor, width: 1.5),
                    ),
                    child: Center(
                      child: Text(
                        opt,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                          color: AcademicWordPalette.primaryText(isDark),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        if (answered && contrast.quickCheckExplanation.isNotEmpty) ...[
          SizedBox(height: 10.h),
          AcademicWordCalloutBanner(
            icon: quickCheckSelected == contrast.quickCheckAnswerIndex
                ? Icons.check_circle_rounded
                : Icons.info_outline_rounded,
            accentColor: quickCheckSelected == contrast.quickCheckAnswerIndex
                ? AcademicWordPalette.validEmerald
                : AcademicWordPalette.cautionAmber,
            title: quickCheckSelected == contrast.quickCheckAnswerIndex
                ? 'SPOT ON'
                : 'HEADS UP',
            message: contrast.quickCheckExplanation,
          ),
        ],
      ],
    );
  }
}
