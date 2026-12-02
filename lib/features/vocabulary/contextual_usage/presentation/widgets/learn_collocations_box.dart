import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/theme/contextual_usage_tokens.dart';

/// Displays common real-world word combinations for the active word pair.
class LearnCollocationsBox extends StatelessWidget {
  final List<String> collocations;
  final bool isDark;

  const LearnCollocationsBox({
    super.key,
    required this.collocations,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('learn_collocations_box'),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: ContextualUsageTokens.innerSurface(isDark),
        borderRadius: BorderRadius.circular(ContextualUsageTokens.innerRadius),
        border: Border.all(color: ContextualUsageTokens.borderNeutral(isDark)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr(
              'contextual_usage_ui.common_collocations',
              fallback: 'Common phrases',
            ),
            style: ContextualUsageTokens.label(
              ContextualUsageTokens.mutedText(isDark),
            ),
          ),
          SizedBox(height: 8.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            children: collocations
                .map(
                  (chunk) => Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.indigo500.withValues(
                        alpha: isDark ? 0.16 : 0.08,
                      ),
                      borderRadius: BorderRadius.circular(
                        ContextualUsageTokens.tagRadius,
                      ),
                    ),
                    child: Text(
                      chunk,
                      softWrap: true,
                      style: ContextualUsageTokens.body(
                        isDark ? Colors.white : AppColors.slate900,
                      ).copyWith(fontSize: 13.5.sp),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}
