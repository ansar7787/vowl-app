import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Live-region callout shown on Mastery retry pointing to the exact mis-ordered step.
class StorySeamBreakCallout extends StatelessWidget {
  final int seamIndex;

  const StorySeamBreakCallout({super.key, required this.seamIndex});

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const Key('mastery_seam_break_callout'),
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: AppColors.rose500.withValues(alpha: dark ? 0.16 : 0.1),
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(color: AppColors.rose500.withValues(alpha: 0.55)),
        ),
        child: Row(
          children: [
            Icon(
              Icons.bolt_rounded,
              size: 16.r,
              color: ElitePhaseHelper.accentInk(
                context,
                AppColors.rose500,
                AppColors.rose700,
              ),
            ),
            SizedBox(width: 6.w),
            Expanded(
              child: Text(
                'Step ${seamIndex + 1} does not fit here. Tap it to remove and try again.',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w600,
                  color: ElitePhaseHelper.primaryInk(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Interactive stitched sentence row inside [StoryStitchCanvas].
class StoryStitchedSentenceRow extends StatelessWidget {
  final int position;
  final String roleLabel;
  final String sentence;
  final bool isHintLocked;
  final bool isBrokenSeam;
  final ThemeResult theme;
  final VoidCallback? onTapUndo;

  const StoryStitchedSentenceRow({
    super.key,
    required this.position,
    required this.roleLabel,
    required this.sentence,
    required this.isHintLocked,
    required this.isBrokenSeam,
    required this.theme,
    required this.onTapUndo,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final roseInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.rose500,
      AppColors.rose700,
    );
    final rowContent = Container(
      key: Key('mastery_stitched_row_$position'),
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: isBrokenSeam
            ? AppColors.rose500.withValues(alpha: dark ? 0.16 : 0.08)
            : (isHintLocked
                  ? AppColors.emerald500.withValues(alpha: dark ? 0.14 : 0.08)
                  : ElitePhaseHelper.subCardColor(context)),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: isBrokenSeam
              ? AppColors.rose500
              : (isHintLocked
                    ? AppColors.emerald500.withValues(alpha: 0.55)
                    : ElitePhaseHelper.subCardBorderColor(context)),
          width: isBrokenSeam ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 2.h),
            decoration: BoxDecoration(
              color: (isBrokenSeam ? AppColors.rose500 : theme.primaryColor)
                  .withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(6.r),
            ),
            child: Text(
              roleLabel,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w600,
                color: isBrokenSeam
                    ? roseInk
                    : ElitePhaseHelper.accentInk(
                        context,
                        AppColors.indigo400,
                        AppColors.indigo600,
                      ),
              ),
            ),
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              sentence,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 14.sp,
                height: 1.45,
                fontWeight: FontWeight.w400,
                color: ElitePhaseHelper.primaryInk(context),
              ),
            ),
          ),
          SizedBox(width: 6.w),
          Icon(
            isHintLocked
                ? Icons.lock_rounded
                : (isBrokenSeam ? Icons.bolt_rounded : Icons.close_rounded),
            size: 16.r,
            color: isHintLocked
                ? ElitePhaseHelper.accentInk(
                    context,
                    AppColors.emerald400,
                    AppColors.emerald600,
                  )
                : (isBrokenSeam ? roseInk : ElitePhaseHelper.mutedInk(context)),
          ),
        ],
      ),
    );

    if (onTapUndo == null) return rowContent;
    return ScaleButton(
      debounceDuration: const Duration(milliseconds: 120),
      onTap: onTapUndo,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: rowContent,
      ),
    ).animate().fadeIn(duration: 160.ms).slideY(begin: 0.06, end: 0);
  }
}
