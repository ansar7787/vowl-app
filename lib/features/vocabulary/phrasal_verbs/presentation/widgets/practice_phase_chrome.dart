import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/phrasal_translate_bar.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/practice_speak_check_chip.dart';

/// Top mode badge, step count, and segmented progress bar for Practice.
class PracticeModeHeader extends StatelessWidget {
  final String modeBadge;
  final int currentIndex;
  final int totalCount;
  final bool isSolved;
  final Color primaryColor;

  const PracticeModeHeader({
    super.key,
    required this.modeBadge,
    required this.currentIndex,
    required this.totalCount,
    required this.isSolved,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8.w,
            runSpacing: 6.h,
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Text(
                  modeBadge,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: primaryColor,
                  ),
                ),
              ),
              Text(
                '${currentIndex + 1} of $totalCount',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.slate300 : AppColors.slate600,
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Row(
            children: List.generate(totalCount, (i) {
              final done = i < currentIndex || (i == currentIndex && isSolved);
              final barColor = done
                  ? AppColors.emerald500
                  : (i == currentIndex
                        ? primaryColor
                        : (isDark ? AppColors.slate800 : AppColors.slate200));
              return Expanded(
                child: Container(
                  height: 4.h,
                  margin: EdgeInsets.symmetric(horizontal: 2.w),
                  decoration: BoxDecoration(
                    color: barColor,
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

/// Coaching feedback banner rendered below a Practice exercise with optional TTS replay.
class PracticeCoachingBanner extends StatelessWidget {
  final String feedback;
  final bool isSuccess;
  final bool isSolved;
  final String? speakablePhrase;
  final VoidCallback? onListen;

  const PracticeCoachingBanner({
    super.key,
    required this.feedback,
    required this.isSuccess,
    required this.isSolved,
    this.speakablePhrase,
    this.onListen,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isSuccess ? AppColors.emerald500 : AppColors.rose500;

    return Container(
      margin: EdgeInsets.only(top: 14.h),
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: color),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                isSuccess
                    ? Icons.check_circle_rounded
                    : Icons.info_outline_rounded,
                color: color,
                size: 20.r,
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  feedback,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.white : AppColors.slate900,
                    height: 1.35,
                  ),
                ),
              ),
              if (isSuccess && isSolved && onListen != null) ...[
                SizedBox(width: 8.w),
                ScaleButton(
                  debounceDuration: const Duration(milliseconds: 180),
                  onTap: onListen,
                  child: Semantics(
                    label: 'Listen to solved phrase',
                    button: true,
                    child: Container(
                      constraints: BoxConstraints(
                        minWidth: 48.w,
                        minHeight: 48.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.emerald500.withValues(alpha: 0.14),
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
          if (isSuccess &&
              isSolved &&
              speakablePhrase != null &&
              speakablePhrase!.isNotEmpty)
            PracticeSpeakCheckChip(expectedPhrase: speakablePhrase!),
          SizedBox(height: 6.h),
          PhrasalTranslateBar(
            originalText: feedback,
            accentColor: color,
            label: 'Translate feedback',
          ),
        ],
      ),
    );
  }
}
