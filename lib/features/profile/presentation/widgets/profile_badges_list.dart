import 'dart:math' as math;
import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/constants/badge_constants.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Horizontal badge carousel showcasing curriculum milestones, real-time XP
/// progress, claimable Adventure coin bounties, and Trophy Room entry.
class ProfileBadgesList extends StatefulWidget {
  /// Current authenticated [user] entity.
  final UserEntity user;

  /// Creates a [ProfileBadgesList] for [user].
  const ProfileBadgesList({super.key, required this.user});

  @override
  State<ProfileBadgesList> createState() => _ProfileBadgesListState();
}

class _ProfileBadgesListState extends State<ProfileBadgesList> {
  late final PageController _pageController;

  HapticService? get _haptic =>
      di.sl.isRegistered<HapticService>() ? di.sl<HapticService>() : null;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      viewportFraction: 0.56,
      initialPage: _initialFocusedIndex(),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  bool _isBadgeUnlocked(BadgeData badge) {
    return widget.user.badges.contains(badge.id) ||
        (badge.minLevel != null &&
            (widget.user.claimedLevelMilestones.contains(badge.minLevel!) ||
                widget.user.level >= badge.minLevel!));
  }

  bool _canClaimMilestoneReward(BadgeData badge) {
    final minLevel = badge.minLevel;
    if (minLevel == null) return false;
    return widget.user.level >= minLevel &&
        !widget.user.claimedLevelMilestones.contains(minLevel);
  }

  int _initialFocusedIndex() {
    final allBadges = BadgeConstants.badges;
    if (allBadges.isEmpty) return 0;

    // Prioritize any reached badge whose coin bounty hasn't been claimed yet.
    final claimableIdx = allBadges.indexWhere(_canClaimMilestoneReward);
    if (claimableIdx != -1) return claimableIdx;

    // Otherwise focus the next locked milestone the user is working toward.
    final nextLockedIdx = allBadges.indexWhere((b) => !_isBadgeUnlocked(b));
    if (nextLockedIdx != -1) return nextLockedIdx;

    return allBadges.length - 1;
  }

  int _xpForLevel(int targetLevel) {
    if (targetLevel <= 1) return 0;
    return (targetLevel - 1) * UserGameConstants.kXpPerLevel;
  }

  double _levelProgressRatio(BadgeData badge) {
    final minLevel = badge.minLevel ?? 1;
    if (_isBadgeUnlocked(badge)) return 1.0;
    final neededTotalXp = _xpForLevel(minLevel);
    if (neededTotalXp <= 0) return 1.0;
    return (widget.user.totalExp / neededTotalXp).clamp(0.0, 1.0);
  }

