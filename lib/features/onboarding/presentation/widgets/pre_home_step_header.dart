import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Shared top 3-step progress bar (`1 of 3 · Setup` -> `2 of 3 · Egg Game` ->
/// `3 of 3 · Hatch`) matching `OnboardingScreen`'s minimalist header style.
class PreHomeStepHeader extends StatelessWidget {
  /// One-based active step (`1`, `2`, or `3`).
  final int currentStep;

  /// Optional trailing action widget (e.g., subtle Skip link on EggChallengePage).
  final Widget? trailing;

  const PreHomeStepHeader({
    super.key,
    required this.currentStep,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final labelColor = isDark ? AppColors.slate400 : AppColors.slate600;
    final activeColor = isDark ? AppColors.indigo400 : AppColors.indigo500;
    final trackColor = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : AppColors.slate200;

    final clampedStep = currentStep.clamp(1, 3);
    final activeLabel = switch (clampedStep) {
      1 => context.tr('prologue.step_setup', fallback: 'Setup'),
      2 => context.tr('prologue.step_game', fallback: 'Egg Game'),
      _ => context.tr('prologue.step_hatch', fallback: 'Hatch'),
    };
    final counterLabel = context.tr(
      'onboarding.step_counter',
      args: ['$clampedStep', '3'],
      fallback: '$clampedStep of 3',
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Minimal 3-segment brand Indigo progress bar (matches OnboardingScreen)
        Row(
          children: List.generate(3, (index) {
            final stepNum = index + 1;
            final isFilled = stepNum <= clampedStep;
            return Expanded(
              child: Padding(
                padding: EdgeInsetsDirectional.only(end: index < 2 ? 6 : 0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    height: 4,
                    color: isFilled ? activeColor : trackColor,
                  ),
                ),
              ),
            );
          }),
        ),
        SizedBox(height: 8.h),
        // 2. Quiet editorial step counter + active step name (plus optional trailing)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    counterLabel,
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: labelColor,
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6.w),
                    child: Container(
                      width: 3,
                      height: 3,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: labelColor.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      activeLabel,
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.w700,
                        color: activeColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[
              SizedBox(width: 8.w),
              trailing!,
            ],
          ],
        ),
      ],
    );
  }
}
