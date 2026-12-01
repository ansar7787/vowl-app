import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/context_clues/data/models/context_clues_learn_item.dart';

/// Top header row displaying real-world context genre label, optional
/// translation toggle, and passage TTS button.
class LearnCardHeader extends StatelessWidget {
  final ContextCluesLearnItem item;
  final Widget? translateAction;

  const LearnCardHeader({super.key, required this.item, this.translateAction});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: AppColors.indigo500.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(item.topicEmoji, style: TextStyle(fontSize: 14.sp)),
                SizedBox(width: 6.w),
                Flexible(
                  child: Text(
                    '${item.contextLabel} • ${item.partOfSpeech}',
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.indigo500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (translateAction != null) ...[
              translateAction!,
              SizedBox(width: 6.w),
            ],
            TtsSpeakerButtonWidget(
              text: '${item.word}. ${item.contextSentence}',
              color: AppColors.indigo500,
              size: 22.r,
            ),
          ],
        ),
      ],
    );
  }
}

/// Optional plain-English helper gloss shown when tapping a supporting word.
class LearnHelperGlossBanner extends StatelessWidget {
  final String message;
  final bool isDark;

  const LearnHelperGlossBanner({
    super.key,
    required this.message,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: AppColors.indigo500.withValues(alpha: isDark ? 0.18 : 0.08),
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: AppColors.indigo500.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.translate_rounded, size: 16.r, color: AppColors.indigo500),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              message,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.slate200 : AppColors.slate700,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
