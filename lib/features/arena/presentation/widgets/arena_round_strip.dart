import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/arena/domain/entities/arena_challenge.dart';

/// Animated round indicator strip positioned above each mechanic widget,
/// displaying the active round mechanic icon, name, and round progress.
class ArenaRoundStrip extends StatelessWidget {
  final ArenaChallenge challenge;
  final int currentRound;
  final int totalRounds;
  final bool isDark;

  const ArenaRoundStrip({
    super.key,
    required this.challenge,
    required this.currentRound,
    required this.totalRounds,
    required this.isDark,
  });

  Color _accentColor(ArenaMechanicType type) {
    switch (type) {
      case ArenaMechanicType.wordSnap:
        return AppColors.indigo500;
      case ArenaMechanicType.typeDuel:
        return AppColors.emerald500;
      case ArenaMechanicType.rapidJudge:
        return AppColors.blue500;
      case ArenaMechanicType.sentenceBuild:
        return AppColors.violet500;
      case ArenaMechanicType.spotError:
        return AppColors.rose500;
      case ArenaMechanicType.mcq:
        return AppColors.teal500;
      case ArenaMechanicType.speedSpell:
      case ArenaMechanicType.voiceDuel:
        return AppColors.amber500;
    }
  }

  @override
  Widget build(BuildContext context) {
    final mechanic = challenge.mechanic;
    final accentColor = _accentColor(mechanic);
    final textSecondary = isDark ? AppColors.slate400 : AppColors.slate500;

    return AnimatedSwitcher(
      duration: VowlMotion.fast,
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, -0.2),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: Container(
        key: ValueKey<String>('${mechanic.key}_$currentRound'),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: accentColor.withValues(alpha: isDark ? 0.12 : 0.07),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.25),
            width: 1.0,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        mechanic.iconData,
                        size: 14.sp,
                        color: accentColor,
                      ),
                      SizedBox(width: 6.w),
                      Flexible(
                        child: Text(
                          context.tr(
                            'arena.mechanic_${mechanic.key}',
                            fallback: mechanic.displayName,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w800,
                            color: accentColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                Text(
                  context.tr(
                    'arena.round_announce',
                    args: ['$currentRound', '$totalRounds'],
                    fallback: 'Round $currentRound of $totalRounds',
                  ),
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.5.sp,
                    fontWeight: FontWeight.w700,
                    color: textSecondary,
                  ),
                ),
              ],
            ),
            SizedBox(height: 4.h),
            Text(
              context.tr(
                'arena.mechanic_${mechanic.key}_instr',
                fallback: mechanic.instruction,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 11.sp,
                fontWeight: FontWeight.w500,
                color: textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
