import 'package:intl/intl.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/glass_tile.dart';
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// List row tile representing a single ranked user with badge styling and score breakdown.
class LeaderboardRankTile extends StatelessWidget {
  final UserEntity user;
  final int rank;
  final bool isMe;
  final bool isWeekly;
  final VoidCallback? onTap;

  const LeaderboardRankTile({
    super.key,
    required this.user,
    required this.rank,
    required this.isMe,
    this.isWeekly = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final score = isWeekly ? user.currentWeeklyExp : user.totalExp;
    final scoreLabel = isWeekly
        ? context.tr('leaderboard.weekly_xp', fallback: 'Weekly XP')
        : context.tr('leaderboard.xp', fallback: 'XP');
    final tierColor = rank <= 5
        ? (isDark ? AppColors.indigo400 : AppColors.indigo600)
        : rank <= 10
        ? (isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8))
        : rank <= 25
        ? (isDark ? const Color(0xFF22D3EE) : const Color(0xFF0E7490))
        : (isDark ? AppColors.slate300 : AppColors.slate700);
    final displayName = user.getSafeDisplayName(
      fallback: context.tr('leaderboard.player', fallback: 'Player'),
    );
    final badgeAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final flameInk = isDark ? const Color(0xFFFB923C) : const Color(0xFFEA580C);
    final verifiedInk =
        isDark ? AppColors.goldLight : AppColors.goldSolid;

    return Semantics(
      button: onTap != null,
      // FIX (HIGH-5): Full rank information announced for screen readers.
      // Includes rank, name, XP, streak, levels, and self-identification.
      label:
          'Rank $rank: $displayName. '
          '$score $scoreLabel. '
          '${user.currentStreak}-day streak. '
          'Level ${user.level}.'
          '${isMe ? " ${context.tr('leaderboard.this_is_you', fallback: 'This is you!')}" : ""}',
      child: GlassTile(
        padding: EdgeInsets.zero,
        borderRadius: BorderRadius.circular(22.r),
        // PERF: blur: 0 disables BackdropFilter in the scroll list.
        // With 50+ tiles, each BackdropFilter creates an offscreen render
        // target — catastrophic on low-end devices. The glass overlay
        // gradient still provides the frosted visual.
        blur: 0,
        showShadow: false,
        borderColor: isMe
            ? (isDark
                  ? AppColors.indigo400.withValues(alpha: 0.6)
                  : AppColors.indigo600.withValues(alpha: 0.5))
            : tokens.border,
        color: tokens.surface,
        borderWidth: 1.0,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(22.r),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.cardCompact,
                vertical: 12.h,
              ),
              child: Row(
                children: [
                  // Rank number & Change Indicator side-by-side (adaptive width for Weekly vs Global)
                  SizedBox(
                    width: isWeekly ? 52.w : 30.w,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: isWeekly
                          ? AlignmentDirectional.centerStart
                          : Alignment.center,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            '$rank',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: isWeekly ? 19.sp : 21.sp,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.6,
                              color: tierColor,
                            ),
                          ),
                          if (isWeekly) ...[
                            SizedBox(width: 4.w),
                            _buildRankChangeIndicator(
                              user.previousRank ?? rank,
                              rank,
                              isDark,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  // Avatar
                  UserAvatar(
                    photoUrl: user.photoUrl,
                    size: 36.r,
                    border: Border.all(
                      color: tierColor.withValues(alpha: 0.25),
                      width: 1.5,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  // Name & XP row
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  displayName,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 13.sp,
                                    fontWeight: FontWeight.w900,
                                    color: tokens.textPrimary,
                                  ),
                                  maxLines: 1,
                                ),
                              ),
                            ),
                            if (user.isPremium)
                              Padding(
                                padding: EdgeInsetsDirectional.only(start: 4.w),
                                child: Icon(
                                  Icons.verified_rounded,
                                  color: verifiedInk,
                                  size: 14.r,
                                ),
                              ),
                            if (isMe)
                              Padding(
                                padding: EdgeInsetsDirectional.only(start: 6.w),
                                child: ExcludeSemantics(
                                  // Already covered by the parent Semantics label.
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 6.w,
                                      vertical: 2.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: badgeAccent.withValues(
                                        alpha: isDark ? 0.20 : 0.12,
                                      ),
                                      borderRadius: BorderRadius.circular(6.r),
                                    ),
                                    child: Text(
                                      context.tr(
                                        'leaderboard.you',
                                        fallback: 'You',
                                      ),
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 10.5.sp,
                                        fontWeight: FontWeight.w900,
                                        color: badgeAccent,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        SizedBox(height: 2.h),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                'Lv. ${user.level} · ${user.currentStreak}d',
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 10.5.sp,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.textSecondary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            SizedBox(width: 3.w),
                            Icon(
                              LucideIcons.flame,
                              size: 12.r,
                              color: flameInk,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Primary Score / XP Badge
                  Container(
                    constraints: BoxConstraints(
                      minWidth: 52.w,
                      maxWidth: 94.w,
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color: tierColor.withValues(alpha: isDark ? 0.14 : 0.08),
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border.all(
                        color: tierColor.withValues(alpha: 0.28),
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${_formatScore(score)} XP',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w900,
                              color: tierColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _formatScore(int value) {
    if (value >= 100000) {
      return NumberFormat.compact().format(value);
    }
    return NumberFormat('#,###').format(value);
  }

  Widget _buildRankChangeIndicator(
    int previousRank,
    int currentRank,
    bool isDark,
  ) {
    final diff = previousRank - currentRank;
    final bool improved = diff > 0;
    final bool dropped = diff < 0;
    final Color color;
    final Color bgColor;

    if (improved) {
      color = isDark ? AppColors.emerald400 : const Color(0xFF047857);
      bgColor = color.withValues(alpha: 0.14);
    } else if (dropped) {
      color = isDark ? const Color(0xFFFA6464) : const Color(0xFFDC2626);
      bgColor = color.withValues(alpha: 0.14);
    } else {
      color = isDark ? AppColors.slate300 : AppColors.slate600;
      bgColor = color.withValues(alpha: 0.12);
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(7.r),
        border: Border.all(
          color: color.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            improved
                ? Icons.arrow_drop_up_rounded
                : (dropped
                      ? Icons.arrow_drop_down_rounded
                      : Icons.remove_rounded),
            color: color,
            size: 13.r,
          ),
          if (diff != 0) ...[
            SizedBox(width: 2.w),
            Text(
              '${diff.abs()}',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 10.5.sp,
                fontWeight: FontWeight.w900,
                color: color,
                height: 1.0,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
