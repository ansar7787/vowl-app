import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/controllers/context_clues_learn_controller.dart';

/// Margin deduction card unlocked once the learner highlights clue words.
class LearnMarginNoteCard extends StatelessWidget {
  final ContextCluesLearnItem item;
  final bool isDark;
  final bool reduceMotion;

  const LearnMarginNoteCard({
    super.key,
    required this.item,
    required this.isDark,
    required this.reduceMotion,
  });

  @override
  Widget build(BuildContext context) {
    final note = Container(
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: AppColors.emerald500.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: AppColors.emerald500.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: AppColors.emerald500,
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Text(
                  '${item.word.toUpperCase()} = ${item.plainMeaning}',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              Text(
                '${item.clueType.toUpperCase()} CLUE',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: AppColors.emerald500,
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            item.marginRule,
            softWrap: true,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 13.5.sp,
              fontWeight: FontWeight.w500,
              color: isDark ? AppColors.slate200 : AppColors.slate800,
              height: 1.4,
            ),
          ),
          if (item.collocations.isNotEmpty) ...[
            SizedBox(height: 10.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 6.h,
              children: item.collocations
                  .map(
                    (phrase) => Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.slate800 : Colors.white,
                        borderRadius: BorderRadius.circular(8.r),
                        border: Border.all(
                          color: isDark
                              ? AppColors.slate700
                              : AppColors.slate200,
                        ),
                      ),
                      child: Text(
                        phrase,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.slate300
                              : AppColors.slate700,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );

    if (reduceMotion) return note;
    return note.animate().fadeIn(duration: 240.ms).slideY(begin: 0.08, end: 0);
  }
}
