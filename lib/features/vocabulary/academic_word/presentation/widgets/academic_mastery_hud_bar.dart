import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/game_mechanics/shared/speed_challenge_timer.dart';
import 'package:vowl/features/vocabulary/academic_word/academic_word_constants.dart';
import 'package:vowl/features/vocabulary/academic_word/data/academic_word_progress_store.dart';

/// Top HUD row for Peer Review Blitz: 25s timer, live combo streak, and Editorial Rank badge.
class AcademicMasteryHudBar extends StatelessWidget {
  final GlobalKey<SpeedChallengeTimerState>? timerKey;
  final Color primaryColor;
  final int streak;
  final int multiplier;
  final EditorialRank rank;
  final VoidCallback onTimeUp;

  const AcademicMasteryHudBar({
    super.key,
    required this.timerKey,
    required this.primaryColor,
    required this.streak,
    required this.multiplier,
    required this.rank,
    required this.onTimeUp,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasCombo = multiplier > 1;
    final pillColor = hasCombo
        ? AcademicWordPalette.cautionAmber
        : primaryColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SpeedChallengeTimer(
                key: timerKey,
                durationSeconds: AcademicWordConstants.masterySecondsPerQuest,
                primaryColor: primaryColor,
                onTimeUp: onTimeUp,
              ),
            ),
            SizedBox(width: 10.w),
            Container(
              key: const Key('academic_mastery_streak_pill'),
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
              decoration: BoxDecoration(
                color: pillColor.withValues(alpha: isDark ? 0.2 : 0.12),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: pillColor.withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.local_fire_department_rounded,
                    size: 16.r,
                    color: pillColor,
                  ),
                  SizedBox(width: 4.w),
                  Text(
                    '$streak • ${multiplier}x',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w800,
                      color: pillColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: 6.h),
        Wrap(
          spacing: 8.w,
          runSpacing: 4.h,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              key: const Key('academic_mastery_rank_badge'),
              padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 3.h),
              decoration: BoxDecoration(
                color: AcademicWordPalette.infoIndigo.withValues(
                  alpha: isDark ? 0.2 : 0.1,
                ),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.workspace_premium_rounded,
                    size: 13.r,
                    color: AcademicWordPalette.infoIndigo,
                  ),
                  SizedBox(width: 4.w),
                  Text(
                    rank.title.toUpperCase(),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: AcademicWordPalette.infoIndigo,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
