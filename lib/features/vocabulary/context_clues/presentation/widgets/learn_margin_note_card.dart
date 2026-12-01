import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/features/vocabulary/context_clues/data/datasources/context_clues_weak_vault.dart';
import 'package:vowl/features/vocabulary/context_clues/data/models/context_clues_learn_item.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/context_clues_translatable_area.dart';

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
      child: ContextCluesTranslatableArea(
        textToTranslate:
            '${item.word}: ${item.plainMeaning}. ${item.marginRule}',
        primaryColor: AppColors.emerald500,
        buttonSize: 17,
        bannerMargin: EdgeInsets.only(top: 10.h),
        builder: (context, translateAction, translatedBanner) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Flexible(
                  child: Wrap(
                    spacing: 8.w,
                    runSpacing: 6.h,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 4.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.emerald500,
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Text(
                          '${item.word.toUpperCase()} = ${item.plainMeaning}',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Text(
                        '${ContextCluesWeakVault.formatClueType(item.clueType)} clue',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.emerald400
                              : AppColors.emerald600,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 6.w),
                translateAction,
              ],
            ),
            SizedBox(height: 8.h),
            Text(
              item.marginRule,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 14.sp,
                fontWeight: FontWeight.w500,
                color: isDark ? AppColors.slate200 : AppColors.slate800,
                height: 1.45,
              ),
            ),
            ?translatedBanner,
            if (item.collocations.isNotEmpty) ...[
              SizedBox(height: 10.h),
              Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: item.collocations
                    .map(
                      (phrase) => ScaleButton(
                        onTap: () {
                          if (di.sl.isRegistered<HapticService>()) {
                            di.sl<HapticService>().selection();
                          }
                          if (di.sl.isRegistered<TtsService>()) {
                            di.sl<TtsService>().speak(phrase);
                          }
                        },
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: 44.h),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12.w,
                              vertical: 8.h,
                            ),
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.slate800 : Colors.white,
                              borderRadius: BorderRadius.circular(10.r),
                              border: Border.all(
                                color: AppColors.emerald500.withValues(
                                  alpha: isDark ? 0.45 : 0.35,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.volume_up_rounded,
                                  size: 15.r,
                                  color: AppColors.emerald500,
                                ),
                                SizedBox(width: 6.w),
                                Flexible(
                                  child: Text(
                                    phrase,
                                    softWrap: true,
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 13.sp,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? AppColors.slate200
                                          : AppColors.slate700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );

    if (reduceMotion) return note;
    return note.animate().fadeIn(duration: 240.ms).slideY(begin: 0.08, end: 0);
  }
}
