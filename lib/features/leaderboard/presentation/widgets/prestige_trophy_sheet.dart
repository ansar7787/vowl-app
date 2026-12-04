import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_color_tokens.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

class PrestigeTrophySheet extends StatelessWidget {
  final UserEntity user;
  final int rank;
  final bool isWeekly;
  final VoidCallback onShareRank;

  const PrestigeTrophySheet({
    super.key,
    required this.user,
    required this.rank,
    this.isWeekly = true,
    required this.onShareRank,
  });

  static Future<void> show({
    required BuildContext context,
    required UserEntity user,
    required int rank,
    bool isWeekly = true,
    required VoidCallback onShareRank,
  }) {
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PrestigeTrophySheet(
        user: user,
        rank: rank,
        isWeekly: isWeekly,
        onShareRank: onShareRank,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppColorTokens>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;

    final surfaceColor = isMidnight
        ? AppColors.midnightSurface
        : (isDark
              ? const Color(0xFF131A29)
              : (tokens?.surface ?? Colors.white));
    final borderColor = isMidnight
        ? Colors.white.withValues(alpha: 0.12)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.slate100);
    final textPrimary = isDark
        ? Colors.white
        : (tokens?.textPrimary ?? const Color(0xFF0F172A));
    final textSecondary = isDark
        ? AppColors.slate400
        : (tokens?.textSecondary ?? const Color(0xFF64748B));

    // Resilient safe-area clearance for older 3-button navigation, gesture bars & keyboards
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final systemBottomPadding = math.max(
      MediaQuery.paddingOf(context).bottom,
      MediaQuery.viewPaddingOf(context).bottom,
    );
    final safeBottom =
        (systemBottomPadding > 0 ? systemBottomPadding : 16.h) +
        20.h +
        bottomInset;

    return Container(
      padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, safeBottom),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
        border: Border.all(color: borderColor, width: 1.w),
      ),
      child: SafeArea(
        top: false,
        bottom: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 36.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.slate700
                        : const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
              SizedBox(height: 18.h),

              // Trophy & Rank Header
              Center(
                child: Column(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 72.w,
                          height: 72.w,
                          decoration: BoxDecoration(
                            color: AppColors.indigo500.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                        ),
                        UserAvatar(photoUrl: user.photoUrl, size: 60.r),
                        PositionedDirectional(
                          bottom: 0,
                          end: 0,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 6.w,
                              vertical: 2.h,
                            ),
                            decoration: BoxDecoration(
                              gradient: rank == 1
                                  ? const LinearGradient(
                                      colors: AppColors.goldGradient,
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    )
                                  : null,
                              color: rank == 1
                                  ? null
                                  : rank == 2
                                  ? const Color(0xFF475569)
                                  : rank == 3
                                  ? const Color(0xFFC2410C)
                                  : AppColors.indigo600,
                              borderRadius: BorderRadius.circular(8.r),
                            ),
                            child: Text(
                              '#$rank',
                              style: TextStyle(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                shadows: rank == 1
                                    ? const [
                                        Shadow(
                                          color: AppColors.goldShadow,
                                          offset: Offset(0, 1),
                                          blurRadius: 2,
                                        ),
                                      ]
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12.h),
                    Text(
                      user.safeDisplayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      isWeekly
                          ? 'Weekly League Standing'
                          : 'Hall of Fame All-Time Standing',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 20.h),

              // Stats Bento Grid
              Row(
                children: [
                  Expanded(
                    child: _buildStatItem(
                      isWeekly ? 'Weekly XP' : 'Lifetime XP',
                      '${isWeekly ? user.currentWeeklyExp : user.totalExp}',
                      LucideIcons.zap,
                      isDark ? AppColors.blue300 : AppColors.indigo600,
                      isDark,
                      borderColor,
                      textPrimary,
                      textSecondary,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: _buildStatItem(
                      'Streak',
                      '${user.currentStreak} Days',
                      LucideIcons.flame,
                      isDark
                          ? const Color(0xFFFB923C)
                          : const Color(0xFFEA580C),
                      isDark,
                      borderColor,
                      textPrimary,
                      textSecondary,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: _buildStatItem(
                      isWeekly ? 'Lifetime XP' : 'Quests',
                      '${isWeekly ? user.totalExp : user.totalLevelsCompleted}',
                      LucideIcons.award,
                      isDark
                          ? AppColors.emerald400
                          : const Color(0xFF047857),
                      isDark,
                      borderColor,
                      textPrimary,
                      textSecondary,
                    ),
                  ),
                ],
              ),

              SizedBox(height: 22.h),

              // Share Rank Button
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  onShareRank();
                },
                icon: Icon(LucideIcons.share2, size: 18.sp),
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Share My Rank',
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.indigo600,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 14.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  elevation: 0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(
    String label,
    String value,
    IconData icon,
    Color color,
    bool isDark,
    Color borderColor,
    Color textPrimary,
    Color textSecondary,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 8.w),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF070A12) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Icon(icon, size: 16.sp, color: color),
          SizedBox(height: 6.h),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 14.sp,
                fontWeight: FontWeight.w800,
                color: textPrimary,
              ),
            ),
          ),
          SizedBox(height: 2.h),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 10.5.sp,
                color: textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
