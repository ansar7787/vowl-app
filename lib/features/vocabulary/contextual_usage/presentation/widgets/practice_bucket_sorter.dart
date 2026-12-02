import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/controllers/contextual_usage_phase_controller.dart';

/// Step 1 of Practice: sorts 3 real-world scenario cards into 2 scaffolded
/// Usage Rule Buckets via tap or drag-drop, with forgiving coaching on mistakes.
class PracticeBucketSorter extends StatelessWidget {
  final List<ContextBucketRule> buckets;
  final List<ContextSortCard> sortCards;
  final int activeCardIndex;
  final bool hintActive;
  final int shakeCount;
  final ValueChanged<String> onBucketSelected;
  final bool isDark;

  const PracticeBucketSorter({
    super.key,
    required this.buckets,
    required this.sortCards,
    required this.activeCardIndex,
    required this.hintActive,
    required this.shakeCount,
    required this.onBucketSelected,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final total = sortCards.length;
    final allSorted = activeCardIndex >= total;
    final activeCard = allSorted ? null : sortCards[activeCardIndex];
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Flexible(
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: AppColors.amber500.withValues(
                    alpha: isDark ? 0.2 : 0.14,
                  ),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Text(
                  allSorted
                      ? 'STEP 1 COMPLETE • $total/$total SORTED'
                      : 'STEP 1: SORT INTO RULE BUCKET (${activeCardIndex + 1}/$total)',
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: isDark
                        ? Colors.amber.shade300
                        : Colors.amber.shade800,
                  ),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 10.h),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.generate(buckets.length, (i) {
            final bucket = buckets[i];
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: i < buckets.length - 1 ? 10.w : 0,
                ),
                child: DragTarget<String>(
                  onWillAcceptWithDetails: (_) => !allSorted,
                  onAcceptWithDetails: (_) => onBucketSelected(bucket.id),
                  builder: (context, candidates, _) {
                    final isHover = candidates.isNotEmpty;
                    return ScaleButton(
                      onTap: allSorted
                          ? () {}
                          : () => onBucketSelected(bucket.id),
                      child: Semantics(
                        label: 'Bucket ${bucket.word}: ${bucket.ruleLabel}',
                        button: !allSorted,
                        child: AnimatedContainer(
                          key: Key('practice_bucket_${bucket.id}'),
                          duration: reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 180),
                          constraints: BoxConstraints(minHeight: 78.h),
                          padding: EdgeInsets.all(12.w),
                          decoration: BoxDecoration(
                            color: isHover
                                ? AppColors.amber500.withValues(alpha: 0.2)
                                : (isDark ? AppColors.slate900 : Colors.white),
                            borderRadius: BorderRadius.circular(16.r),
                            border: Border.all(
                              color: isHover
                                  ? AppColors.amber500
                                  : (allSorted
                                        ? AppColors.emerald500.withValues(
                                            alpha: 0.5,
                                          )
                                        : AppColors.amber500.withValues(
                                            alpha: 0.45,
                                          )),
                              width: isHover ? 2.2 : 1.5,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                bucket.word,
                                textAlign: TextAlign.center,
                                softWrap: true,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 15.sp,
                                  fontWeight: FontWeight.w800,
                                  color: isDark
                                      ? Colors.white
                                      : AppColors.slate900,
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                bucket.ruleLabel,
                                textAlign: TextAlign.center,
                                softWrap: true,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 11.5.sp,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? Colors.amber.shade200
                                      : Colors.amber.shade900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          }),
        ),
        if (activeCard != null) ...[
          SizedBox(height: 12.h),
          ShakeableWrapper(
            shakeCount: shakeCount,
            offset: 4.0,
            duration: const Duration(milliseconds: 260),
            child: Draggable<String>(
              data: activeCard.id,
              feedback: Material(
                color: Colors.transparent,
                child: SizedBox(
                  width: 300.w,
                  child: _ScenarioCardBox(
                    card: activeCard,
                    hintActive: hintActive,
                    isDark: isDark,
                    isDragging: true,
                  ),
                ),
              ),
              childWhenDragging: Opacity(
                opacity: 0.35,
                child: _ScenarioCardBox(
                  card: activeCard,
                  hintActive: hintActive,
                  isDark: isDark,
                ),
              ),
              child:
                  _ScenarioCardBox(
                        card: activeCard,
                        hintActive: hintActive,
                        isDark: isDark,
                      )
                      .animate(key: ValueKey(activeCard.id))
                      .fadeIn(duration: reduceMotion ? 0.ms : 220.ms),
            ),
          ),
        ],
      ],
    );
  }
}

class _ScenarioCardBox extends StatelessWidget {
  final ContextSortCard card;
  final bool hintActive;
  final bool isDark;
  final bool isDragging;

  const _ScenarioCardBox({
    required this.card,
    required this.hintActive,
    required this.isDark,
    this.isDragging = false,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        key: Key('practice_sort_card_${card.id}'),
        width: double.infinity,
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: isDark ? AppColors.slate900 : Colors.white,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(
            color: hintActive
                ? AppColors.amber500
                : (isDark ? AppColors.slate700 : AppColors.slate200),
            width: isDragging || hintActive ? 1.8 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.06),
              blurRadius: isDragging ? 14 : 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Drag onto a bucket above or tap a bucket:',
              textAlign: TextAlign.center,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.slate400 : AppColors.slate500,
              ),
            ),
            SizedBox(height: 10.h),
            Text.rich(
              TextSpan(children: _buildHighlightedSentence(card)),
              textAlign: TextAlign.center,
              softWrap: true,
            ),
          ],
        ),
      ),
    );
  }

  List<InlineSpan> _buildHighlightedSentence(ContextSortCard card) {
    final text = card.sentence;
    final baseStyle = TextStyle(
      fontFamily: 'Outfit',
      fontSize: 16.sp,
      height: 1.45,
      fontWeight: FontWeight.w600,
      color: isDark ? Colors.white : AppColors.slate900,
    );

    if (!hintActive || card.clueWord.isEmpty) {
      return [TextSpan(text: text, style: baseStyle)];
    }

    final lowerText = text.toLowerCase();
    final lowerClue = card.clueWord.toLowerCase();
    final matchIdx = lowerText.indexOf(lowerClue);
    if (matchIdx == -1) {
      return [
        TextSpan(text: text, style: baseStyle),
        TextSpan(
          text: '\nClue: ${card.clueWord}',
          style: baseStyle.copyWith(
            fontSize: 13.sp,
            color: AppColors.amber500,
            fontWeight: FontWeight.w700,
          ),
        ),
      ];
    }

    final endIdx = matchIdx + card.clueWord.length;
    return [
      if (matchIdx > 0)
        TextSpan(text: text.substring(0, matchIdx), style: baseStyle),
      TextSpan(
        text: text.substring(matchIdx, endIdx),
        style: baseStyle.copyWith(
          color: AppColors.amber500,
          fontWeight: FontWeight.w800,
          decoration: TextDecoration.underline,
          decorationThickness: 2,
        ),
      ),
      if (endIdx < text.length)
        TextSpan(text: text.substring(endIdx), style: baseStyle),
    ];
  }
}
