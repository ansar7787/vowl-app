import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/prefix_suffix/presentation/widgets/prefix_suffix_morphology_helper.dart';

/// Accessible Scissor Pad and Pure Root Shield for Morpheme Slicing.
class PrefixSuffixScissorPad extends StatelessWidget {
  final List<String> letters;
  final int correctCutIndex;
  final int? secondaryCutIndex;
  final int? lastCut;
  final bool isSliced;
  final bool isWrongCut;
  final bool isAnswered;
  final ValueChanged<int> onSlice;

  const PrefixSuffixScissorPad({
    super.key,
    required this.letters,
    required this.correctCutIndex,
    this.secondaryCutIndex,
    this.lastCut,
    required this.isSliced,
    required this.isWrongCut,
    required this.isAnswered,
    required this.onSlice,
  });

  Widget _buildPill({
    required bool isDark,
    required bool isCorrectRevealed,
    required bool isUserPicked,
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    EdgeInsetsGeometry? padding,
    double radius = 9.0,
  }) {
    final Color bg;
    final Color border;
    final Color fg;

    if (isCorrectRevealed) {
      bg = AppColors.emerald600;
      border = AppColors.emerald400;
      fg = AppColors.white;
    } else if (isUserPicked) {
      bg = AppColors.rose700;
      border = AppColors.rose500;
      fg = AppColors.white;
    } else {
      bg = isDark ? AppColors.slate800 : AppColors.white;
      border = isDark ? AppColors.slate700 : AppColors.slate200;
      fg = isDark ? AppColors.slate50 : AppColors.slate900;
    }

    final opacity = isAnswered && !isCorrectRevealed && !isUserPicked
        ? 0.45
        : 1.0;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      opacity: opacity,
      child: ScaleButton(
        onTap: onTap,
        debounceDuration: const Duration(milliseconds: 150),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding:
              padding ?? EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(radius.r),
            border: Border.all(
              color: border,
              width: (isCorrectRevealed || isUserPicked) ? 1.6 : 1.2,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14.sp, color: fg),
              SizedBox(width: 5.w),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScissorButton(int seam, bool isDark) {
    final isThisSeamCorrect =
        seam == correctCutIndex ||
        (secondaryCutIndex != null && seam == secondaryCutIndex);
    final isUserPicked = isWrongCut && lastCut == seam;
    final isCorrectRevealed = (isSliced || isWrongCut) && isThisSeamCorrect;
    final icon = isCorrectRevealed
        ? Icons.check_circle_rounded
        : (isUserPicked ? Icons.cancel_rounded : Icons.content_cut_rounded);

    return _buildPill(
      isDark: isDark,
      isCorrectRevealed: isCorrectRevealed,
      isUserPicked: isUserPicked,
      icon: icon,
      label:
          '${letters.sublist(0, seam).join()}|${letters.sublist(seam).join()}',
      onTap: isAnswered ? null : () => onSlice(seam),
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 7.h),
      radius: 8,
    );
  }

  Widget _buildShieldButton(bool isDark) {
    final isUserPicked = isWrongCut && lastCut == 0;
    final isCorrectRevealed = (isSliced || isWrongCut) && correctCutIndex == 0;
    final icon = isCorrectRevealed
        ? Icons.verified_user_rounded
        : (isUserPicked ? Icons.gpp_bad_rounded : Icons.shield_outlined);

    return _buildPill(
      isDark: isDark,
      isCorrectRevealed: isCorrectRevealed,
      isUserPicked: isUserPicked,
      icon: icon,
      label: 'Pure Root (No Affix)',
      onTap: isAnswered ? null : () => onSlice(0),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 7.h),
      radius: 10,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 6.w,
          runSpacing: 6.h,
          alignment: WrapAlignment.center,
          children: [
            for (int seam = 1; seam < letters.length; seam++)
              _buildScissorButton(seam, isDark),
          ],
        ),
        SizedBox(height: 8.h),
        _buildShieldButton(isDark),
        if (isWrongCut && lastCut != null) ...[
          SizedBox(height: 8.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF2B1218) : AppColors.red50,
              borderRadius: BorderRadius.circular(8.r),
              border: Border.all(
                color: AppColors.rose500.withValues(alpha: 0.7),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 13.sp,
                  color: isDark ? const Color(0xFFFDA4AF) : AppColors.rose700,
                ),
                SizedBox(width: 5.w),
                Flexible(
                  child: Text(
                    PrefixSuffixMorphologyHelper.formatSeamDiagnostic(
                      attemptedCut: lastCut,
                      correctCut: correctCutIndex,
                      secondaryCut: secondaryCutIndex,
                    ),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? const Color(0xFFFDA4AF)
                          : AppColors.rose700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
