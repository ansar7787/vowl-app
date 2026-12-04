import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/core/presentation/widgets/vowl_micro_loader.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_reward_helper.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/last_week_winners_bottom_sheet.dart';

class WeeklyLeagueRewardsBanner extends StatefulWidget {
  final UserEntity? currentUser;
  final List<Map<String, dynamic>> lastWeekWinners;
  final List<UserEntity>? allUsers;
  final Future<void> Function(int rank, int vipDays, int coins, String weekKey)?
  onClaimReward;
  final VoidCallback? onQuickMatch;

  const WeeklyLeagueRewardsBanner({
    super.key,
    this.currentUser,
    this.lastWeekWinners = const [],
    this.allUsers,
    this.onClaimReward,
    this.onQuickMatch,
  });

  /// Computes the ISO-8601 week key (e.g. '2026-W45') for a given date.
  static String getCurrentWeekKey([DateTime? date]) =>
      WeeklyLeagueRewardHelper.getCurrentWeekKey(date);

  /// Computes the ISO-8601 week key for the previous week.
  static String getPreviousWeekKey([DateTime? date]) =>
      WeeklyLeagueRewardHelper.getPreviousWeekKey(date);

  @override
  State<WeeklyLeagueRewardsBanner> createState() =>
      _WeeklyLeagueRewardsBannerState();
}

class _WeeklyLeagueRewardsBannerState extends State<WeeklyLeagueRewardsBanner> {
  late Timer _timer;
  Duration _timeUntilReset = Duration.zero;
  bool _isClaiming = false;
  final Set<String> _locallyClaimedWeekKeys = {};

