import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/controllers/contextual_usage_phase_controller.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/theme/contextual_usage_tokens.dart';

/// Clean stacked 3-stop example selector allowing learners to tap across
/// real-world contexts for a word pair without narrow multi-line wrapping.
class LearnContextScrubberBar extends StatelessWidget {
  final List<ContextSceneStop> scenes;
  final int activeIndex;
  final Set<int> visitedIndices;
  final ValueChanged<int> onStopSelected;
  final bool isDark;

  const LearnContextScrubberBar({
    super.key,
    required this.scenes,
    required this.activeIndex,
    required this.visitedIndices,
    required this.onStopSelected,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final count = scenes.length;
    if (count == 0) return const SizedBox.shrink();

    final allDone = visitedIndices.length >= count;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: ContextualUsageTokens.cardSurface(isDark),
        borderRadius: BorderRadius.circular(ContextualUsageTokens.cardRadius),
        border: Border.all(
          color: isDark ? AppColors.slate800 : AppColors.slate200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8.w,
            runSpacing: 4.h,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                context.tr(
                  'contextual_usage_ui.scrubber_header',
                  fallback: 'Examples',
                ),
                style: ContextualUsageTokens.label(
                  ContextualUsageTokens.mutedText(isDark),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: (allDone ? AppColors.emerald500 : AppColors.indigo500)
                      .withValues(alpha: isDark ? 0.18 : 0.1),
                  borderRadius: BorderRadius.circular(
                    ContextualUsageTokens.tagRadius,
                  ),
                ),
                child: Text(
                  allDone
                      ? context.tr(
                          'contextual_usage_ui.explored_all',
                          args: ['$count'],
                          fallback: 'All $count viewed ✓',
                        )
                      : context.tr(
                          'contextual_usage_ui.explored_count',
                          args: ['${visitedIndices.length}', '$count'],
                          fallback: '${visitedIndices.length} of $count viewed',
                        ),
                  style: ContextualUsageTokens.label(
                    allDone ? AppColors.emerald500 : AppColors.indigo500,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: List.generate(count, (i) {
              final scene = scenes[i];
              final isSelected = i == activeIndex;
              final isVisited = visitedIndices.contains(i);
              final accent = scene.isTrap
                  ? AppColors.amber500
                  : AppColors.indigo500;
              final badgeColor = isSelected
                  ? accent
                  : (isVisited
                        ? accent.withValues(alpha: 0.75)
                        : (isDark ? AppColors.slate700 : AppColors.slate300));

              return Padding(
                padding: EdgeInsets.only(bottom: i < count - 1 ? 8.h : 0),
                child: ScaleButton(
                  onTap: () => onStopSelected(i),
                  child: Semantics(
                    label: context.tr(
                      'contextual_usage_ui.scene_stop_a11y',
                      args: ['${i + 1}', scene.sceneLabel],
                      fallback: 'Example ${i + 1}: ${scene.sceneLabel}',
                    ),
                    selected: isSelected,
                    button: true,
                    child: AnimatedContainer(
                      key: Key('learn_scrubber_stop_$i'),
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      constraints: BoxConstraints(minHeight: 48.h),
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 10.h,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? accent.withValues(alpha: isDark ? 0.22 : 0.1)
                            : ContextualUsageTokens.innerSurface(isDark),
                        borderRadius: BorderRadius.circular(
                          ContextualUsageTokens.innerRadius,
                        ),
                        border: Border.all(
                          color: isSelected
                              ? accent
                              : (isVisited
                                    ? accent.withValues(alpha: 0.35)
                                    : ContextualUsageTokens.borderNeutral(
                                        isDark,
                                      )),
                          width: isSelected ? 1.6 : 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 26.r,
                            height: 26.r,
                            decoration: BoxDecoration(
                              color: isSelected || isVisited
                                  ? badgeColor.withValues(
                                      alpha: isSelected ? 1.0 : 0.16,
                                    )
                                  : (isDark
                                        ? AppColors.slate800
                                        : AppColors.slate200),
                              borderRadius: BorderRadius.circular(8.r),
                            ),
                            alignment: Alignment.center,
                            child: scene.isTrap
                                ? Icon(
                                    Icons.warning_amber_rounded,
                                    size: 15.r,
                                    color: isSelected ? Colors.white : accent,
                                  )
                                : (isVisited && !isSelected
                                      ? Icon(
                                          Icons.check_rounded,
                                          size: 15.r,
                                          color: accent,
                                        )
                                      : Text(
                                          '${i + 1}',
                                          style: ContextualUsageTokens.label(
                                            isSelected
                                                ? Colors.white
                                                : (isDark
                                                      ? AppColors.slate300
                                                      : AppColors.slate700),
                                            weight: FontWeight.w700,
                                          ),
                                        )),
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  scene.sceneLabel,
                                  softWrap: true,
                                  style: ContextualUsageTokens.body(
                                    isSelected
                                        ? (isDark
                                              ? Colors.white
                                              : AppColors.slate900)
                                        : (isDark
                                              ? AppColors.slate200
                                              : AppColors.slate800),
                                    weight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                  ),
                                ),
                                if (scene.contextTag.trim().isNotEmpty) ...[
                                  SizedBox(height: 2.h),
                                  Text(
                                    scene.contextTag,
                                    softWrap: true,
                                    style: ContextualUsageTokens.label(
                                      isSelected
                                          ? accent
                                          : ContextualUsageTokens.mutedText(
                                              isDark,
                                            ),
                                      weight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Icon(
                            isSelected
                                ? Icons.radio_button_checked_rounded
                                : Icons.chevron_right_rounded,
                            size: 18.r,
                            color: isSelected
                                ? accent
                                : ContextualUsageTokens.mutedText(isDark),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
