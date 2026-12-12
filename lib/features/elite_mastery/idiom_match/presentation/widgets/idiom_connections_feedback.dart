import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Displays calm educational match or trap feedback beneath the Connections board.
class IdiomConnectionsFeedback extends StatelessWidget {
  final String feedbackText;
  final bool isMatch;

  const IdiomConnectionsFeedback({
    super.key,
    required this.feedbackText,
    required this.isMatch,
  });

  @override
  Widget build(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    final primaryInk = ElitePhaseHelper.primaryInk(context);
    final emeraldInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.emerald400,
      AppColors.emerald600,
    );
    final roseInk = ElitePhaseHelper.accentInk(
      context,
      AppColors.rose500,
      AppColors.rose700,
    );
    final accent = isMatch ? emeraldInk : roseInk;

    return Semantics(
      liveRegion: true,
      child: Container(
        key: const Key('practice_board_feedback'),
        padding: EdgeInsets.all(14.r),
        decoration: BoxDecoration(
          color: (isMatch ? AppColors.emerald500 : AppColors.rose500)
              .withValues(alpha: dark ? 0.14 : 0.08),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: accent),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isMatch
                      ? Icons.check_circle_rounded
                      : Icons.info_outline_rounded,
                  size: 17.sp,
                  color: accent,
                ),
                SizedBox(width: 6.w),
                Expanded(
                  child: Text(
                    isMatch ? 'MATCHED IN CONTEXT' : 'WATCH THAT TRAP',
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w800,
                      color: accent,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 6.h),
            Text(
              feedbackText,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.5.sp,
                color: primaryInk,
                height: 1.4,
              ),
            ),
            if (isMatch)
              ElitePhaseHelper.buildTranslateBar(
                context,
                text: feedbackText,
                accentColor: emeraldInk,
              ),
          ],
        ),
      ),
    );
  }
}
