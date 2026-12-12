import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/models/idiom_practice_models.dart';
import 'package:vowl/features/elite_mastery/idiom_match/presentation/widgets/idiom_surface_style.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Wrap of matched pair chips with tap-to-hear & subtle replay markers on stumbled pairs.
class IdiomMatchedChipsRow extends StatelessWidget {
  final IdiomPracticeBoard board;
  final Set<int> matchedPairIndices;
  final Set<int> trippedPairIndices;
  final ValueChanged<int> onReviewMatchedPair;

  const IdiomMatchedChipsRow({
    super.key,
    required this.board,
    required this.matchedPairIndices,
    required this.trippedPairIndices,
    required this.onReviewMatchedPair,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final catAccent = IdiomSurfaceStyle.categoryAccent(context);
    final catTextInk = IdiomSurfaceStyle.categoryTextInk(context);
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald400,
      AppColors.emerald600,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Matched (${matchedPairIndices.length}/${board.pairs.length}) — tap any to hear again',
          softWrap: true,
          style: IdiomSurfaceStyle.eyebrowStyle(emeraldInk),
        ),
        SizedBox(height: 8.h),
        Wrap(
          spacing: 8.w,
          runSpacing: 8.h,
          children: [
            for (final pairIdx in matchedPairIndices)
              if (pairIdx >= 0 && pairIdx < board.pairs.length)
                ScaleButton(
                  key: Key('practice_matched_chip_$pairIdx'),
                  onTap: () => onReviewMatchedPair(pairIdx),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.emerald500.withValues(
                          alpha: dark ? 0.16 : 0.1,
                        ),
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: trippedPairIndices.contains(pairIdx)
                              ? catAccent
                              : AppColors.emerald500,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            trippedPairIndices.contains(pairIdx)
                                ? Icons.replay_rounded
                                : Icons.volume_up_rounded,
                            size: 16.sp,
                            color: trippedPairIndices.contains(pairIdx)
                                ? catTextInk
                                : emeraldInk,
                          ),
                          SizedBox(width: 6.w),
                          Flexible(
                            child: Text(
                              board.pairs[pairIdx].idiom,
                              softWrap: true,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 13.5.sp,
                                fontWeight: FontWeight.w600,
                                color: primaryInk,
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
      ],
    );
  }
}

/// Displays calm educational match or trap feedback beneath the Connections board.
class IdiomConnectionsFeedback extends StatelessWidget {
  final String feedbackText;
  final bool isMatch;

  const IdiomConnectionsFeedback({
    super.key,
    required this.feedbackText,
    required this.isMatch,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald400,
      AppColors.emerald600,
    );
    final roseInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.rose500,
      AppColors.rose700,
    );
    final accent = isMatch ? emeraldInk : roseInk;

    return Semantics(
      liveRegion: true,
      child: Container(
        key: const Key('practice_board_feedback'),
        padding: EdgeInsets.all(14.r),
        decoration: BoxDecoration(
          color: (isMatch ? AppColors.emerald500 : AppColors.rose500)
              .withValues(alpha: dark ? 0.14 : 0.08),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: accent),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isMatch
                      ? Icons.check_circle_rounded
                      : Icons.info_outline_rounded,
                  size: 17.sp,
                  color: accent,
                ),
                SizedBox(width: 6.w),
                Expanded(
                  child: Text(
                    isMatch ? 'Natural match' : 'Look closely',
                    softWrap: true,
                    style: IdiomSurfaceStyle.eyebrowStyle(accent),
                  ),
                ),
              ],
            ),
            SizedBox(height: 6.h),
            Text(
              feedbackText,
              softWrap: true,
              style: IdiomSurfaceStyle.bodyStyle(primaryInk),
            ),
            IdiomSurfaceStyle.translateBar(
              context,
              buttonKey: const Key('practice_board_feedback_translate_button'),
              toggleKey: const Key('practice_board_feedback_translate_toggle'),
              text: feedbackText,
              accentColor: accent,
            ),
          ],
        ),
      ),
    );
  }
}
