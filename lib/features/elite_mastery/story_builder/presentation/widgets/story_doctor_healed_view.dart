import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';
import '../controllers/story_builder_controller.dart';
import 'story_translate_bar.dart';

/// Friendly coaching card shown in Story Doctor when the user taps a healthy
/// line or an incorrect insertion gap (zero penalty).
class StoryDoctorCoachingCard extends StatelessWidget {
  final String message;

  const StoryDoctorCoachingCard({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const Key('practice_coaching_card'),
        padding: EdgeInsets.all(12.r),
        decoration: BoxDecoration(
          color: AppColors.amber500.withValues(alpha: dark ? 0.16 : 0.12),
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: AppColors.amber500.withValues(alpha: 0.6)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 18.r,
                  color: ElitePhaseHelper.accentInk(
                    context,
                    AppColors.amber400,
                    AppColors.amber600,
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    message,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13.5.sp,
                      height: 1.45,
                      color: ElitePhaseHelper.primaryInk(context),
                    ),
                  ),
                ),
              ],
            ),
            StoryTranslateBar(
              text: message,
              label: 'Translate feedback',
              accentColor: ElitePhaseHelper.accentInk(
                context,
                AppColors.amber400,
                AppColors.amber600,
              ),
            ),
          ],
        ),
      ).animate().fadeIn(duration: 180.ms),
    );
  }
}

/// Emerald celebration view shown once the user heals the Practice story.
class StoryDoctorHealedView extends StatelessWidget {
  final PracticeStoryItem item;
  final List<String> healedLines;
  final VoidCallback onListen;

  const StoryDoctorHealedView({
    super.key,
    required this.item,
    required this.healedLines,
    required this.onListen,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final fullText = healedLines.join(' ');
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald400,
      AppColors.emerald600,
    );

    return Semantics(
      liveRegion: true,
      child:
          Container(
                key: const Key('practice_healed_story_card'),
                padding: EdgeInsets.all(16.r),
                decoration: BoxDecoration(
                  color: AppColors.emerald500.withValues(
                    alpha: dark ? 0.14 : 0.08,
                  ),
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(color: AppColors.emerald500, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 18.r,
                          color: emeraldInk,
                        ),
                        SizedBox(width: 6.w),
                        Expanded(
                          child: Text(
                            'Story Fixed',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w700,
                              color: emeraldInk,
                            ),
                          ),
                        ),
                        ScaleButton(
                          key: const Key('practice_audio_button'),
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
                                borderRadius: BorderRadius.circular(10.r),
                                border: Border.all(
                                  color: AppColors.emerald500.withValues(
                                    alpha: 0.4,
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.volume_up_rounded,
                                    size: 16.r,
                                    color: emeraldInk,
                                  ),
                                  SizedBox(width: 4.w),
                                  Text(
                                    'Listen',
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 12.5.sp,
                                      fontWeight: FontWeight.w600,
                                      color: ElitePhaseHelper.primaryInk(
                                        context,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10.h),
                    Text(
                      fullText,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 14.5.sp,
                        height: 1.5,
                        fontWeight: FontWeight.w500,
                        color: ElitePhaseHelper.primaryInk(context),
                      ),
                    ),
                    StoryTranslateBar(
                      text: fullText,
                      label: 'Translate story',
                      accentColor: emeraldInk,
                    ),
                    if (item.healExplanation.isNotEmpty) ...[
                      SizedBox(height: 10.h),
                      Text(
                        item.healExplanation,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.5.sp,
                          height: 1.45,
                          color: ElitePhaseHelper.secondaryInk(context),
                        ),
                      ),
                      StoryTranslateBar(
                        text: item.healExplanation,
                        label: 'Translate explanation',
                        accentColor: emeraldInk,
                      ),
                    ],
                  ],
                ),
              )
              .animate()
              .fadeIn(duration: 220.ms)
              .scale(begin: const Offset(0.97, 0.97)),
    );
  }
}
