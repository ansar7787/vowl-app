import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import '../controllers/story_builder_controller.dart';
import 'story_translate_bar.dart';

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
        ? 'Nice work! Listen or read through why this order works.'
        : (isGlitchPicked
              ? 'Now tap the space where that sentence belongs.'
              : 'One sentence is in the wrong place. Tap it to move it.');

    return Container(
      padding: EdgeInsets.all(14.r),
      decoration: ElitePhaseHelper.cardDecoration(
        context,
        borderAccent: AppColors.indigo500,
        radius: 16,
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
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: AppColors.indigo500.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(
                    '${item.cefr} · Practice',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: ElitePhaseHelper.accentInk(
                        context,
                        AppColors.indigo400,
                        AppColors.indigo600,
                      ),
                    ),
                  ),
                ),
                if (streak > 0)
                  Container(
                    key: const Key('practice_streak_badge'),
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 4.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.emerald500.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      '$streak in a row',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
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
              fontSize: 16.5.sp,
              fontWeight: FontWeight.w700,
              color: ElitePhaseHelper.primaryInk(context),
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            promptText,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 13.sp,
              height: 1.4,
              color: ElitePhaseHelper.secondaryInk(context),
            ),
          ),
          StoryTranslateBar(
            text: '${item.storyTitle}. $promptText',
            label: 'Translate instructions',
          ),
        ],
      ),
    );
  }
}
