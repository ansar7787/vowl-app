import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/controllers/contextual_usage_phase_controller.dart';

/// Tactile 3-stop scrubber allowing learners to slide or tap across real-world
/// contexts for a word pair without test pressure.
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

    final progress = count > 1 ? activeIndex / (count - 1) : 1.0;
    final allDone = visitedIndices.length >= count;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(16.r),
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
                  fallback: 'SLIDE OR TAP SCENES',
                ),
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 10.5.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: isDark ? AppColors.slate400 : AppColors.slate500,
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: (allDone ? AppColors.emerald500 : AppColors.indigo500)
                      .withValues(alpha: isDark ? 0.2 : 0.1),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Text(
                  allDone
                      ? context.tr(
                          'contextual_usage_ui.explored_all',
                          args: ['$count'],
                          fallback: 'All $count explored ✓',
                        )
                      : context.tr(
                          'contextual_usage_ui.explored_count',
                          args: ['${visitedIndices.length}', '$count'],
                          fallback: '${visitedIndices.length}/$count explored',
                        ),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
                    color: allDone ? AppColors.emerald500 : AppColors.indigo500,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Row(
            children: List.generate(count, (i) {
              final scene = scenes[i];
              final isSelected = i == activeIndex;
              final isVisited = visitedIndices.contains(i);
              final accent = scene.isTrap
                  ? AppColors.amber500
                  : AppColors.indigo500;

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i < count - 1 ? 8.w : 0),
                  child: ScaleButton(
                    onTap: () => onStopSelected(i),
                    child: Semantics(
                      label: context.tr(
                        'contextual_usage_ui.scene_stop_a11y',
                        args: ['${i + 1}', scene.sceneLabel],
                        fallback: 'Context scene ${i + 1}: ${scene.sceneLabel}',
                      ),
                      selected: isSelected,
                      button: true,
                      child: AnimatedContainer(
                        key: Key('learn_scrubber_stop_$i'),
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        constraints: BoxConstraints(minHeight: 48.h),
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 8.h,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? accent.withValues(alpha: isDark ? 0.24 : 0.12)
                              : (isDark
                                    ? AppColors.slate800.withValues(alpha: 0.6)
                                    : AppColors.slate50),
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: isSelected
                                ? accent
                                : (isVisited
                                      ? accent.withValues(alpha: 0.45)
                                      : (isDark
                                            ? AppColors.slate700
                                            : AppColors.slate200)),
                            width: isSelected ? 1.8 : 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              scene.isTrap
                                  ? Icons.warning_amber_rounded
                                  : (isVisited
                                        ? Icons.check_circle_rounded
                                        : Icons.circle_outlined),
                              size: 14.r,
                              color: isSelected || isVisited
                                  ? accent
                                  : (isDark
                                        ? AppColors.slate400
                                        : AppColors.slate500),
                            ),
                            SizedBox(width: 4.w),
                            Flexible(
                              child: Text(
                                scene.sceneLabel,
                                textAlign: TextAlign.center,
                                softWrap: true,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 11.5.sp,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: isSelected
                                      ? (isDark
                                            ? Colors.white
                                            : AppColors.slate900)
                                      : (isDark
                                            ? AppColors.slate300
                                            : AppColors.slate700),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          SizedBox(height: 6.h),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 6.h,
              thumbShape: RoundSliderThumbShape(enabledThumbRadius: 9.r),
              overlayShape: RoundSliderOverlayShape(overlayRadius: 18.r),
              activeTrackColor: scenes[activeIndex].isTrap
                  ? AppColors.amber500
                  : AppColors.indigo500,
              inactiveTrackColor: isDark
                  ? AppColors.slate800
                  : AppColors.slate200,
              thumbColor: scenes[activeIndex].isTrap
                  ? AppColors.amber500
                  : AppColors.indigo500,
            ),
            child: Slider(
              key: const Key('learn_context_slider'),
              value: progress,
              min: 0,
              max: 1,
              divisions: count > 1 ? count - 1 : 1,
              onChanged: (val) {
                if (count <= 1) return;
                final next = (val * (count - 1)).round();
                onStopSelected(next);
              },
            ),
          ),
        ],
      ),
    );
  }
}
