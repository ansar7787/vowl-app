import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Expandable nuance drawer highlighting close-cousin traps and native speaker tips.
class LearnConfusableDrawer extends StatelessWidget {
  final String confusableWord;
  final String confusableNote;
  final String nativeTip;
  final String cefr;
  final String? localizedConfusableNote;
  final String? localizedNativeTip;
  final bool isExpanded;
  final VoidCallback onToggle;

  const LearnConfusableDrawer({
    super.key,
    required this.confusableWord,
    required this.confusableNote,
    required this.nativeTip,
    this.cefr = 'A2',
    this.localizedConfusableNote,
    this.localizedNativeTip,
    required this.isExpanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final displayConfusableNote =
        (localizedConfusableNote != null && localizedConfusableNote!.isNotEmpty)
        ? localizedConfusableNote!
        : confusableNote;
    final displayNativeTip =
        (localizedNativeTip != null && localizedNativeTip!.isNotEmpty)
        ? localizedNativeTip!
        : nativeTip;
    final a2CoachTip = cefr.toUpperCase() == 'A2'
        ? context.tr(
            'antonym_search_ui.learn_a2_coach_tip',
            fallback:
                'A2 Tip: Focus on one clear situation for each opposite before testing.',
          )
        : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (confusableWord.isNotEmpty) ...[
          ScaleButton(
            onTap: onToggle,
            child: Container(
              constraints: BoxConstraints(minHeight: 48.h),
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
              decoration: BoxDecoration(
                color: AppColors.amber500.withValues(
                  alpha: isDark ? 0.14 : 0.1,
                ),
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(
                  color: AppColors.amber500.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: isDark ? AppColors.amber400 : AppColors.amber600,
                        size: 20.r,
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr(
                                'antonym_search_ui.learn_confusable_title',
                                args: [confusableWord],
                                fallback: "Don't confuse with: $confusableWord",
                              ),
                              softWrap: true,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 13.5.sp,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? AppColors.amber200
                                    : AppColors.amber900,
                              ),
                            ),
                            if (!isExpanded)
                              Text(
                                context.tr(
                                  'antonym_search_ui.learn_confusable_tap_hint',
                                  fallback: 'Tap to see the exact difference',
                                ),
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w500,
                                  color: isDark
                                      ? AppColors.amber200.withValues(
                                          alpha: 0.78,
                                        )
                                      : AppColors.amber900.withValues(
                                          alpha: 0.72,
                                        ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Icon(
                        isExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: isDark ? AppColors.amber200 : AppColors.amber600,
                      ),
                    ],
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: isExpanded
                        ? Padding(
                            padding: EdgeInsets.only(top: 10.h),
                            child: Text(
                              displayConfusableNote,
                              softWrap: true,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 13.sp,
                                height: 1.4,
                                color: isDark
                                    ? AppColors.slate200
                                    : AppColors.slate800,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 12.h),
        ],
        if (displayNativeTip.isNotEmpty)
          Container(
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: AppColors.indigo500.withValues(
                alpha: isDark ? 0.14 : 0.08,
              ),
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(
                color: AppColors.indigo500.withValues(alpha: 0.25),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.tips_and_updates_rounded,
                      color: AppColors.indigo500,
                      size: 18.r,
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Text(
                        displayNativeTip,
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          height: 1.4,
                          fontWeight: FontWeight.w500,
                          color: isDark
                              ? AppColors.slate200
                              : AppColors.slate800,
                        ),
                      ),
                    ),
                  ],
                ),
                if (a2CoachTip.isNotEmpty) ...[
                  SizedBox(height: 8.h),
                  Text(
                    a2CoachTip,
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.indigo400 : AppColors.indigo600,
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
