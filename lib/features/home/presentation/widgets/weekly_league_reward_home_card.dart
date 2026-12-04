import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/vowl_micro_loader.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_reward_helper.dart';

/// Modern inline claim card shown on the Home dashboard when the logged-in user
/// placed in the Weekly League Top 10 last week and has not yet claimed their prize.
///
/// Features:
/// - Prominently celebrates winner status (Champion 1st, Silver 2nd, Bronze 3rd, Top 10).
/// - Instant 1-tap claim execution with zero redundant modals.
/// - Triggers celebratory confetti fanfare upon claim.
class WeeklyLeagueRewardHomeCard extends StatefulWidget {
  final UserEntity user;

  const WeeklyLeagueRewardHomeCard({super.key, required this.user});

  @override
  State<WeeklyLeagueRewardHomeCard> createState() =>
      _WeeklyLeagueRewardHomeCardState();
}

class _WeeklyLeagueRewardHomeCardState
    extends State<WeeklyLeagueRewardHomeCard> {
  bool _isClaiming = false;

  Future<void> _handleClaim(
    int rank,
    int vipDays,
    int coins,
    String weekKey,
  ) async {
    if (_isClaiming) return;
    setState(() => _isClaiming = true);

    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }

    try {
      await WeeklyLeagueRewardHelper.claimReward(
        context: context,
        user: widget.user,
        rank: rank,
        vipDays: vipDays,
        coins: coins,
        weekKey: weekKey,
        showCelebrationDialog: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isClaiming = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!WeeklyLeagueRewardHelper.hasUnclaimedReward(widget.user)) {
      return const SizedBox.shrink();
    }

    final tokens = context.tokens;
    final isDark = context.isDark;
    final isMidnight = context.isMidnight;

    final rank = widget.user.previousRank ?? 10;
    final vipDays = WeeklyLeagueRewardHelper.getVipDays(rank);
    final coins = WeeklyLeagueRewardHelper.getCoins(rank);
    final weekKey = WeeklyLeagueRewardHelper.getTargetWeekKey(widget.user);

    final title = WeeklyLeagueRewardHelper.getRankTitle(rank);
    final placeLabel = switch (rank) {
      1 => '1st Place',
      2 => '2nd Place',
      3 => '3rd Place',
      _ => 'Rank #$rank',
    };
    final subtitlePrefix = vipDays > 0
        ? '$placeLabel · ${vipDays}d VIP · '
        : '$placeLabel · ';

    final accentColor = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final coinColor = isDark ? AppColors.amber400 : AppColors.amber500;
    final IconData icon = switch (rank) {
      1 => LucideIcons.trophy,
      2 => LucideIcons.medal,
      3 => LucideIcons.award,
      _ => LucideIcons.zap,
    };

    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? const Color(0xFF131A29) : tokens.surface);
    final borderColor = isMidnight
        ? Colors.white.withValues(alpha: 0.14)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : tokens.border);

    return RepaintBoundary(
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        child: Container(
          margin: EdgeInsetsDirectional.fromSTEB(
            AppSpacing.screen,
            14.h,
            AppSpacing.screen,
            0,
          ),
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(color: borderColor, width: 1.0),
          ),
          child: Row(
            children: [
              // Clean Brand Indigo Icon Badge
              Container(
                padding: EdgeInsets.all(9.r),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.indigo500.withValues(
                    alpha: isDark ? 0.16 : 0.10,
                  ),
                  border: Border.all(
                    color: accentColor.withValues(alpha: isDark ? 0.35 : 0.24),
                    width: 1.0,
                  ),
                ),
                child: Icon(icon, size: 20.sp, color: accentColor),
              ),
              SizedBox(width: 12.w),

              // Title & Compact Subtitle Row
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.w900,
                        color: tokens.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            subtitlePrefix,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 11.5.sp,
                              fontWeight: FontWeight.w600,
                              color: tokens.textSecondary,
                            ),
                          ),
                          Icon(
                            LucideIcons.coins,
                            size: 12.sp,
                            color: coinColor,
                          ),
                          SizedBox(width: 3.w),
                          Text(
                            '$coins',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 11.5.sp,
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 12.w),

              // 1-Tap Claim Button (clean Brand Indigo + white text)
              Semantics(
                button: true,
                label: 'Claim $title',
                child: ScaleButton(
                  onTap: _isClaiming
                      ? null
                      : () => _handleClaim(rank, vipDays, coins, weekKey),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 8.5.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.indigo600,
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: _isClaiming
                        ? const VowlMicroLoader(size: 14, color: Colors.white)
                        : Text(
                            'Claim',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

