import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/glass_tile.dart';
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

class LeaderboardOvertakeHud extends StatelessWidget {
  final List<UserEntity> allUsers;
  final UserEntity currentUser;
  final bool isWeekly;
  final VoidCallback onOvertakeTap;

  const LeaderboardOvertakeHud({
    super.key,
    required this.allUsers,
    required this.currentUser,
    this.isWeekly = true,
    required this.onOvertakeTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;

    final myIndex = allUsers.indexWhere((u) => u.id == currentUser.id);
    if (myIndex == -1) return const SizedBox.shrink();

    final myRank = myIndex + 1;
    final contrastColor = tokens.textPrimary;
    final secondaryTextColor = tokens.textSecondary;
    final goldInk = isDark ? AppColors.goldLight : AppColors.goldInk;
    final goldGraphic =
        isDark ? AppColors.goldLight : AppColors.goldSolid;
    final indigoInk = isDark ? AppColors.blue300 : AppColors.indigo600;
    final flameInk = isDark ? const Color(0xFFFB923C) : const Color(0xFFEA580C);

    // -------------------------------------------------------------------------
    // Case 1: Current User is Rank 1 (Championship Defense Card)
    // -------------------------------------------------------------------------
    if (myRank == 1) {
      return Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.screen,
          vertical: 6.h,
        ),
        child: GlassTile(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
          borderRadius: BorderRadius.circular(22.r),
          blur: 0,
          borderColor: isMidnight
              ? tokens.border
              : goldGraphic.withValues(alpha: isDark ? 0.30 : 0.45),
          color: tokens.surface,
          borderWidth: 1.0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  // Rank 1 Gold Emblem (Matches #1 avatar border gold gradient)
                  Container(
                    width: 36.r,
                    height: 36.r,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: AppColors.goldGradient,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.35),
                        width: 1,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '#1',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          shadows: const [
                            Shadow(
                              color: AppColors.goldShadow,
                              offset: Offset(0, 1),
                              blurRadius: 2,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  UserAvatar(
                    photoUrl: currentUser.photoUrl,
                    size: 36.r,
                    border: Border.all(
                      color: goldGraphic.withValues(alpha: 0.70),
                      width: 1.5,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isWeekly ? 'LEAGUE LEADER' : 'ALL-TIME LEADER',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 10.5.sp,
                            fontWeight: FontWeight.w900,
                            color: goldInk,
                            letterSpacing: 1.1,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          currentUser.safeDisplayName,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w900,
                            color: contrastColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: AppColors.goldGradient,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.trophy,
                          size: 12.sp,
                          color: Colors.white,
                          shadows: const [
                            Shadow(
                              color: AppColors.goldShadow,
                              offset: Offset(0, 1),
                              blurRadius: 2,
                            ),
                          ],
                        ),
                        SizedBox(width: 4.w),
                        Text(
                          'Defending',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 10.5.sp,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            shadows: const [
                              Shadow(
                                color: AppColors.goldShadow,
                                offset: Offset(0, 1),
                                blurRadius: 2,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12.h),
              // Full Gold Progress Bar (Solid single accent, no 2-color gradient)
              Container(
                height: 6.h,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: goldGraphic,
                  borderRadius: BorderRadius.circular(3.r),
                ),
              ),
              SizedBox(height: 6.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      isWeekly
                          ? 'Rank 1 · Defending Champion'
                          : 'Rank 1 · All-Time Legend',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 10.5.sp,
                        fontWeight: FontWeight.w700,
                        color: tokens.textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Keep practicing daily',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 10.5.sp,
                            fontWeight: FontWeight.w800,
                            color: isDark ? goldInk : secondaryTextColor,
                          ),
                        ),
                        SizedBox(width: 3.w),
                        Icon(
                          LucideIcons.flame,
                          size: 12.sp,
                          color: flameInk,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    // -------------------------------------------------------------------------
    // Case 2: Overtake Target Card (Mirroring our rank card structure)
    // -------------------------------------------------------------------------
    final rivalAhead = allUsers[myIndex - 1];
    final rivalRank = myRank - 1;
    final myScore = isWeekly
        ? currentUser.currentWeeklyExp
        : currentUser.totalExp;
    final rivalScore = isWeekly
        ? rivalAhead.currentWeeklyExp
        : rivalAhead.totalExp;
    final xpDiff = math.max(1, rivalScore - myScore);
    final rivalName = rivalAhead.safeDisplayName;

    // Relative progress toward rival's score (strictly 0.0 when myScore <= 0)
    final progress = (myScore > 0 && rivalScore > 0)
        ? (myScore / rivalScore).clamp(0.04, 0.98)
        : 0.0;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.screen,
        vertical: 6.h,
      ),
      child: GlassTile(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
        borderRadius: BorderRadius.circular(22.r),
        blur: 0,
        borderColor: isMidnight
            ? tokens.border
            : indigoInk.withValues(alpha: isDark ? 0.30 : 0.22),
        color: tokens.surface,
        borderWidth: 1.0,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                // Target Rank Circle
                Container(
                  width: 36.r,
                  height: 36.r,
                  decoration: BoxDecoration(
                    color: AppColors.indigo600,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25),
                      width: 1,
                    ),
                  ),
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 2.w),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '#$rivalRank',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                // Rival Avatar
                UserAvatar(
                  photoUrl: rivalAhead.photoUrl,
                  size: 36.r,
                  border: Border.all(
                    color: indigoInk.withValues(alpha: 0.4),
                    width: 1.5,
                  ),
                ),
                SizedBox(width: 8.w),
                // Target Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          isWeekly
                              ? 'NEXT TARGET · OVERTAKE'
                              : 'NEXT TARGET · GLOBAL RANK',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 10.5.sp,
                            fontWeight: FontWeight.w900,
                            color: secondaryTextColor,
                            letterSpacing: 1.0,
                          ),
                          maxLines: 1,
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          rivalName,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w900,
                            color: contrastColor,
                          ),
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                // High-Energy Sprint CTA Pill
                Semantics(
                  button: true,
                  label: 'Sprint quests to overtake $rivalName',
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        try {
                          if (di.sl.isRegistered<HapticService>()) {
                            di.sl<HapticService>().light();
                          }
                        } catch (_) {}
                        onOvertakeTap();
                      },
                      borderRadius: BorderRadius.circular(10.r),
                      child: Container(
                        constraints: BoxConstraints(minHeight: 36.h),
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 7.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.indigo600,
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Sprint',
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: 0.3,
                              ),
                            ),
                            SizedBox(width: 3.w),
                            Icon(
                              LucideIcons.zap,
                              size: 12.sp,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            // Progress Bar (You vs Target)
            ClipRRect(
              borderRadius: BorderRadius.circular(3.r),
              child: SizedBox(
                height: 6.h,
                width: double.infinity,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: progress),
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    return LinearProgressIndicator(
                      value: value,
                      minHeight: 6.h,
                      backgroundColor: isDark
                          ? Colors.white.withValues(alpha: 0.12)
                          : AppColors.slate200,
                      valueColor: AlwaysStoppedAnimation<Color>(indigoInk),
                    );
                  },
                ),
              ),
            ),
            SizedBox(height: 6.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.zap,
                        size: 12.sp,
                        color: indigoInk,
                      ),
                      SizedBox(width: 3.w),
                      Flexible(
                        child: Text(
                          '+$xpDiff XP to take Rank #$rivalRank',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 10.5.sp,
                            fontWeight: FontWeight.w700,
                            color: tokens.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        xpDiff <= 60
                            ? '1 quest to pass'
                            : (xpDiff <= 150
                                  ? 'A few quests to pass'
                                  : 'Keep climbing'),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 10.5.sp,
                          fontWeight: FontWeight.w800,
                          color: indigoInk,
                        ),
                      ),
                      if (xpDiff > 150) ...[
                        SizedBox(width: 3.w),
                        Icon(
                          LucideIcons.flame,
                          size: 12.sp,
                          color: flameInk,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
