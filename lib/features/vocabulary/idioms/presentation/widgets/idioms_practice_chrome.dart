import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/idioms/presentation/widgets/idioms_translate_bar.dart';

/// Shared header with segmented progress bar for Idioms Practice drills.
class IdiomsPracticeHeader extends StatelessWidget {
  final int index;
  final int totalCount;
  final String modeTag;
  final String cefr;
  final Color primaryColor;
  final bool isRetryRound;
  final int retryCount;

  const IdiomsPracticeHeader({
    super.key,
    required this.index,
    required this.totalCount,
    required this.modeTag,
    required this.cefr,
    required this.primaryColor,
    this.isRetryRound = false,
    this.retryCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final segments = totalCount <= 0 ? 1 : totalCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                isRetryRound
                    ? '${context.tr('idioms_game.retry_badge', fallback: 'Fix missed')} • $retryCount left'
                    : 'Drill ${index + 1} of $totalCount • $modeTag',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                  color: isRetryRound ? AppColors.amber500 : primaryColor,
                ),
              ),
            ),
            SizedBox(width: 8.w),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Text(
                cefr,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: primaryColor,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 8.h),
        Row(
          children: List.generate(segments, (i) {
            final isDone = i < index;
            final isActive = i == index;
            return Expanded(
              child: Container(
                height: 5.h,
                margin: EdgeInsets.only(right: i < segments - 1 ? 5.w : 0),
                decoration: BoxDecoration(
                  color: isDone
                      ? AppColors.emerald500
                      : (isActive
                            ? primaryColor
                            : (isDark
                                  ? AppColors.slate800
                                  : AppColors.slate200)),
                  borderRadius: BorderRadius.circular(4.r),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

/// Hint callout card shared across Practice drills.
class IdiomsPracticeHintBanner extends StatelessWidget {
  final String hint;

  const IdiomsPracticeHintBanner({super.key, required this.hint});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: AppColors.amber500.withValues(alpha: isDark ? 0.16 : 0.09),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.amber500.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.lightbulb_rounded, color: AppColors.amber500, size: 18.r),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              hint,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.amber200 : AppColors.amber900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Coaching / confirmation banner shared across Practice drills.
class IdiomsPracticeFeedbackBanner extends StatelessWidget {
  final bool isCorrect;
  final String message;

  const IdiomsPracticeFeedbackBanner({
    super.key,
    required this.isCorrect,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isCorrect ? AppColors.emerald500 : AppColors.rose500;
    return Container(
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.16 : 0.08),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isCorrect ? Icons.check_circle_rounded : Icons.info_outline_rounded,
            color: color,
            size: 20.r,
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                    color: isDark ? Colors.white : AppColors.slate900,
                  ),
                ),
                SizedBox(height: 6.h),
                IdiomsTranslateBar(
                  originalText: message,
                  accentColor: color,
                  label: context.tr(
                    'idioms_game.translate_feedback',
                    fallback: 'Translate note',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Rescue trigger shown after two misses in a forgiving Practice drill.
class IdiomsPracticeRevealButton extends StatelessWidget {
  final VoidCallback onRevealAnswer;

  const IdiomsPracticeRevealButton({super.key, required this.onRevealAnswer});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton.icon(
        onPressed: onRevealAnswer,
        icon: Icon(Icons.visibility_rounded, size: 18.r),
        label: Text(
          context.tr('idioms_game.show_answer', fallback: 'Show answer'),
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 13.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
