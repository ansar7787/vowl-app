import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Unified audio pill button (`Listen` / `Hear Story`) used across Story Builder
/// Learn, Practice, and Mastery screens with consistent sizing and `48dp` target.
class StoryAudioPillButton extends StatelessWidget {
  final String label;
  final Color? accentColor;
  final VoidCallback onTap;

  const StoryAudioPillButton({
    super.key,
    required this.label,
    required this.onTap,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final ink =
        accentColor ??
        ElitePhaseHelper.accentInk(
          context,
          AppColors.indigo400,
          AppColors.indigo600,
        );

    return ScaleButton(
      debounceDuration: const Duration(milliseconds: 120),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: dark ? AppColors.slate800 : Colors.white,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: ink.withValues(alpha: 0.35)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.volume_up_rounded, size: 17.r, color: ink),
              SizedBox(width: 5.w),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w600,
                  color: ElitePhaseHelper.primaryInk(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
