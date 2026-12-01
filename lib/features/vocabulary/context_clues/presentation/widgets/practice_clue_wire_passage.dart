import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/context_clues/data/models/context_clues_practice_item.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/context_clues_translatable_area.dart';

/// Top passage card displaying the target clue words in [PracticeClueWireBoard].
class ClueWirePassageCard extends StatelessWidget {
  final ContextCluesPracticeItem item;
  final bool isDark;

  const ClueWirePassageCard({
    super.key,
    required this.item,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final targetWords = item.pairs.map((p) => p.word.toLowerCase()).toSet();
    final rawWords = item.passage.split(RegExp(r'\s+'));

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: isDark ? AppColors.slate800 : AppColors.slate200,
          width: 1.4,
        ),
      ),
      child: ContextCluesTranslatableArea(
        textToTranslate: item.passage,
        primaryColor: Colors.amber.shade700,
        buttonSize: 18,
        bannerMargin: EdgeInsets.only(top: 10.h),
        builder: (context, translateAction, translatedBanner) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Wrap(
                    spacing: 6.w,
                    runSpacing: 4.h,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 4.h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Text(
                          'Match meanings',
                          softWrap: true,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? Colors.amber.shade300
                                : Colors.amber.shade800,
                          ),
                        ),
                      ),
                      if (item.isReviewFlashback)
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.indigo500.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                          child: Text(
                            'Review',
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
                SizedBox(width: 8.w),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    translateAction,
                    SizedBox(width: 6.w),
                    TtsSpeakerButtonWidget(
                      text: item.passage,
                      color: Colors.amber.shade600,
                      size: 20.r,
                    ),
                  ],
                ),
              ],
            ),
            SizedBox(height: 10.h),
            Text.rich(
              TextSpan(
                children: rawWords.map((token) {
                  final clean = token.toLowerCase().replaceAll(
                    RegExp(r'[^a-z0-9-]'),
                    '',
                  );
                  final isTarget = targetWords.contains(clean);
                  return TextSpan(
                    text: '$token ',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 16.sp,
                      height: 1.5,
                      fontWeight: isTarget ? FontWeight.w700 : FontWeight.w500,
                      color: isTarget
                          ? (isDark ? AppColors.indigo400 : AppColors.indigo600)
                          : (isDark ? AppColors.slate200 : AppColors.slate800),
                      decoration: isTarget
                          ? TextDecoration.underline
                          : TextDecoration.none,
                    ),
                  );
                }).toList(),
              ),
              softWrap: true,
            ),
            ?translatedBanner,
          ],
        ),
      ),
    );
  }
}

/// Status or hint banner shown below [PracticeClueWireBoard].
class ClueWireInfoBanner extends StatelessWidget {
  final String text;
  final Color color;
  final IconData icon;
  final bool isDark;

  const ClueWireInfoBanner({
    super.key,
    required this.text,
    required this.color,
    required this.icon,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.15 : 0.09),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: ContextCluesTranslatableArea(
        textToTranslate: text,
        primaryColor: color,
        buttonSize: 17,
        bannerMargin: EdgeInsets.only(top: 8.h),
        builder: (context, translateAction, translatedBanner) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 18.r, color: color),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    text,
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : AppColors.slate900,
                      height: 1.4,
                    ),
                  ),
                ),
                SizedBox(width: 6.w),
                translateAction,
              ],
            ),
            ?translatedBanner,
          ],
        ),
      ),
    );
  }
}