  @override
  void initState() {
    super.initState();
    _calculateTimeUntilReset();
    _timer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _calculateTimeUntilReset(),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _calculateTimeUntilReset() {
    final now = DateTime.now().toUtc();
    // Sunday is weekday 7
    final daysUntilSunday = (7 - now.weekday) % 7;
    final nextSunday = DateTime.utc(
      now.year,
      now.month,
      now.day + daysUntilSunday,
      23,
      59,
      59,
    );
    final diff = nextSunday.difference(now);
    if (mounted) {
      setState(() {
        _timeUntilReset = diff.isNegative ? Duration.zero : diff;
      });
    }
  }

  Future<void> _handleClaimDirect(String targetWeekKey) async {
    if (_isClaiming) return;
    final user = widget.currentUser;
    if (user == null) return;
    int rank = user.previousRank ?? 10;
    final myWinnerIndex = widget.lastWeekWinners.indexWhere(
      (w) => w['id'] == user.id,
    );
    if (myWinnerIndex >= 0) {
      final winnerRank =
          (widget.lastWeekWinners[myWinnerIndex]['rank'] as num?)?.toInt();
      if (winnerRank != null && winnerRank >= 1 && winnerRank <= 10) {
        rank = winnerRank;
      }
    }
    final vipDays = WeeklyLeagueRewardHelper.getVipDays(rank);
    final coins = WeeklyLeagueRewardHelper.getCoins(rank);

    setState(() => _isClaiming = true);
    try {
      bool claimed = true;
      if (widget.onClaimReward != null) {
        await widget.onClaimReward!(rank, vipDays, coins, targetWeekKey);
      } else {
        claimed = await WeeklyLeagueRewardHelper.claimReward(
          context: context,
          user: user,
          rank: rank,
          vipDays: vipDays,
          coins: coins,
          weekKey: targetWeekKey,
          showCelebrationDialog: true,
        );
      }
      if (claimed && mounted) {
        setState(() {
          _locallyClaimedWeekKeys.add(targetWeekKey);
        });
      }
    } catch (_) {
      // Failure snackbar is surfaced by WeeklyLeagueRewardHelper.claimReward;
      // keep the banner unclaimed so the user can retry.
    } finally {
      if (mounted) {
        setState(() => _isClaiming = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;

    final surfaceColor = tokens.surface;
    final borderColor = tokens.border;
    final textSecondary = tokens.textSecondary;
    final goldInk = isDark ? AppColors.goldLight : AppColors.goldInk;
    final goldGraphic =
        isDark ? AppColors.goldLight : AppColors.goldSolid;
    final silverInk = isDark ? AppColors.slate200 : AppColors.slate600;
    final bronzeInk = isDark
        ? const Color(0xFFFDBA74)
        : const Color(0xFFC2410C);
    final indigoInk = isDark ? AppColors.blue300 : AppColors.indigo600;
    final liveInk = isDark ? AppColors.emerald400 : const Color(0xFF047857);

    final hours = _timeUntilReset.inHours;
    final days = _timeUntilReset.inDays;
    final remainingText = days > 0
        ? '${days}d ${hours % 24}h left'
        : '${hours}h ${_timeUntilReset.inMinutes % 60}m left';

    // Check offline win-back: Did user finish top 10 last week and hasn't claimed?
    final user = widget.currentUser;
    final prevWeekKey = WeeklyLeagueRewardHelper.getPreviousWeekKey();
    final curWeekKey = WeeklyLeagueRewardHelper.getCurrentWeekKey();
    final targetWeekKey = WeeklyLeagueRewardHelper.getTargetWeekKey(user);

    final int? winnerRank;
    final myWinnerIndex = widget.lastWeekWinners.indexWhere(
      (w) => w['id'] == user?.id,
    );
    if (myWinnerIndex >= 0) {
      final r = (widget.lastWeekWinners[myWinnerIndex]['rank'] as num?)?.toInt() ??
          (myWinnerIndex + 1);
      winnerRank = (r >= 1 && r <= 10) ? r : null;
    } else {
      winnerRank = null;
    }

    final bool isEligibleWeek = user != null &&
        (user.previousRankWeekKey == null ||
            user.previousRankWeekKey == prevWeekKey ||
            user.previousRankWeekKey == curWeekKey);
    final int? effectiveRank = winnerRank ??
        ((user?.previousRank != null &&
                user!.previousRank! >= 1 &&
                user.previousRank! <= 10 &&
                isEligibleWeek)
            ? user.previousRank
            : null);
    final bool isTop10Finisher = effectiveRank != null;

    final isLocallyClaimed = _locallyClaimedWeekKeys.contains(targetWeekKey);
    final bool isClaimed = isLocallyClaimed ||
        (user != null && user.claimedWeeklyRewardWeekKeys.contains(targetWeekKey));

    final bool hasUnclaimedLastWeek = isTop10Finisher && !isClaimed;
    final bool hasClaimedLastWeek = isTop10Finisher && isClaimed;

    return Container(
      margin: EdgeInsetsDirectional.only(
        start: AppSpacing.screen,
        end: AppSpacing.screen,
        top: 6.h,
        bottom: 0,
      ),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(color: borderColor, width: 1.w),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: League Title & Unified Live Countdown
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Left: Unified Clickable Header Capsule: Gift Icon + "Rewards & Winners" + Chevron
              Flexible(
                child: Semantics(
                  button: true,
                  label: context.tr(
                    'leaderboard.rewards_and_winners',
                    fallback: 'Rewards & Winners',
                  ),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      try {
                        if (di.sl.isRegistered<HapticService>()) {
                          di.sl<HapticService>().selection();
                        }
                      } catch (_) {}
                      LastWeekWinnersBottomSheet.show(
                        context: context,
                        winners: widget.lastWeekWinners,
                        allUsers: widget.allUsers,
                        currentUser: widget.currentUser,
                        weekKey: targetWeekKey,
                        onClaimReward: (rank, vipDays, coins, weekKey) async {
                          if (widget.onClaimReward != null) {
                            await widget.onClaimReward!(
                              rank,
                              vipDays,
                              coins,
                              weekKey,
                            );
                          } else if (widget.currentUser != null) {
                            await WeeklyLeagueRewardHelper.claimReward(
                              context: context,
                              user: widget.currentUser!,
                              rank: rank,
                              vipDays: vipDays,
                              coins: coins,
                              weekKey: weekKey,
                              showCelebrationDialog: true,
                            );
                          }
                          if (mounted) {
                            setState(() {
                              _locallyClaimedWeekKeys.add(weekKey);
                            });
                          }
                        },
                      );
                    },
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 5.h,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.surfaceVariant,
                          borderRadius: BorderRadius.circular(10.r),
                          border: Border.all(color: borderColor),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              LucideIcons.gift,
                              size: 13.sp,
                              color: goldGraphic,
                            ),
                            SizedBox(width: 5.w),
                            Text(
                              context.tr(
                                'leaderboard.rewards_and_winners',
                                fallback: 'Rewards & Winners',
                              ),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 11.5.sp,
                                fontWeight: FontWeight.w800,
                                color: tokens.textPrimary,
                                letterSpacing: 0.1,
                              ),
                            ),
                            SizedBox(width: 3.w),
                            Icon(
                              isRtl
                                  ? LucideIcons.chevronLeft
                                  : LucideIcons.chevronRight,
                              size: 13.sp,
                              color: textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 8.w),

              // Right: Unified Live Status & Countdown Capsule
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 5.h,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.surfaceVariant,
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Emerald live dot
                      Container(
                        width: 6.5.r,
                        height: 6.5.r,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: liveInk,
                        ),
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        'Live',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w800,
                          color: liveInk,
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 5.w),
                        child: Text(
                          '·',
                          style: TextStyle(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w900,
                            color: textSecondary,
                          ),
                        ),
                      ),
                      Icon(
                        LucideIcons.clock,
                        size: 11.sp,
                        color: textSecondary,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        remainingText,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w700,
                          color: textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: 14.h),

          // Podium Prize Grid (4 Tier Cards)
          Row(
            children: [
              Expanded(
                child: _buildPrizeColumn(
                  rankLabel: '1st',
                  icon: LucideIcons.trophy,
                  vipText: '7d VIP',
                  coinAmount: 500,
                  accentColor: goldGraphic,
                  goldInk: goldInk,
                  isDark: isDark,
                ),
              ),
              SizedBox(width: 6.w),
              Expanded(
                child: _buildPrizeColumn(
                  rankLabel: '2nd',
                  icon: LucideIcons.medal,
                  vipText: '3d VIP',
                  coinAmount: 300,
                  accentColor: silverInk,
                  goldInk: goldInk,
                  isDark: isDark,
                ),
              ),
              SizedBox(width: 6.w),
              Expanded(
                child: _buildPrizeColumn(
                  rankLabel: '3rd',
                  icon: LucideIcons.award,
                  vipText: '1d VIP',
                  coinAmount: 200,
                  accentColor: bronzeInk,
                  goldInk: goldInk,
                  isDark: isDark,
                ),
              ),
              SizedBox(width: 6.w),
              Expanded(
                child: _buildPrizeColumn(
                  rankLabel: '4-10th',
                  icon: LucideIcons.zap,
                  vipText: 'Top 10',
                  coinAmount: 100,
                  accentColor: indigoInk,
                  goldInk: goldInk,
                  isDark: isDark,
                ),
              ),
            ],
          ),

          // Unclaimed Offline Win-Back Banner or Claimed Celebration Status
          if (hasUnclaimedLastWeek || hasClaimedLastWeek) ...[
            SizedBox(height: 12.h),
            Builder(
              builder: (context) {
                final rank = effectiveRank;
                final rankTitle = WeeklyLeagueRewardHelper.getRankTitle(rank);
                final rankSubtitle =
                    WeeklyLeagueRewardHelper.getRankSubtitle(rank);
                final vipDays = WeeklyLeagueRewardHelper.getVipDays(rank);
                final coins = WeeklyLeagueRewardHelper.getCoins(rank);

                final Color bannerAccent;
                final IconData bannerIcon;
                switch (rank) {
                  case 1:
                    bannerAccent = goldGraphic;
                    bannerIcon = LucideIcons.trophy;
                    break;
                  case 2:
                    bannerAccent = silverInk;
                    bannerIcon = LucideIcons.medal;
                    break;
                  case 3:
                    bannerAccent = bronzeInk;
                    bannerIcon = LucideIcons.award;
                    break;
                  default:
                    bannerAccent = indigoInk;
                    bannerIcon = LucideIcons.zap;
                }

                final cardBg = isMidnight
                    ? const Color(0xFF0F1523)
                    : (isDark
                        ? const Color(0xFF1E293B)
                        : const Color(0xFFF8FAFC));

                return Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(
                      color: bannerAccent.withValues(alpha: isDark ? 0.4 : 0.3),
                      width: 1.w,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(7.r),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: bannerAccent.withValues(
                            alpha: isDark ? 0.16 : 0.10,
                          ),
                        ),
                        child: Icon(
                          bannerIcon,
                          size: 18.sp,
                          color: bannerAccent,
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Rank #$rank Last Week!',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 10.5.sp,
                                fontWeight: FontWeight.w800,
                                color: bannerAccent,
                              ),
                            ),
                            SizedBox(height: 1.h),
                            Text(
                              rankTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 13.sp,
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
                                    hasClaimedLastWeek
                                        ? 'Awarded: '
                                        : '$rankSubtitle · ',
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 10.5.sp,
                                      fontWeight: FontWeight.w600,
                                      color: textSecondary,
                                    ),
                                  ),
                                  if (vipDays > 0) ...[
                                    Text(
                                      '${vipDays}d VIP · ',
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 10.5.sp,
                                        fontWeight: FontWeight.w600,
                                        color: textSecondary,
                                      ),
                                    ),
                                  ],
                                  Icon(
                                    LucideIcons.coins,
                                    size: 12.sp,
                                    color: goldGraphic,
                                  ),
                                  SizedBox(width: 2.w),
                                  Text(
                                    '+$coins',
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 10.5.sp,
                                      fontWeight: FontWeight.w900,
                                      color: goldInk,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (hasUnclaimedLastWeek)
                        ElevatedButton(
                          onPressed: _isClaiming
                              ? null
                              : () {
                                  try {
                                    if (di.sl.isRegistered<HapticService>()) {
                                      di.sl<HapticService>().selection();
                                    }
                                  } catch (_) {}
                                  _handleClaimDirect(targetWeekKey);
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.indigo600,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(
                              horizontal: 14.w,
                              vertical: 8.h,
                            ),
                            minimumSize: Size(0, 36.h),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                            elevation: 0,
                          ),
                          child: _isClaiming
                              ? const VowlMicroLoader(
                                  size: 14,
                                  color: Colors.white,
                                )
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Claim',
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 12.sp,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    SizedBox(width: 4.w),
                                    Icon(
                                      LucideIcons.coins,
                                      size: 12.sp,
                                      color: const Color(0xFFFDE68A),
                                    ),
                                    SizedBox(width: 2.w),
                                    Text(
                                      '+$coins',
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 11.sp,
                                        fontWeight: FontWeight.w900,
                                        color: const Color(0xFFFDE68A),
                                      ),
                                    ),
                                  ],
                                ),
                        )
                      else
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 6.h,
                          ),
                          decoration: BoxDecoration(
                            color: liveInk.withValues(
                              alpha: isDark ? 0.22 : 0.14,
                            ),
                            borderRadius: BorderRadius.circular(10.r),
                            border: Border.all(
                              color: liveInk.withValues(alpha: 0.45),
                              width: 1.w,
                            ),
                          ),
                          child: Text(
                            'Claimed',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 11.5.sp,
                              fontWeight: FontWeight.w900,
                              color: liveInk,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPrizeColumn({
    required String rankLabel,
    required IconData icon,
    required String vipText,
    required int coinAmount,
    required Color accentColor,
    required Color goldInk,
    required bool isDark,
  }) {
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final columnBg = isMidnight
        ? const Color(0xFF0F1523)
        : (isDark ? const Color(0xFF1A2338) : const Color(0xFFF8FAFC));

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: columnBg,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.28),
          width: 1.w,
        ),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 12.sp, color: accentColor),
                SizedBox(width: 3.w),
                Text(
                  rankLabel,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w900,
                    color: rankLabel == '1st' ? goldInk : accentColor,
                  ),
                ),
              ],
            ),
            SizedBox(height: 3.h),
            Text(
              vipText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 10.5.sp,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : AppColors.slate900,
                height: 1.1,
              ),
            ),
            SizedBox(height: 3.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  LucideIcons.coins,
                  size: 11.5.sp,
                  color: isDark
                      ? AppColors.goldLight
                      : AppColors.goldSolid,
                ),
                SizedBox(width: 2.w),
                Text(
                  '+$coinAmount',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w900,
                    color: goldInk,
                    height: 1.1,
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
