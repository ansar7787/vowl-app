import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import '../controllers/story_builder_controller.dart';

/// Header card for Practice Phase ("Story Doctor") with CEFR tag,
/// streak pill, story title, and current diagnostic step prompt.
class StoryPracticeHeaderCard extends StatelessWidget {
  final PracticeStoryItem item;
  final int streak;
  final bool isGlitchPicked;
  final bool isHealed;

  const StoryPracticeHeaderCard({
    super.key,
    required this.item,
    required this.streak,
    required this.isGlitchPicked,
    required this.isHealed,
  });

  @override
  Widget build(BuildContext context) {
    final promptText = isHealed
        ? 'Great diagnosis! Listen or review why this order flows naturally.'
        : (isGlitchPicked
              ? 'Step 2: Tap the gap where the lifted sentence belongs.'
              : 'Step 1: One sentence is in the wrong place. Tap it to lift it out.');

    return Container(
      padding: EdgeInsets.all(14.r),
      decoration: ElitePhaseHelper.heroCardDecoration(
        context,
        accentColor: AppColors.amber500,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8.w,
              runSpacing: 6.h,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: AppColors.amber400.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(
                    '${item.cefr} • STORY DOCTOR',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w800,
                      color: ElitePhaseHelper.accentInk(
                        context,
                        AppColors.amber400,
                        AppColors.amber600,
                      ),
                    ),
                  ),
                ),
                if (streak > 0)
                  Container(
                    key: const Key('practice_streak_badge'),
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 3.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.emerald500.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      '🔥 $streak streak',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w800,
                        color: ElitePhaseHelper.accentInk(
                          context,
                          AppColors.emerald400,
                          AppColors.emerald600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            item.storyTitle,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 16.sp,
              fontWeight: FontWeight.w800,
              color: ElitePhaseHelper.primaryInk(context),
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            promptText,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.5.sp,
              height: 1.35,
              color: ElitePhaseHelper.secondaryInk(context),
            ),
          ),
        ],
      ),
    );
  }
}
