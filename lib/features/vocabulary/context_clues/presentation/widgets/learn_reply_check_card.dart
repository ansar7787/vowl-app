import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/controllers/context_clues_learn_controller.dart';

/// Real-life situational reply check unlocked after painting context clues.
class LearnReplyCheckCard extends StatelessWidget {
  final ContextCluesLearnItem item;
  final int? selectedIndex;
  final ValueChanged<int> onSelectReply;

  const LearnReplyCheckCard({
    super.key,
    required this.item,
    required this.selectedIndex,
    required this.onSelectReply,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    final card = Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: isDark ? AppColors.slate800 : AppColors.slate200,
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.forum_rounded, size: 18.r, color: AppColors.indigo500),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  'REAL-LIFE CHECK',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: AppColors.indigo500,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            item.replyPrompt,
            softWrap: true,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 15.sp,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : AppColors.slate900,
              height: 1.4,
            ),
          ),
          SizedBox(height: 12.h),
          ...List.generate(item.replyOptions.length, (idx) {
            final option = item.replyOptions[idx];
            final isPicked = selectedIndex == idx;

            Color bg = isDark ? AppColors.slate800 : AppColors.slate50;
            Color border = isDark ? AppColors.slate700 : AppColors.slate200;
            Color textColor = isDark ? AppColors.slate200 : AppColors.slate800;

            if (isPicked) {
              final accent = option.isNatural
                  ? AppColors.emerald500
                  : AppColors.rose500;
              bg = accent.withValues(alpha: 0.12);
              border = accent;
              textColor = isDark ? Colors.white : AppColors.slate900;
            }

            return Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: ScaleButton(
                debounceDuration: const Duration(milliseconds: 160),
                onTap: () => onSelectReply(idx),
                child: AnimatedContainer(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  constraints: BoxConstraints(minHeight: 48.h),
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 12.h,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(
                      color: border,
                      width: isPicked ? 1.8 : 1.2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              option.text,
                              softWrap: true,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w600,
                                color: textColor,
                                height: 1.35,
                              ),
                            ),
                          ),
                          if (isPicked) ...[
                            SizedBox(width: 8.w),
                            Icon(
                              option.isNatural
                                  ? Icons.check_circle_rounded
                                  : Icons.info_rounded,
                              size: 20.r,
                              color: option.isNatural
                                  ? AppColors.emerald500
                                  : AppColors.rose500,
                            ),
                          ],
                        ],
                      ),
                      if (isPicked && option.why.isNotEmpty) ...[
                        SizedBox(height: 6.h),
                        Text(
                          option.why,
                          softWrap: true,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.5.sp,
                            fontWeight: FontWeight.w600,
                            color: option.isNatural
                                ? AppColors.emerald500
                                : AppColors.rose500,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );

    if (reduceMotion) return card;
    return card.animate().fadeIn(duration: 240.ms).slideY(begin: 0.08, end: 0);
  }
}
