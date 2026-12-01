import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/collocations/data/collocations_phase_models.dart';

/// Tappable inline phrase badge rendered directly inside a Practice message.
class CollocationInlinePhraseChip extends StatelessWidget {
  final String label;
  final bool isFixed;
  final bool isActive;
  final bool isDark;
  final VoidCallback onTap;

  const CollocationInlinePhraseChip({
    super.key,
    required this.label,
    required this.isFixed,
    required this.isActive,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isFixed
        ? AppColors.emerald500
        : (isActive ? Colors.amber.shade700 : AppColors.rose500);
    return Semantics(
      button: !isFixed,
      label: isFixed ? 'Fixed phrase: $label' : 'Tap to fix phrase: $label',
      child: GestureDetector(
        onTap: isFixed ? null : onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: EdgeInsets.symmetric(horizontal: 3.w, vertical: 2.h),
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
          decoration: BoxDecoration(
            color: color.withValues(alpha: isDark ? 0.22 : 0.14),
            borderRadius: BorderRadius.circular(8.r),
            border: Border.all(color: color, width: isActive ? 1.8 : 1.1),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 15.sp,
              fontWeight: FontWeight.w800,
              color: isFixed
                  ? AppColors.emerald500
                  : (isDark ? Colors.white : AppColors.slate900),
            ),
          ),
        ),
      ),
    );
  }
}

/// Inline Quick-Swap choice bar for repairing the selected flawed collocation.
class CollocationQuickSwapBar extends StatelessWidget {
  final CollocationRepairTarget target;
  final String? wrongChoiceTried;
  final int shakeCount;
  final bool isDark;
  final ValueChanged<String> onChooseAnchor;

  const CollocationQuickSwapBar({
    super.key,
    required this.target,
    required this.wrongChoiceTried,
    required this.shakeCount,
    required this.isDark,
    required this.onChooseAnchor,
  });

  @override
  Widget build(BuildContext context) {
    return ShakeableWrapper(
      shakeCount: shakeCount,
      offset: 4,
      duration: const Duration(milliseconds: 280),
      child: Container(
        padding: EdgeInsets.all(14.r),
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
            Text(
              context.tr(
                'collocations_ui.swap_prompt',
                args: [target.flawedPhrase.toUpperCase()],
                fallback:
                    'SWAP "${target.flawedPhrase.toUpperCase()}" WITH THE NATURAL WORD',
              ),
              textAlign: TextAlign.center,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 11.sp,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
                color: isDark ? AppColors.slate400 : AppColors.slate500,
              ),
            ),
            SizedBox(height: 10.h),
            Wrap(
              spacing: 10.w,
              runSpacing: 10.h,
              alignment: WrapAlignment.center,
              children: target.anchorChoices.map((choice) {
                final isWrong = wrongChoiceTried == choice;
                return Semantics(
                  button: true,
                  label: 'Choose $choice',
                  child: ScaleButton(
                    debounceDuration: const Duration(milliseconds: 120),
                    onTap: () => onChooseAnchor(choice),
                    child: Container(
                      constraints: BoxConstraints(
                        minWidth: 88.w,
                        minHeight: 48.h,
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: 18.w,
                        vertical: 12.h,
                      ),
                      decoration: BoxDecoration(
                        color: isWrong
                            ? AppColors.rose500.withValues(alpha: 0.14)
                            : (isDark
                                  ? AppColors.slate800
                                  : AppColors.slate100),
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(
                          color: isWrong
                              ? AppColors.rose500
                              : (isDark
                                    ? AppColors.slate700
                                    : AppColors.slate300),
                          width: 1.5,
                        ),
                        boxShadow: isWrong
                            ? const []
                            : [
                                BoxShadow(
                                  color:
                                      (isDark
                                              ? AppColors.slate700
                                              : AppColors.slate300)
                                          .withValues(alpha: 0.65),
                                  offset: const Offset(0, 3),
                                  blurRadius: 0,
                                ),
                              ],
                      ),
                      child: Text(
                        choice,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w800,
                          color: isWrong
                              ? AppColors.rose500
                              : (isDark ? Colors.white : AppColors.slate900),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Inline coaching callout for Practice trap feedback and rule tips.
class CollocationCoachingBanner extends StatelessWidget {
  final String text;
  final bool isPositive;
  final bool isDark;
  final bool reduceMotion;

  const CollocationCoachingBanner({
    super.key,
    required this.text,
    required this.isPositive,
    required this.isDark,
    required this.reduceMotion,
  });

  @override
  Widget build(BuildContext context) {
    final color = isPositive ? AppColors.emerald500 : AppColors.rose500;
    final card = Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.16 : 0.09),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isPositive
                ? Icons.check_circle_rounded
                : Icons.info_outline_rounded,
            color: color,
            size: 18.r,
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              text,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : AppColors.slate800,
              ),
            ),
          ),
        ],
      ),
    );
    if (reduceMotion) return card;
    return card.animate().fadeIn(duration: 180.ms);
  }
}
