import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import '../controllers/story_builder_controller.dart';
import 'story_translate_bar.dart';

/// Warning card shown in Break & Link Lab when swapping two lines breaks logic.
class StoryBreakWarningBanner extends StatelessWidget {
  final String warning;
  final VoidCallback onRestore;

  const StoryBreakWarningBanner({
    super.key,
    required this.warning,
    required this.onRestore,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final roseInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.rose500,
      AppColors.rose700,
    );
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const Key('learn_swap_warning_banner'),
        padding: EdgeInsets.all(12.r),
        decoration: BoxDecoration(
          color: AppColors.rose500.withValues(alpha: dark ? 0.16 : 0.1),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: AppColors.rose500.withValues(alpha: 0.6)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.warning_amber_rounded, size: 18.r, color: roseInk),
                SizedBox(width: 6.w),
                Expanded(
                  child: Text(
                    'Why this order breaks:',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w700,
                      color: roseInk,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 6.h),
            Text(
              warning,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.5.sp,
                height: 1.45,
                color: ElitePhaseHelper.primaryInk(context),
              ),
            ),
            StoryTranslateBar(
              text: warning,
              label: 'Translate explanation',
              accentColor: roseInk,
            ),
            SizedBox(height: 8.h),
            Align(
              alignment: Alignment.centerRight,
              child: ScaleButton(
                key: const Key('learn_restore_order_button'),
                debounceDuration: const Duration(milliseconds: 120),
                onTap: onRestore,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 12.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.indigo600,
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Text(
                      'Restore Order',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ).animate().fadeIn(duration: 180.ms).slideY(begin: -0.06, end: 0),
    );
  }
}

/// Explanation card shown when a Link Bridge is tapped in Break & Link Lab.
class StoryLinkWhyCard extends StatelessWidget {
  final LearnStoryLink link;

  const StoryLinkWhyCard({super.key, required this.link});

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    return Container(
      key: const Key('learn_link_why_card'),
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: AppColors.indigo500.withValues(alpha: dark ? 0.16 : 0.08),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: AppColors.indigo500.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${link.ruleTag}: "${link.fromPhrase}" → "${link.toPhrase}"',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.5.sp,
              fontWeight: FontWeight.w700,
              color: ElitePhaseHelper.accentInk(
                context,
                AppColors.indigo400,
                AppColors.indigo600,
              ),
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            link.whyItWorks,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 13.5.sp,
              height: 1.45,
              color: ElitePhaseHelper.primaryInk(context),
            ),
          ),
          StoryTranslateBar(
            text: '${link.ruleTag}: ${link.whyItWorks}',
            label: 'Translate rule',
          ),
        ],
      ),
    ).animate().fadeIn(duration: 180.ms).slideY(begin: 0.08, end: 0);
  }
}
