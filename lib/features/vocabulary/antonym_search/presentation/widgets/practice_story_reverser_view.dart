import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/controllers/antonym_practice_controller.dart';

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
    final percent = (progress * 100).round();
    final activeOptions = activeSlotId != null
        ? (exercise.slotOptions[activeSlotId!] ?? const <String>[])
        : const <String>[];

    final moodColor = Color.lerp(
      AppColors.rose500,
      AppColors.emerald500,
      progress,
    )!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Mood Reversal Meter ───────────────────────────────────────────
        Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: isDark ? AppColors.slate900 : Colors.white,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(
              color: moodColor.withValues(alpha: 0.35),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isComplete
                        ? Icons.sentiment_very_satisfied_rounded
                        : Icons.auto_fix_high_rounded,
                    color: moodColor,
                    size: 20.r,
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      exercise.storyTitle,
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : AppColors.slate900,
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 4.h,
                    ),
                    decoration: BoxDecoration(
                      color: moodColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Text(
                      '$percent% FLIPPED',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 10.5.sp,
                        fontWeight: FontWeight.w800,
                        color: moodColor,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10.h),
              ClipRRect(
                borderRadius: BorderRadius.circular(6.r),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: progress),
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  builder: (context, val, _) => LinearProgressIndicator(
                    value: val,
                    minHeight: 7.h,
                    backgroundColor: isDark
                        ? AppColors.slate800
                        : AppColors.slate200,
                    valueColor: AlwaysStoppedAnimation<Color>(moodColor),
                  ),
                ),
              ),
            ],
          ),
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
                        child: Text(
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
                          'Hear Reversed Story',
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
                Text(
                  'PICK THE EXACT OPPOSITE TO FLIP THE HIGHLIGHTED WORD',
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
