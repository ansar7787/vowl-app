import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';

/// Tactile keycap option selector grid for the Prefix & Suffix Practice Phase.
///
/// Uses solid, opaque surfaces with a crisp 3D bottom lip and colorblind-safe
/// status iconography so selected answers never render muddy over light or dark themes.
class PrefixSuffixOptionGrid extends StatelessWidget {
  final List<String> options;
  final String? slottedAffix;
  final Set<String> triedWrongOptions;
  final bool isUnlocked;
  final bool isJammed;
  final ValueChanged<String> onSelect;

  const PrefixSuffixOptionGrid({
    super.key,
    required this.options,
    required this.slottedAffix,
    required this.triedWrongOptions,
    required this.isUnlocked,
    required this.isJammed,
    required this.onSelect,
  });

  static const Color _correctFace = AppColors.emerald600;
  static const Color _correctLip = Color(0xFF047857);
  static const Color _wrongFace = AppColors.rose700;
  static const Color _wrongLip = Color(0xFF9F1239);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Wrap(
      spacing: 12.w,
      runSpacing: 12.h,
      alignment: WrapAlignment.center,
      children: options
          .map((option) => _buildOptionTile(option, isDark))
          .toList(),
    );
  }

  Widget _buildOptionTile(String option, bool isDark) {
    final normalized = option.trim().toUpperCase();
    final isSelected = (slottedAffix?.trim().toUpperCase() ?? '') == normalized;
    final wasWrongBefore = triedWrongOptions.contains(normalized);
    final isCorrectOption = isUnlocked && isSelected;
    final isWrongActive = isJammed && isSelected;
    final isWrongEliminated = !isUnlocked && !isWrongActive && wasWrongBefore;

    final Color faceColor;
    final Color lipColor;
    final Color borderColor;
    final Color textColor;
    IconData? statusIcon;

    if (isCorrectOption) {
      faceColor = _correctFace;
      lipColor = _correctLip;
      borderColor = AppColors.emerald400;
      textColor = AppColors.white;
      statusIcon = Icons.check_circle_rounded;
    } else if (isWrongActive) {
      faceColor = _wrongFace;
      lipColor = _wrongLip;
      borderColor = AppColors.rose500;
      textColor = AppColors.white;
      statusIcon = Icons.cancel_rounded;
    } else if (isWrongEliminated) {
      faceColor = isDark ? AppColors.slate800 : AppColors.red50;
      lipColor = isDark ? AppColors.slate900 : const Color(0xFFFECDD3);
      borderColor = AppColors.rose500.withValues(alpha: 0.65);
      textColor = isDark ? const Color(0xFFFDA4AF) : AppColors.rose700;
      statusIcon = Icons.cancel_rounded;
    } else {
      faceColor = isDark ? AppColors.slate800 : AppColors.white;
      lipColor = isDark ? AppColors.slate950 : AppColors.slate300;
      borderColor = isDark ? AppColors.slate700 : AppColors.slate200;
      textColor = isDark ? AppColors.slate50 : AppColors.slate900;
    }

    final opacity = isUnlocked && !isSelected
        ? 0.42
        : (isWrongEliminated ? 0.62 : 1.0);

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: opacity,
      child: ScaleButton(
        onTap: isUnlocked
            ? null
            : () {
                HapticFeedback.selectionClick();
                onSelect(option);
              },
        debounceDuration: const Duration(milliseconds: 180),
        child: Container(
          width: 136.w,
          padding: EdgeInsets.only(bottom: 3.h),
          decoration: BoxDecoration(
            color: lipColor,
            borderRadius: BorderRadius.circular(14.r),
          ),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 47.h,
            padding: EdgeInsets.symmetric(horizontal: 10.w),
            decoration: BoxDecoration(
              color: faceColor,
              borderRadius: BorderRadius.circular(13.r),
              border: Border.all(
                color: borderColor,
                width: (isCorrectOption || isWrongActive) ? 1.6 : 1.2,
              ),
            ),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (statusIcon != null) ...[
                      Icon(statusIcon, size: 17.sp, color: textColor),
                      SizedBox(width: 6.w),
                    ],
                    Text(
                      option,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: textColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
