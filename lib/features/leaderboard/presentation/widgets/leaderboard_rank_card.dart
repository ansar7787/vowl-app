import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/glass_tile.dart';
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/leaderboard_podium.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Sticky card showing the current logged-in user's rank position, score, and league status.
class LeaderboardRankCard extends StatelessWidget {
  final List<UserEntity> allUsers;
  final double collapseProgress;
  final VoidCallback? onTap;

  const LeaderboardRankCard({
    super.key,
    required this.allUsers,
    this.isWeekly = true,
    this.collapseProgress = 0.0,
    this.onTap,
  });

  final bool isWeekly;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // Reactively watch for current user profile changes only.
    final currentUser = context.select<AuthBloc, UserEntity?>(
      (bloc) => bloc.state.user,
    );
    if (currentUser == null) return const SizedBox.shrink();

    final rankIndex = allUsers.indexWhere((u) => u.id == currentUser.id);
    final rank = rankIndex != -1 ? rankIndex + 1 : 0;
    final isRanked = rank > 0;
    final previousRank =
        currentUser.previousRank ??
        (rankIndex != -1 ? allUsers[rankIndex].previousRank : null);

    final goldInk = isDark ? AppColors.goldLight : AppColors.goldInk;
    final indigoInk = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final warmOrangeInk = isDark
        ? const Color(0xFFFB923C)
        : const Color(0xFFEA580C);

    final String primaryScoreText;
    final String statusZoneText;
    final IconData statusZoneIcon;
    final Color statusZoneIconColor;
    final double relativeProgress;

    if (isWeekly) {
      primaryScoreText = '${currentUser.currentWeeklyExp} Weekly XP';
      if (rank >= 1 && rank <= 3) {
        statusZoneText = 'Podium · VIP + Coins';
        statusZoneIcon = LucideIcons.trophy;
        statusZoneIconColor = goldInk;
      } else if (rank >= 4 && rank <= 10) {
        statusZoneText = 'Top 10 · 100 Coins';
        statusZoneIcon = LucideIcons.zap;
        statusZoneIconColor = indigoInk;
      } else if (isRanked) {
        statusZoneText = 'Contender · Push for Top 10';
        statusZoneIcon = Icons.directions_run_rounded;
        statusZoneIconColor = tokens.textSecondary;
      } else {
        statusZoneText = 'Play quests to join the race!';
        statusZoneIcon = Icons.flag_rounded;
        statusZoneIconColor = tokens.textSecondary;
      }
      final topWeeklyXp = allUsers.isNotEmpty
          ? allUsers.first.currentWeeklyExp
          : 0;
      relativeProgress = (topWeeklyXp > 0 && currentUser.currentWeeklyExp > 0)
          ? (currentUser.currentWeeklyExp / topWeeklyXp).clamp(0.04, 1.0)
          : 0.0;
    } else {
      primaryScoreText = '${currentUser.totalExp} Lifetime XP';
      statusZoneText =
          '${currentUser.totalLevelsCompleted} Quests · ${currentUser.currentStreak}d Streak';
      statusZoneIcon = LucideIcons.flame;
      statusZoneIconColor = warmOrangeInk;
      final topTotalXp = allUsers.isNotEmpty ? allUsers.first.totalExp : 0;
      relativeProgress = (topTotalXp > 0 && currentUser.totalExp > 0)
          ? (currentUser.totalExp / topTotalXp).clamp(0.04, 1.0)
          : 0.0;
    }

    final contrastColor = tokens.textPrimary;
    final secondaryTextColor = tokens.textSecondary;

