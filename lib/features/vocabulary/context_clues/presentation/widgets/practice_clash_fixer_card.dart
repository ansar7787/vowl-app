import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/context_clues/data/models/context_clues_practice_item.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/context_clues_translatable_area.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/practice_clash_passage_view.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/widgets/practice_clue_wire_passage.dart';

/// Guided Contradiction Clash Fixer card:
/// Step 1: Spot the clashing clue inside the passage.
/// Step 2: Swap the broken word for the word that fits the context.
class PracticeClashFixerCard extends StatelessWidget {
  final ContextCluesPracticeItem item;
  final bool clueSpotted;
  final String? chosenRepairWord;
  final bool isSolved;
  final bool hintVisible;
  final String? feedbackMessage;
  final int shakeTick;
  final VoidCallback onSpotClashingClue;
  final VoidCallback onTapWrongPassageToken;
  final ValueChanged<String> onSelectRepairWord;

  const PracticeClashFixerCard({
    super.key,
    required this.item,
    required this.clueSpotted,
    required this.chosenRepairWord,
    required this.isSolved,
    required this.hintVisible,
    required this.feedbackMessage,
    required this.shakeTick,
    required this.onSpotClashingClue,
    required this.onTapWrongPassageToken,
    required this.onSelectRepairWord,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final passageText = isSolved
        ? item.passage.replaceFirst(item.wrongWord, item.correctRepair)
        : item.passage;

    return ShakeableWrapper(
      shakeCount: shakeTick,
      offset: 4.0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              color: isDark ? AppColors.slate900 : Colors.white,
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(
                color: isSolved
                    ? AppColors.emerald500.withValues(alpha: 0.5)
                    : (isDark ? AppColors.slate800 : AppColors.slate200),
                width: 1.4,
              ),
            ),
            child: ContextCluesTranslatableArea(
              textToTranslate: passageText,
              primaryColor: AppColors.indigo500,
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
                                color: AppColors.rose500.withValues(
                                  alpha: 0.14,
                                ),
                                borderRadius: BorderRadius.circular(8.r),
                              ),
                              child: Text(
                                'Fix the sentence',
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.rose500,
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
                                  color: AppColors.indigo500.withValues(
                                    alpha: 0.14,
                                  ),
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
                            text: passageText,
                            color: AppColors.indigo500,
                            size: 20.r,
                          ),
                        ],
                      ),
                    ],
                  ),
                  SizedBox(height: 10.h),
                  Text(
                    !clueSpotted
                        ? '1. Tap the words that show "${item.wrongWord}" does not fit.'
                        : (isSolved
                              ? 'Fixed! Now the sentence makes complete sense.'
                              : '2. Choose a better word to replace "${item.wrongWord}".'),
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.slate200 : AppColors.slate700,
                      height: 1.4,
                    ),
                  ),
                  SizedBox(height: 12.h),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(12.r),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.04)
                          : AppColors.slate50,
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: isDark
                            ? AppColors.slate800
                            : AppColors.slate200.withValues(alpha: 0.8),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!clueSpotted) ...[
                          Text(
                            'Tap a phrase in the sentence below',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? AppColors.amber400
                                  : AppColors.amber600,
                            ),
                          ),
                          SizedBox(height: 6.h),
                        ],
                        PracticeClashPassageView(
                          item: item,
                          clueSpotted: clueSpotted,
                          isSolved: isSolved,
                          isDark: isDark,
                          reduceMotion: reduceMotion,
                          onSpotClashingClue: onSpotClashingClue,
                          onTapWrongPassageToken: onTapWrongPassageToken,
                        ),
                      ],
                    ),
                  ),
                  ?translatedBanner,
                ],
              ),
            ),
          ),
          if (clueSpotted) ...[
            SizedBox(height: 14.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 6.h,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Choose the word that fits',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? Colors.amber.shade300
                        : Colors.amber.shade800,
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: (isSolved ? AppColors.emerald500 : AppColors.rose500)
                        .withValues(alpha: isDark ? 0.18 : 0.10),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(
                    isSolved
                        ? '${item.wrongWord} ➔ ${item.correctRepair}'
                        : '${item.wrongWord} ➔ ?',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700,
                      color: isSolved
                          ? AppColors.emerald500
                          : AppColors.rose500,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            Wrap(
              spacing: 10.w,
              runSpacing: 10.h,
              children: item.repairWords.map((word) {
                final isPicked = chosenRepairWord == word;
                final isRight =
                    word.toLowerCase() == item.correctRepair.toLowerCase();
                Color bg = isDark ? AppColors.slate900 : Colors.white;
                Color border = isDark ? AppColors.slate700 : AppColors.slate200;
                Color textColor = isDark ? Colors.white : AppColors.slate900;

                if (isSolved && isRight) {
                  bg = AppColors.emerald500.withValues(alpha: 0.14);
                  border = AppColors.emerald500;
                  textColor = AppColors.emerald500;
                } else if (isPicked && !isRight) {
                  bg = AppColors.rose500.withValues(alpha: 0.14);
                  border = AppColors.rose500;
                  textColor = AppColors.rose500;
                }

                return ScaleButton(
                  debounceDuration: const Duration(milliseconds: 140),
                  onTap: isSolved ? null : () => onSelectRepairWord(word),
                  child: Container(
                    constraints: BoxConstraints(minHeight: 48.h),
                    padding: EdgeInsets.symmetric(
                      horizontal: 18.w,
                      vertical: 12.h,
                    ),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(
                        color: border,
                        width: isPicked || (isSolved && isRight) ? 1.8 : 1.2,
                      ),
                    ),
                    child: Text(
                      word,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
          if (hintVisible) ...[
            SizedBox(height: 12.h),
            ClueWireInfoBanner(
              text: item.hint,
              color: AppColors.amber500,
              icon: Icons.lightbulb_rounded,
              isDark: isDark,
            ),
          ],
          if (feedbackMessage != null) ...[
            SizedBox(height: 12.h),
            ClueWireInfoBanner(
              text: feedbackMessage!,
              color: isSolved ? AppColors.emerald500 : AppColors.rose500,
              icon: isSolved ? Icons.check_circle_rounded : Icons.info_rounded,
              isDark: isDark,
            ),
          ],
        ],
      ),
    );
  }
}