  void _showBadgeDetailSheet(BuildContext context, BadgeData badge) {
    _haptic?.selection();
    final isEarned = _isBadgeUnlocked(badge);
    final canClaim = _canClaimMilestoneReward(badge);
    final minLevel = badge.minLevel ?? 1;
    final targetXp = _xpForLevel(minLevel);
    final xpRemaining = math.max(0, targetXp - widget.user.totalExp);
    final progress = _levelProgressRatio(badge);
    final isClaimedCoins =
        badge.minLevel != null &&
        widget.user.claimedLevelMilestones.contains(badge.minLevel!);

    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (sheetCtx) {
        final tokens = sheetCtx.tokens;
        final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;
        final isMidnight =
            isDark &&
            Theme.of(sheetCtx).scaffoldBackgroundColor == Colors.black;
        final sheetBg = isMidnight
            ? AppColors.midnightSurface
            : (isDark ? AppColors.midnightNavy : Colors.white);
        final insetBg = isMidnight
            ? Colors.black
            : (isDark ? AppColors.slate900 : AppColors.slate50);
        final ink = badge.accessibleInk(isDark: isDark);
        final title = sheetCtx.tr(badge.nameKey, fallback: badge.fallbackTitle);
        final bottomPad = 24.h + MediaQuery.paddingOf(sheetCtx).bottom;

        return Container(
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, bottomPad),
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
            border: Border(
              top: BorderSide(
                color: isMidnight
                    ? Colors.white.withValues(alpha: 0.14)
                    : tokens.borderSubtle,
              ),
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 40.w,
                      height: 4.h,
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.slate700 : AppColors.slate300,
                        borderRadius: BorderRadius.circular(2.r),
                      ),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Semantics(
                        button: true,
                        label: sheetCtx.tr('common.close', fallback: 'Close'),
                        child: ScaleButton(
                          onTap: () => Navigator.of(sheetCtx).pop(),
                          child: Container(
                            width: 34.r,
                            height: 34.r,
                            decoration: BoxDecoration(
                              color: insetBg,
                              shape: BoxShape.circle,
                              border: Border.all(color: tokens.borderSubtle),
                            ),
                            child: Icon(
                              Icons.close_rounded,
                              size: 18.r,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.h),

                // Medallion preview
                _BadgeMedallion(
                  badge: badge,
                  isEarned: isEarned,
                  isDark: isDark,
                  size: 82.r,
                  iconSize: 38.r,
                ),
                SizedBox(height: 14.h),

                Text(
                  title.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w900,
                    color: tokens.textPrimary,
                    letterSpacing: 1.0,
                  ),
                ),
                SizedBox(height: 6.h),

                // Status badge
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 5.h,
                  ),
                  decoration: BoxDecoration(
                    color: isEarned
                        ? ink.withValues(alpha: isDark ? 0.18 : 0.12)
                        : insetBg,
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(
                      color: isEarned
                          ? ink.withValues(alpha: 0.45)
                          : tokens.borderSubtle,
                    ),
                  ),
                  child: Text(
                    canClaim
                        ? sheetCtx.tr(
                            'profile.milestone_reward_ready',
                            fallback: 'UNLOCKED • REWARD READY',
                          )
                        : isEarned
                        ? sheetCtx
                              .tr(
                                'profile.level_achieved',
                                fallback: 'LEVEL $minLevel ACHIEVED',
                                args: ['$minLevel'],
                              )
                              .toUpperCase()
                        : sheetCtx.tr(
                            'adventure.reach_level',
                            fallback: 'Reach Level $minLevel',
                            args: ['$minLevel'],
                          ),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w800,
                      color: isEarned ? ink : tokens.textSecondary,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                SizedBox(height: 18.h),

                // Progress & Coin Bounty Card
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(16.r),
                  decoration: BoxDecoration(
                    color: insetBg,
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(color: tokens.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              sheetCtx.tr(
                                'profile.level_progress',
                                fallback: 'Level Progress',
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 12.5.sp,
                                fontWeight: FontWeight.w700,
                                color: tokens.textSecondary,
                              ),
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Lvl ${math.min(widget.user.level, minLevel)} / $minLevel',
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w900,
                                  color: isEarned ? ink : tokens.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8.h),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8.r),
                        child: SizedBox(
                          height: 8.h,
                          child: LinearProgressIndicator(
                            value: progress,
                            backgroundColor: isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : AppColors.slate200,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isEarned ? ink : AppColors.indigo500,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              isEarned
                                  ? '$targetXp / $targetXp XP'
                                  : '${widget.user.totalExp} / $targetXp XP',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 11.5.sp,
                                fontWeight: FontWeight.w600,
                                color: tokens.textTertiary,
                              ),
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                isEarned
                                    ? sheetCtx.tr(
                                        'common.completed',
                                        fallback: 'Completed',
                                      )
                                    : '$xpRemaining XP left',
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 11.5.sp,
                                  fontWeight: FontWeight.w800,
                                  color: isEarned ? AppColors.emerald500 : ink,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 12.h),
                      Divider(height: 1, color: tokens.divider),
                      SizedBox(height: 12.h),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              sheetCtx.tr(
                                'adventure.milestone_bounty',
                                fallback: 'Adventure Bounty',
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 12.5.sp,
                                fontWeight: FontWeight.w700,
                                color: tokens.textSecondary,
                              ),
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              VowlCoinIcon(size: 16.r),
                              SizedBox(width: 6.w),
                              Text(
                                isClaimedCoins
                                    ? '+${badge.coinReward} Claimed'
                                    : '+${badge.coinReward} Coins',
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w900,
                                  color: isClaimedCoins
                                      ? (isDark
                                            ? AppColors.emerald400
                                            : const Color(0xFF047857))
                                      : (isDark
                                            ? AppColors.goldLight
                                            : AppColors.goldInk),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 18.h),

                // Primary CTA
                ScaleButton(
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    if (!isClaimedCoins) {
                      context.push(AppRouter.levelRoute);
                    }
                  },
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                    decoration: BoxDecoration(
                      color: AppColors.indigo600,
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      canClaim
                          ? 'Claim +${badge.coinReward} Coins in Adventure'
                          : isClaimedCoins
                          ? sheetCtx.tr('common.got_it', fallback: 'Got It')
                          : 'View Adventure Level Road',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 14.5.sp,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final allBadges = BadgeConstants.badges;
    final totalBadges = allBadges.length;
    final earnedCount = allBadges.where(_isBadgeUnlocked).length;

    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);

    return Column(
      children: [
        // ── 1. Collection Progress Counter ──
        Padding(
          padding: EdgeInsetsDirectional.only(
            start: 20.w,
            end: 20.w,
            bottom: 16.h,
          ),
          child: _buildProgressCounter(context, earnedCount, totalBadges),
        ),

        // ── 2. Full 8-Milestone Trophy Carousel ──
        SizedBox(
          height: math.max(198.0, 214.h),
          child: PageView.builder(
            controller: _pageController,
            physics: const BouncingScrollPhysics(),
            onPageChanged: (index) {
              try {
                _haptic?.selection();
              } catch (_) {}
            },
            itemCount: allBadges.length,
            itemBuilder: (context, index) {
              final badge = allBadges[index];
              final isEarned = _isBadgeUnlocked(badge);
              final canClaim = _canClaimMilestoneReward(badge);
              final ink = badge.accessibleInk(isDark: isDark);
              final progress = _levelProgressRatio(badge);
              final minLevel = badge.minLevel ?? 0;

              return AnimatedBuilder(
                animation: _pageController,
                builder: (context, child) {
                  double value = 0.0;
                  if (_pageController.position.haveDimensions) {
                    value = (_pageController.page ?? 0.0) - index;
                  } else {
                    value = (_pageController.initialPage - index).toDouble();
                  }

                  final tiltY = (value * 0.32).clamp(-0.6, 0.6);
                  final scale = 1.0 - (value.abs() * 0.12).clamp(0.0, 0.24);

                  return Transform(
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateY(tiltY),
                    alignment: FractionalOffset.center,
                    child: Transform.scale(
                      scale: scale,
                      child: ScaleButton(
                        onTap: () => _showBadgeDetailSheet(context, badge),
                        child: Container(
                          margin: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 8.h,
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: 12.w,
                            vertical: 12.h,
                          ),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(24.r),
                            border: Border.all(
                              color: canClaim
                                  ? AppColors.indigo500
                                  : isEarned
                                  ? ink.withValues(alpha: isDark ? 0.45 : 0.35)
                                  : tokens.borderSubtle,
                              width: canClaim ? 1.5 : 1.0,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Medallion Graphic (zero white-on-white ShaderMask)
                              Semantics(
                                label: isEarned
                                    ? context.tr(
                                        'profile.badge_semantic_label',
                                        fallback: 'Badge earned',
                                        args: [
                                          context.tr(
                                            badge.nameKey,
                                            fallback: badge.fallbackTitle,
                                          ),
                                          '$minLevel',
                                        ],
                                      )
                                    : 'Locked badge, Level $minLevel required',
                                button: true,
                                child: ExcludeSemantics(
                                  child: _BadgeMedallion(
                                    badge: badge,
                                    isEarned: isEarned,
                                    isDark: isDark,
                                    size: 68.r,
                                    iconSize: 32.r,
                                  ),
                                ),
                              ),

                              // Title + Progress / Status Pill
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AutoSizeText(
                                    context
                                        .tr(
                                          badge.nameKey,
                                          fallback: badge.fallbackTitle,
                                        )
                                        .toUpperCase(),
                                    maxLines: 1,
                                    minFontSize: 10,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      color: isEarned
                                          ? tokens.textPrimary
                                          : tokens.textSecondary,
                                      fontSize: 13.sp,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.0,
                                    ),
                                  ),
                                  SizedBox(height: 8.h),

                                  if (canClaim)
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 10.w,
                                        vertical: 5.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.indigo600,
                                        borderRadius: BorderRadius.circular(
                                          14.r,
                                        ),
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          'CLAIM +${badge.coinReward}',
                                          maxLines: 1,
                                          style: TextStyle(
                                            fontFamily: 'Outfit',
                                            color: Colors.white,
                                            fontSize: 10.5.sp,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.7,
                                          ),
                                        ),
                                      ),
                                    )
                                  else if (isEarned)
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 10.w,
                                        vertical: 4.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: ink.withValues(
                                          alpha: isDark ? 0.18 : 0.12,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          14.r,
                                        ),
                                        border: Border.all(
                                          color: ink.withValues(alpha: 0.40),
                                          width: 1,
                                        ),
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          context
                                              .tr(
                                                'profile.level_achieved',
                                                fallback:
                                                    'LEVEL $minLevel ACHIEVED',
                                                args: ['$minLevel'],
                                              )
                                              .toUpperCase(),
                                          maxLines: 1,
                                          style: TextStyle(
                                            fontFamily: 'Outfit',
                                            color: ink,
                                            fontSize: 10.sp,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.6,
                                          ),
                                        ),
                                      ),
                                    )
                                  else ...[
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6.r),
                                      child: SizedBox(
                                        height: 5.h,
                                        width: double.infinity,
                                        child: LinearProgressIndicator(
                                          value: progress,
                                          backgroundColor: isMidnight
                                              ? Colors.black
                                              : (isDark
                                                    ? AppColors.slate900
                                                    : AppColors.slate100),
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                ink,
                                              ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: 6.h),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        'LVL ${widget.user.level} / $minLevel',
                                        maxLines: 1,
                                        style: TextStyle(
                                          fontFamily: 'Outfit',
                                          color: tokens.textSecondary,
                                          fontSize: 10.5.sp,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.7,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        SizedBox(height: 14.h),

        // ── 3. Dedicated Trophy Room CTA Button ──
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          child: _buildExploreTrophyRoomButton(context),
        ),
      ],
    );
  }

  /// Exclusive gateway CTA to navigate to the 3D Trophy Room.
  Widget _buildExploreTrophyRoomButton(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final violetInk = isDark
        ? const Color(0xFFA78BFA)
        : const Color(0xFF6D28D9);
    final label = context.tr(
      'profile.explore_trophy_room',
      fallback: 'Explore Full Trophy Room',
    );
    final surface = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);

    return Semantics(
      button: true,
      label: label,
      child: ScaleButton(
        onTap: () {
          try {
            _haptic?.selection();
          } catch (_) {}
          context.push(AppRouter.trophyRoomRoute);
        },
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 16.w),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(
              color: violetInk.withValues(alpha: 0.35),
              width: 1.0,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(6.r),
                decoration: BoxDecoration(
                  color: violetInk.withValues(alpha: isDark ? 0.18 : 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.emoji_events_rounded,
                  color: violetInk,
                  size: 18.r,
                ),
              ),
              SizedBox(width: 10.w),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w800,
                    color: tokens.textPrimary,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              SizedBox(width: 6.w),
              Icon(
                isRtl
                    ? Icons.arrow_back_ios_new_rounded
                    : Icons.arrow_forward_ios_rounded,
                color: violetInk,
                size: 13.r,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Informational progress counter displaying unlocked badges out of total available.
  Widget _buildProgressCounter(BuildContext context, int earned, int total) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final violetInk = isDark
        ? const Color(0xFFA78BFA)
        : const Color(0xFF6D28D9);
    final surface = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final progress = total > 0 ? (earned / total).clamp(0.0, 1.0) : 0.0;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: isMidnight
              ? Colors.white.withValues(alpha: 0.12)
              : tokens.borderSubtle,
          width: 1.0,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(10.r),
            decoration: BoxDecoration(
              color: violetInk.withValues(alpha: isDark ? 0.18 : 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.military_tech_rounded,
              color: violetInk,
              size: 22.r,
            ),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        context.tr(
                          'profile.hall_of_fame_progress',
                          fallback: 'Collection Progress',
                        ),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      context.tr(
                        'profile.badges_progress',
                        fallback: '$earned of $total',
                        args: ['$earned', '$total'],
                      ),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w900,
                        color: violetInk,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8.h),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8.r),
                  child: SizedBox(
                    height: 7.h,
                    width: double.infinity,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0.0, end: progress),
                      duration: reduceMotion
                          ? Duration.zero
                          : VowlMotion.slow,
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) {
                        return LinearProgressIndicator(
                          value: value,
                          backgroundColor: isMidnight
                              ? Colors.black
                              : (isDark
                                    ? AppColors.slate900
                                    : AppColors.slate100),
                          valueColor: AlwaysStoppedAnimation<Color>(violetInk),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BadgeMedallion extends StatelessWidget {
  final BadgeData badge;
  final bool isEarned;
  final bool isDark;
  final double size;
  final double iconSize;

  const _BadgeMedallion({
    required this.badge,
    required this.isEarned,
    required this.isDark,
    required this.size,
    required this.iconSize,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final ink = badge.accessibleInk(isDark: isDark);
    final outerBg = isEarned
        ? ink.withValues(alpha: isDark ? 0.16 : 0.10)
        : (isDark ? AppColors.slate900 : AppColors.slate100);
    final innerBg = isEarned
        ? ink.withValues(alpha: isDark ? 0.24 : 0.16)
        : (isDark ? AppColors.slate800 : AppColors.slate200.withValues(alpha: 0.6));

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: outerBg,
            shape: BoxShape.circle,
            border: Border.all(
              color: isEarned
                  ? ink.withValues(alpha: isDark ? 0.55 : 0.45)
                  : tokens.borderSubtle,
              width: 1.5,
            ),
          ),
          padding: EdgeInsets.all(size * 0.12),
          child: Container(
            decoration: BoxDecoration(
              color: innerBg,
              shape: BoxShape.circle,
              border: Border.all(
                color: isEarned
                    ? ink.withValues(alpha: isDark ? 0.35 : 0.25)
                    : Colors.transparent,
                width: 1.0,
              ),
            ),
            child: Center(
              child: Icon(
                badge.icon,
                size: iconSize,
                color: isEarned ? ink : tokens.textTertiary,
              ),
            ),
          ),
        ),
        if (!isEarned)
          PositionedDirectional(
            bottom: -2,
            end: -2,
            child: Container(
              width: size * 0.34,
              height: size * 0.34,
              decoration: BoxDecoration(
                color: isDark ? AppColors.slate800 : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: tokens.border, width: 1.0),
              ),
              child: Icon(
                Icons.lock_rounded,
                size: size * 0.18,
                color: tokens.textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}
