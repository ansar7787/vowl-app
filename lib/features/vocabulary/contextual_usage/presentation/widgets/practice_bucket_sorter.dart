import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/controllers/contextual_usage_phase_controller.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/practice_scenario_card.dart';

/// Step 1 of Practice: sorts 3 real-world scenario cards into 2 scaffolded
/// Usage Rule Buckets via tap or drag-drop, collapsing into a clean summary
/// pill once Step 1 is complete so Step 2 stays prominent.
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

    if (allSorted) {
      return Container(
        key: const Key('practice_step1_summary'),
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: AppColors.emerald500.withValues(alpha: isDark ? 0.16 : 0.1),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: AppColors.emerald500.withValues(alpha: 0.45),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.emerald500,
                  size: 18.r,
                ),
                SizedBox(width: 6.w),
                Flexible(
                  child: Text(
                    context.tr(
                      'contextual_usage_ui.step1_complete',
                      args: ['$total', '$total'],
                      fallback: 'STEP 1 COMPLETE • $total/$total SORTED',
                    ),
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w800,
                      color: AppColors.emerald500,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 6.h),
            Wrap(
              spacing: 6.w,
              runSpacing: 4.h,
              children: buckets
                  .map(
                    (b) => Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 3.h,
                      ),
                      decoration: BoxDecoration(
                        color: (isDark ? AppColors.slate900 : Colors.white)
                            .withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(8.r),
                        border: Border.all(
                          color: AppColors.emerald500.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        '${b.word}: ${b.ruleLabel}',
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white70 : AppColors.slate700,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8.w,
          runSpacing: 6.h,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: AppColors.amber500.withValues(
                  alpha: isDark ? 0.2 : 0.14,
                ),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Text(
                context.tr(
                  'contextual_usage_ui.step1_header',
                  args: ['${activeCardIndex + 1}', '$total'],
                  fallback:
                      'STEP 1: SORT INTO RULE BUCKET (${activeCardIndex + 1}/$total)',
                ),
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: isDark ? Colors.amber.shade300 : Colors.amber.shade800,
                ),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(total, (i) {
                final done = i < activeCardIndex;
                final current = i == activeCardIndex;
                return Container(
                  width: current ? 18.w : 8.w,
                  height: 8.h,
                  margin: EdgeInsets.only(left: i > 0 ? 4.w : 0),
                  decoration: BoxDecoration(
                    color: done
                        ? AppColors.emerald500
                        : (current
                              ? AppColors.amber500
                              : (isDark
                                    ? AppColors.slate700
                                    : AppColors.slate300)),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                );
              }),
            ),
          ],
        ),
        SizedBox(height: 10.h),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.generate(buckets.length, (i) {
            final bucket = buckets[i];
            final pinnedCount = sortCards
                .take(activeCardIndex)
                .where((c) => c.correctBucket == bucket.id)
                .length;

            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: i < buckets.length - 1 ? 10.w : 0,
                ),
                child: DragTarget<String>(
                  onWillAcceptWithDetails: (_) => true,
                  onAcceptWithDetails: (_) => onBucketSelected(bucket.id),
                  builder: (context, candidates, _) {
                    final isHover = candidates.isNotEmpty;
                    return ScaleButton(
                      onTap: () => onBucketSelected(bucket.id),
                      child: Semantics(
                        label: 'Bucket ${bucket.word}: ${bucket.ruleLabel}',
                        button: true,
                        child: AnimatedContainer(
                          key: Key('practice_bucket_${bucket.id}'),
                          duration: reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 180),
                          constraints: BoxConstraints(minHeight: 82.h),
                          padding: EdgeInsets.all(12.w),
                          decoration: BoxDecoration(
                            color: isHover
                                ? AppColors.amber500.withValues(alpha: 0.2)
                                : (isDark ? AppColors.slate900 : Colors.white),
                            borderRadius: BorderRadius.circular(16.r),
                            border: Border.all(
                              color: isHover
                                  ? AppColors.amber500
                                  : AppColors.amber500.withValues(alpha: 0.45),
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
                              if (pinnedCount > 0) ...[
                                SizedBox(height: 6.h),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 8.w,
                                    vertical: 2.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.emerald500.withValues(
                                      alpha: 0.16,
                                    ),
                                    borderRadius: BorderRadius.circular(8.r),
                                  ),
                                  child: Text(
                                    context.tr(
                                      'contextual_usage_ui.matched_count',
                                      args: ['$pinnedCount'],
                                      fallback: '$pinnedCount matched ✓',
                                    ),
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 10.5.sp,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.emerald500,
                                    ),
                                  ),
                                ),
                              ],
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
                  child: PracticeScenarioCard(
                    card: activeCard,
                    hintActive: hintActive,
                    isDark: isDark,
                    isDragging: true,
                  ),
                ),
              ),
              childWhenDragging: Opacity(
                opacity: 0.35,
                child: PracticeScenarioCard(
                  card: activeCard,
                  hintActive: hintActive,
                  isDark: isDark,
                ),
              ),
              child:
                  PracticeScenarioCard(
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
