import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import '../controllers/story_builder_controller.dart';
import 'story_translate_bar.dart';

/// Header card for Learn Phase ("Break & Link Lab") with CEFR badge,
/// story title, real-world use note, and 1-tap TTS audio button.
class StoryLearnHeaderCard extends StatelessWidget {
  final LearnStoryItem item;
  final int storyIndex;
  final int totalStories;
  final int exploredLinkCount;
  final VoidCallback onListen;

  const StoryLearnHeaderCard({
    super.key,
    required this.item,
    required this.storyIndex,
    required this.totalStories,
    required this.exploredLinkCount,
    required this.onListen,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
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
                    '${item.cefr} · Story ${storyIndex + 1} of $totalStories',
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
                if (item.links.isNotEmpty)
                  Container(
                    key: const Key('learn_links_progress_pill'),
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 4.h,
                    ),
                    decoration: BoxDecoration(
                      color: exploredLinkCount >= item.links.length
                          ? AppColors.emerald500.withValues(alpha: 0.12)
                          : (dark ? AppColors.slate800 : AppColors.slate100),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      exploredLinkCount >= item.links.length
                          ? 'All ${item.links.length} links checked'
                          : '$exploredLinkCount/${item.links.length} links',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: exploredLinkCount >= item.links.length
                            ? ElitePhaseHelper.accentInk(
                                context,
                                AppColors.emerald400,
                                AppColors.emerald600,
                              )
                            : ElitePhaseHelper.secondaryInk(context),
                      ),
                    ),
                  ),
                ScaleButton(
                  key: const Key('learn_audio_button'),
                  debounceDuration: const Duration(milliseconds: 120),
                  onTap: onListen,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: dark ? AppColors.slate800 : Colors.white,
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: AppColors.indigo500.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.volume_up_rounded,
                            size: 16.r,
                            color: ElitePhaseHelper.accentInk(
                              context,
                              AppColors.indigo400,
                              AppColors.indigo600,
                            ),
                          ),
                          SizedBox(width: 4.w),
                          Text(
                            'Listen',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.5.sp,
                              fontWeight: FontWeight.w600,
                              color: ElitePhaseHelper.primaryInk(context),
                            ),
                          ),
                        ],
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
            '${item.realWorldUse}. Tap any link or try Swap below.',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 13.sp,
              height: 1.4,
              color: ElitePhaseHelper.secondaryInk(context),
            ),
          ),
          if (StoryBuilderController.extractLinkChain(item).isNotEmpty) ...[
            SizedBox(height: 10.h),
            _CohesionChainStrip(
              chain: StoryBuilderController.extractLinkChain(item),
            ),
          ],
          StoryTranslateBar(
            text: '${item.storyTitle}. ${item.realWorldUse}',
            label: 'Translate topic',
          ),
        ],
      ),
    );
  }
}

class _CohesionChainStrip extends StatelessWidget {
  final List<String> chain;

  const _CohesionChainStrip({required this.chain});

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final ink = ElitePhaseHelper.accentInk(
      context,
      AppColors.indigo400,
      AppColors.indigo600,
    );
    return Wrap(
      key: const Key('learn_cohesion_chain'),
      spacing: 4.w,
      runSpacing: 5.h,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < chain.length; i++) ...[
          Container(
            padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 3.h),
            decoration: BoxDecoration(
              color: dark
                  ? AppColors.slate800
                  : AppColors.indigo500.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(6.r),
              border: Border.all(
                color: AppColors.indigo500.withValues(alpha: 0.25),
              ),
            ),
            child: Text(
              chain[i],
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: ink,
              ),
            ),
          ),
          if (i < chain.length - 1)
            Text(
              '→',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.sp,
                fontWeight: FontWeight.w500,
                color: ElitePhaseHelper.mutedInk(context),
              ),
            ),
        ],
      ],
    );
  }
}
