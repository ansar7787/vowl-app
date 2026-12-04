import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/presentation/widgets/vocabulary_translatable_area.dart';

/// Celebration banner shown when all category trays in Practice are completed.
class TopicPracticeCelebrationCard extends StatelessWidget {
  const TopicPracticeCelebrationCard({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: EdgeInsets.only(top: 8.h),
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate800 : Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: AppColors.emerald500.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.check_circle_rounded,
            color: AppColors.emerald500,
            size: 22.r,
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Word Groups Completed!',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.emerald500,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  'You anchored all words to their categories. Ready for the timed challenge!',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.white70 : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Helpful non-punitive coaching or hint banner shown in Practice
/// with high-contrast typography, TTS playback, 1-tap native translation, and optional dismiss.
class TopicPracticeCoachingBanner extends StatelessWidget {
  final String message;
  final bool isHint;
  final VoidCallback? onDismiss;

  const TopicPracticeCoachingBanner({
    super.key,
    required this.message,
    this.isHint = false,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isHint ? AppColors.indigo500 : AppColors.amber500;
    final textColor = isHint
        ? (isDark ? AppColors.indigo400 : AppColors.indigo600)
        : (isDark ? AppColors.amber400 : AppColors.amber900);

    return VocabularyTranslatableArea(
      textToTranslate: message,
      resetKey: '${isHint ? 'hint' : 'coach'}|$message',
      primaryColor: accent,
      buttonSize: 16,
      bannerMargin: EdgeInsets.only(top: 6.h),
      builder: (context, translateAction, translatedBanner) {
        return Container(
          margin: EdgeInsets.only(top: 4.h, bottom: 10.h),
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 9.h),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: isDark ? 0.14 : 0.10),
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: accent.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(
                    isHint
                        ? Icons.tips_and_updates_rounded
                        : Icons.lightbulb_outline_rounded,
                    color: accent,
                    size: 16.r,
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      message,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                    ),
                  ),
                  SizedBox(width: 4.w),
                  TtsSpeakerButtonWidget(
                    text: message,
                    color: accent,
                    size: 16.r,
                  ),
                  SizedBox(width: 2.w),
                  translateAction,
                  if (onDismiss != null) ...[
                    SizedBox(width: 2.w),
                    Semantics(
                      button: true,
                      label: 'Dismiss message',
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: onDismiss,
                          borderRadius: BorderRadius.circular(10.r),
                          child: Padding(
                            padding: EdgeInsets.all(3.r),
                            child: Icon(
                              Icons.close_rounded,
                              size: 15.r,
                              color: textColor.withValues(alpha: 0.75),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              ?translatedBanner,
            ],
          ),
        );
      },
    );
  }
}
