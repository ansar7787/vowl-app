import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_practice_controller.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/practice_story_mood_meter.dart';

/// Guided Story Sentiment Reverser mini-game for Antonym Search Practice.
class PracticeStoryReverserView extends StatelessWidget {
  final PracticeExerciseItem exercise;
  final String? activeSlotId;
  final Map<String, String> solvedSlots;
  final int shakeCount;
  final bool isComplete;
  final ValueChanged<String> onSelectSlot;
  final ValueChanged<String> onPickOption;
  final VoidCallback onSpeakStory;

  const PracticeStoryReverserView({
    super.key,
    required this.exercise,
    required this.activeSlotId,
    required this.solvedSlots,
    required this.shakeCount,
    required this.isComplete,
    required this.onSelectSlot,
    required this.onPickOption,
    required this.onSpeakStory,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final totalSlots = exercise.correctAnswers.length;
    final progress = totalSlots > 0
        ? (solvedSlots.length / totalSlots).clamp(0.0, 1.0)
        : 0.0;
    final activeOptions = activeSlotId != null
        ? (exercise.slotOptions[activeSlotId!] ?? const <String>[])
        : const <String>[];
    final activeOriginalWord = activeSlotId == null
        ? ''
        : (exercise.segments
                  .where((s) => s.isSlot && s.slotId == activeSlotId)
                  .map((s) => s.text)
                  .firstOrNull ??
              '');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PracticeStoryMoodMeter(
          title: exercise.storyTitle,
          progress: progress,
          isComplete: isComplete,
        ),
        SizedBox(height: 14.h),

        // ── Interactive Story Card ────────────────────────────────────────
        Container(
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: isDark ? AppColors.slate900 : Colors.white,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(
              color: isComplete
                  ? AppColors.emerald500.withValues(alpha: 0.5)
                  : (isDark ? AppColors.slate800 : AppColors.slate200),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: 8.h,
                children: exercise.segments.map((seg) {
                  if (!seg.isSlot || seg.slotId == null) {
                    return Text(
                      seg.text,
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 16.sp,
                        height: 1.65,
                        color: isDark ? AppColors.slate200 : AppColors.slate800,
                      ),
                    );
                  }

                  final id = seg.slotId!;
                  final solvedWord = solvedSlots[id];
                  final isSolved = solvedWord != null;
                  final isActive = activeSlotId == id;

                  return Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4.w),
                    child: ScaleButton(
                      onTap: isSolved ? null : () => onSelectSlot(id),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 5.h,
                        ),
                        decoration: BoxDecoration(
                          color: isSolved
                              ? AppColors.emerald500.withValues(alpha: 0.16)
                              : (isActive
                                    ? AppColors.indigo500.withValues(
                                        alpha: 0.18,
                                      )
                                    : AppColors.rose500.withValues(
                                        alpha: 0.12,
                                      )),
                          borderRadius: BorderRadius.circular(10.r),
                          border: Border.all(
                            color: isSolved
                                ? AppColors.emerald500
                                : (isActive
                                      ? AppColors.indigo500
                                      : AppColors.rose500.withValues(
                                          alpha: 0.5,
                                        )),
                            width: isActive ? 2 : 1.3,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isSolved) ...[
                              Icon(
                                Icons.check_rounded,
                                size: 15.r,
                                color: AppColors.emerald500,
                              ),
                              SizedBox(width: 4.w),
                            ],
                            Text(
                              isSolved ? solvedWord : seg.text,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 15.sp,
                                fontWeight: FontWeight.w800,
                                decoration: isSolved
                                    ? TextDecoration.none
                                    : TextDecoration.underline,
                                color: isSolved
                                    ? AppColors.emerald500
                                    : (isActive
                                          ? AppColors.indigo500
                                          : AppColors.rose500),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              if (isComplete) ...[
                SizedBox(height: 12.h),
                ScaleButton(
                  onTap: onSpeakStory,
                  child: Container(
                    constraints: BoxConstraints(minHeight: 44.h),
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.emerald500.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.volume_up_rounded,
                          color: AppColors.emerald500,
                          size: 18.r,
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          context.tr(
                            'antonym_search_ui.practice_hear_reversed',
                            fallback: 'Hear Reversed Story',
                          ),
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.emerald500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        SizedBox(height: 16.h),

        // ── Replacement Opposite Chips ────────────────────────────────────
        if (!isComplete && activeOptions.isNotEmpty)
          ShakeableWrapper(
            shakeCount: shakeCount,
            offset: 4,
            duration: const Duration(milliseconds: 220),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (activeOriginalWord.isNotEmpty)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.indigo500.withValues(
                        alpha: isDark ? 0.16 : 0.08,
                      ),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: AppColors.indigo500.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6.w,
                      runSpacing: 4.h,
                      children: [
                        Text(
                          context.tr(
                            'antonym_search_ui.practice_flip_label',
                            fallback: 'FLIP',
                          ),
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 10.5.sp,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: isDark
                                ? AppColors.indigo400
                                : AppColors.indigo600,
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.rose500.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6.r),
                          ),
                          child: Text(
                            activeOriginalWord.toUpperCase(),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w800,
                              color: AppColors.rose500,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 15.r,
                          color: isDark
                              ? AppColors.indigo400
                              : AppColors.indigo600,
                        ),
                        Text(
                          context.tr(
                            'antonym_search_ui.practice_pick_opposite_below',
                            fallback: 'Pick its opposite below',
                          ),
                          softWrap: true,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.5.sp,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? AppColors.slate200
                                : AppColors.slate800,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Text(
                    context.tr(
                      'antonym_search_ui.practice_pick_opposite_default',
                      fallback:
                          'PICK THE EXACT OPPOSITE TO FLIP THE HIGHLIGHTED WORD',
                    ),
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
                      color: isDark ? AppColors.slate400 : AppColors.slate600,
                    ),
                  ),
                SizedBox(height: 10.h),
                Wrap(
                  spacing: 10.w,
                  runSpacing: 10.h,
                  children: activeOptions.map((opt) {
                    return ScaleButton(
                      key: ValueKey(
                        '${exercise.storyTitle}_${activeSlotId}_$opt',
                      ),
                      onTap: () => onPickOption(opt),
                      child: Container(
                        constraints: BoxConstraints(
                          minWidth: 96.w,
                          minHeight: 48.h,
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 12.h,
                        ),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.slate900 : Colors.white,
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(
                            color: AppColors.indigo500.withValues(alpha: 0.45),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.indigo500.withValues(
                                alpha: 0.08,
                              ),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Text(
                          opt,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.white : AppColors.slate900,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