    final card = Semantics(
      button: onTap != null,
      label: isRanked
          ? '${context.tr('leaderboard.your_standing', fallback: 'Your Standing')}. '
                '${context.tr('leaderboard.rank', fallback: 'Rank')}: $rank. '
                '$primaryScoreText. $statusZoneText.'
          : '${context.tr('leaderboard.join_competition', fallback: 'Join Competition')}. '
                '$primaryScoreText.',
      child: GlassTile(
        padding: EdgeInsets.symmetric(
          horizontal: 16.w,
          vertical: 9.h - (1.h * collapseProgress),
        ),
        borderRadius: BorderRadius.circular(22.r),
        blur: 0,
        borderColor: isRanked && rank <= 3
            ? goldInk.withValues(alpha: isDark ? 0.45 : 0.50)
            : AppColors.indigo500.withValues(alpha: isDark ? 0.35 : 0.24),
        color: isRanked && rank <= 3 ? goldInk : AppColors.indigo500,
        borderWidth: 1.0,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Rank circle (Gold for #1, Silver for #2, Bronze for #3, Indigo for #4+)
                Container(
                  width: 36.r,
                  height: 36.r,
                  decoration: BoxDecoration(
                    gradient: isRanked && rank <= 3
                        ? LinearGradient(
                            colors: LeaderboardPodium.medalGradientForRank(rank),
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    color: isRanked && rank <= 3 ? null : AppColors.indigo600,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 2.w),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          isRanked ? '#$rank' : '?',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w900,
                            color: isRanked && rank <= 3
                                ? LeaderboardPodium.medalForegroundForRank(rank)
                                : Colors.white,
                            shadows: isRanked && rank <= 3
                                ? LeaderboardPodium.medalTextShadowForRank(rank)
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (isRanked && isWeekly) ...[
                  SizedBox(width: 7.w),
                  _buildRankChangeIndicator(
                    previousRank ?? rank,
                    rank,
                    isDark,
                  ),
                ],
                SizedBox(width: 10.w),
                // Avatar (36.r — horizontally & vertically centered with rank)
                UserAvatar(
                  photoUrl: currentUser.photoUrl,
                  size: 36.r,
                  border: Border.all(
                    color: tokens.border,
                    width: 1.5,
                  ),
                ),
                SizedBox(width: 10.w),
                // Name + label (vertically centered in row)
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          isRanked
                              ? context.tr(
                                  'leaderboard.your_standing',
                                  fallback: 'Your Standing',
                                )
                              : context.tr(
                                  'leaderboard.join_competition',
                                  fallback: 'Join Competition',
                                ),
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 10.5.sp,
                            fontWeight: FontWeight.w900,
                            color: secondaryTextColor,
                            letterSpacing: 1.1,
                          ),
                          maxLines: 1,
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          currentUser.getSafeDisplayName(
                            fallback: context.tr(
                              'leaderboard.player',
                              fallback: 'Player',
                            ),
                          ),
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w900,
                            color: contrastColor,
                          ),
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                ),
                // Trailing Score & Status when pinned/collapsed (smooth fade-in)
                if (collapseProgress > 0.35) ...[
                  SizedBox(width: 8.w),
                  Opacity(
                    opacity: ((collapseProgress - 0.35) / 0.65).clamp(0.0, 1.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            primaryScoreText,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w900,
                              color: indigoInk,
                            ),
                          ),
                        ),
                        SizedBox(height: 1.h),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isWeekly) ...[
                                if (rank >= 1 && rank <= 3) ...[
                                  Icon(
                                    LucideIcons.trophy,
                                    size: 11.sp,
                                    color: goldInk,
                                  ),
                                  SizedBox(width: 3.w),
                                  Text(
                                    'Podium',
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 10.5.sp,
                                      fontWeight: FontWeight.w700,
                                      color: secondaryTextColor,
                                    ),
                                  ),
                                ] else if (rank <= 10) ...[
                                  Icon(
                                    LucideIcons.zap,
                                    size: 11.sp,
                                    color: indigoInk,
                                  ),
                                  SizedBox(width: 3.w),
                                  Text(
                                    'Top 10',
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 10.5.sp,
                                      fontWeight: FontWeight.w700,
                                      color: secondaryTextColor,
                                    ),
                                  ),
                                ] else ...[
                                  Icon(
                                    Icons.directions_run_rounded,
                                    size: 11.sp,
                                    color: secondaryTextColor,
                                  ),
                                  SizedBox(width: 2.w),
                                  Text(
                                    'Contender',
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 10.5.sp,
                                      fontWeight: FontWeight.w700,
                                      color: secondaryTextColor,
                                    ),
                                  ),
                                ],
                              ] else ...[
                                Icon(
                                  LucideIcons.flame,
                                  size: 11.sp,
                                  color: warmOrangeInk,
                                ),
                                SizedBox(width: 2.w),
                                Text(
                                  '${currentUser.currentStreak}d Streak',
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 10.5.sp,
                                    fontWeight: FontWeight.w700,
                                    color: secondaryTextColor,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            if (collapseProgress < 1.0)
              ClipRect(
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: 1.0 - collapseProgress,
                  child: Opacity(
                    opacity: 1.0 - collapseProgress,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(height: 10.h),
                        // Progress bar with smooth relative fill (0.0 when XP is 0)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3.r),
                          child: LinearProgressIndicator(
                            value: relativeProgress,
                            minHeight: 5.h,
                            backgroundColor: isDark
                                ? Colors.white.withValues(alpha: 0.12)
                                : AppColors.slate200,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              indigoInk,
                            ),
                          ),
                        ),
                        SizedBox(height: 6.h),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      statusZoneIcon,
                                      size: 12.sp,
                                      color: statusZoneIconColor,
                                    ),
                                    SizedBox(width: 4.w),
                                    Text(
                                      statusZoneText,
                                      maxLines: 1,
                                      softWrap: false,
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 10.5.sp,
                                        fontWeight: FontWeight.w700,
                                        color: tokens.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(width: 8.w),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                primaryScoreText,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 10.5.sp,
                                  fontWeight: FontWeight.w800,
                                  color: indigoInk,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    if (onTap != null) {
      return GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: card,
      );
    }
    return card;
  }

  Widget _buildRankChangeIndicator(int previousRank, int currentRank, bool isDark) {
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
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.5.h),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8.r),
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
            SizedBox(width: 2.5.w),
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
