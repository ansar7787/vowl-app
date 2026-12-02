import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/domain/entities/vocabulary_quest.dart';

/// Situation prompt & hint banner shown above [IdiomsMasterySwipeDeck].
class IdiomsMasterySituationCard extends StatelessWidget {
  final VocabularyQuest quest;
  final int comboStreak;
  final bool isCompact;
  final Color primaryColor;

  const IdiomsMasterySituationCard({
    super.key,
    required this.quest,
    required this.comboStreak,
    required this.isCompact,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final clueTag = quest.clueType ?? 'Everyday English';

    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: primaryColor.withValues(alpha: 0.28),
          width: 1.4,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Text(
                  clueTag.toUpperCase(),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: primaryColor,
                  ),
                ),
              ),
              if (comboStreak >= 2)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 4.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.amber500.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(
                      color: AppColors.amber500.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.local_fire_department_rounded,
                        size: 14.r,
                        color: AppColors.amber500,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        '$comboStreak× STREAK',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? AppColors.amber200
                              : AppColors.amber900,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          SizedBox(height: 10.h),
          Text(
            quest.instruction,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: isCompact ? 15.sp : 16.sp,
              fontWeight: FontWeight.w700,
              height: 1.4,
              color: isDark ? Colors.white : AppColors.slate900,
            ),
          ),
        ],
      ),
    );
  }
}

/// Hint banner rendered when hint is unlocked during Mastery Swipe Rush.
class IdiomsMasteryHintBanner extends StatelessWidget {
  final String hint;

  const IdiomsMasteryHintBanner({super.key, required this.hint});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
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
