import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/phrasal_verbs/data/phrasal_verbs_phase_models.dart';

/// Compact toggle pill switching between Timeline and Real Chat views.
class DominoModeTogglePill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final Color primaryColor;
  final bool isDark;
  final VoidCallback onTap;

  const DominoModeTogglePill({
    super.key,
    required this.label,
    required this.icon,
    required this.active,
    required this.primaryColor,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ScaleButton(
      debounceDuration: const Duration(milliseconds: 180),
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: 48.h),
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: active
              ? primaryColor
              : (isDark ? AppColors.slate800 : AppColors.slate100),
          borderRadius: BorderRadius.circular(10.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15.r,
              color: active
                  ? Colors.white
                  : (isDark ? AppColors.slate300 : AppColors.slate700),
            ),
            SizedBox(width: 5.w),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: active
                    ? Colors.white
                    : (isDark ? AppColors.slate200 : AppColors.slate700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 2-bubble conversational view of an [ActionDominoExercise].
class DominoChatScenarioCard extends StatelessWidget {
  final ActionDominoExercise exercise;
  final String? selectedParticle;
  final bool isSolved;
  final Color primaryColor;
  final Color bridgeColor;
  final bool isDark;

  const DominoChatScenarioCard({
    super.key,
    required this.exercise,
    required this.selectedParticle,
    required this.isSolved,
    required this.primaryColor,
    required this.bridgeColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final slotPhrase = isSolved && selectedParticle != null
        ? '${exercise.verb} $selectedParticle'
        : '${exercise.verb} [ ? ]';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: isDark ? AppColors.slate900 : Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16.r),
                topRight: Radius.circular(16.r),
                bottomRight: Radius.circular(16.r),
              ),
              border: Border.all(
                color: isDark ? AppColors.slate800 : AppColors.slate200,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${exercise.triggerEmoji} Situation',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: primaryColor,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  exercise.trigger,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w400,
                    color: isDark ? Colors.white : AppColors.slate900,
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 10.h),
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: bridgeColor.withValues(alpha: isDark ? 0.18 : 0.12),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16.r),
                topRight: Radius.circular(16.r),
                bottomLeft: Radius.circular(16.r),
              ),
              border: Border.all(color: bridgeColor, width: 1.2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'Your reply',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: bridgeColor,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  '"$slotPhrase — ${exercise.outcome}"',
                  textAlign: TextAlign.right,
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 14.5.sp,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : AppColors.slate900,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
