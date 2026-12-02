import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_models.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/presentation/widgets/phrasal_translate_bar.dart';

/// Practice Mini-Game 3: Daily 2-Beat Pair (sequential or opposite actions).
class PracticeDailyPairView extends StatelessWidget {
  final DailyPairExercise exercise;
  final String? step1Choice;
  final String? step2Choice;
  final Color primaryColor;
  final void Function(int step, String particle) onSelectStep;

  const PracticeDailyPairView({
    super.key,
    required this.exercise,
    required this.step1Choice,
    required this.step2Choice,
    required this.primaryColor,
    required this.onSelectStep,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          exercise.title,
          textAlign: TextAlign.center,
          softWrap: true,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 16.sp,
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white : AppColors.slate900,
          ),
        ),
        SizedBox(height: 12.h),
        _PairStepCard(
          stepNumber: 1,
          cue: exercise.step1Cue,
          verb: exercise.step1Verb,
          target: exercise.step1Target,
          selected: step1Choice,
          options: exercise.step1Options,
          primaryColor: primaryColor,
          isDark: isDark,
          onSelect: (p) => onSelectStep(1, p),
        ),
        Padding(
          padding: EdgeInsets.symmetric(vertical: 6.h),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.south_rounded,
                size: 18.r,
                color: step1Choice == exercise.step1Target
                    ? AppColors.emerald500
                    : primaryColor.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
        _PairStepCard(
          stepNumber: 2,
          cue: exercise.step2Cue,
          verb: exercise.step2Verb,
          target: exercise.step2Target,
          selected: step2Choice,
          options: exercise.step2Options,
          primaryColor: primaryColor,
          isDark: isDark,
          onSelect: (p) => onSelectStep(2, p),
        ),
        SizedBox(height: 10.h),
        PhrasalTranslateBar(
          originalText: '${exercise.step1Cue}\n${exercise.step2Cue}',
          accentColor: primaryColor,
          label: 'Translate cues',
        ),
      ],
    );
  }
}

class _PairStepCard extends StatelessWidget {
  final int stepNumber;
  final String cue;
  final String verb;
  final String target;
  final String? selected;
  final List<String> options;
  final Color primaryColor;
  final bool isDark;
  final ValueChanged<String> onSelect;

  const _PairStepCard({
    required this.stepNumber,
    required this.cue,
    required this.verb,
    required this.target,
    required this.selected,
    required this.options,
    required this.primaryColor,
    required this.isDark,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isStepLocked = selected == target;
    final accent = isStepLocked ? AppColors.emerald500 : primaryColor;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: isStepLocked
            ? AppColors.emerald500.withValues(alpha: isDark ? 0.14 : 0.08)
            : (isDark ? AppColors.slate900 : Colors.white),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isStepLocked
              ? AppColors.emerald500
              : (isDark ? AppColors.slate800 : AppColors.slate200),
          width: isStepLocked ? 1.8 : 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Text(
                  'Part $stepNumber',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: accent,
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  '$verb ${isStepLocked ? target : '___'}',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            cue,
            softWrap: true,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 14.sp,
              fontWeight: FontWeight.w400,
              color: isDark ? AppColors.slate200 : AppColors.slate800,
              height: 1.4,
            ),
          ),
          SizedBox(height: 10.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: options.map((opt) {
              final isPicked = selected == opt;
              return ScaleButton(
                debounceDuration: const Duration(milliseconds: 180),
                onTap: isStepLocked ? null : () => onSelect(opt),
                child: Container(
                  constraints: BoxConstraints(minWidth: 78.w, minHeight: 48.h),
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: isPicked
                        ? AppColors.emerald500
                        : (isDark ? AppColors.slate800 : AppColors.slate100),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Text(
                    opt,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                      color: isPicked
                          ? Colors.white
                          : (isDark ? Colors.white : AppColors.slate900),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
