import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Animated mood reversal progress meter shown at the top of Story Reverser.
class PracticeStoryMoodMeter extends StatelessWidget {
  final String title;
  final double progress;
  final bool isComplete;

  const PracticeStoryMoodMeter({
    super.key,
    required this.title,
    required this.progress,
    required this.isComplete,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final percent = (progress * 100).round();
    final moodColor = Color.lerp(
      AppColors.rose500,
      AppColors.emerald500,
      progress,
    )!;

    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: moodColor.withValues(alpha: 0.35),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isComplete
                    ? Icons.sentiment_very_satisfied_rounded
                    : Icons.auto_fix_high_rounded,
                color: moodColor,
                size: 20.r,
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  title,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.5.sp,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : AppColors.slate900,
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: moodColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Text(
                  context.tr(
                    'antonym_search_ui.practice_percent_flipped',
                    args: ['$percent'],
                    fallback: '$percent% FLIPPED',
                  ),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w800,
                    color: moodColor,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(6.r),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: progress),
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              builder: (context, val, _) => LinearProgressIndicator(
                value: val,
                minHeight: 7.h,
                backgroundColor: isDark
                    ? AppColors.slate800
                    : AppColors.slate200,
                valueColor: AlwaysStoppedAnimation<Color>(moodColor),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
