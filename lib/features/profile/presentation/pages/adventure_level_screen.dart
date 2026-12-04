import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/constants/badge_constants.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/presentation/widgets/glass_tile.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/presentation/widgets/ad_reward_card.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/progression_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/core/presentation/widgets/hint_ad_card.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/presentation/widgets/hint_purchase_dialog.dart';
import 'package:vowl/core/presentation/widgets/game_confetti.dart';
import 'package:vowl/core/presentation/widgets/modern_game_dialog.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/vowl_motion.dart';

class _LocalPalette {
  _LocalPalette._();
  static const Color color1d4ed8 = Color(0xFF1D4ED8);
}

/// Screen displaying adventure level milestones, progression tiers, and rewards.
class AdventureLevelScreen extends StatelessWidget {
  /// Creates an [AdventureLevelScreen].
  const AdventureLevelScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        (Theme.of(context).brightness == Brightness.dark &&
        Theme.of(context).scaffoldBackgroundColor == Colors.black);
    final bgColor = isMidnight
        ? Colors.black
        : (isDark ? AppColors.slate900 : AppColors.white);

    return Scaffold(
      backgroundColor: bgColor,
      body: BlocListener<ProgressionBloc, ProgressionState>(
        listenWhen: (previous, current) =>
            previous.message != current.message && current.message != null,
        listener: (context, state) {
          final msg = state.message ?? '';
          if (msg.startsWith('progression.milestone_claimed')) {
            final parts = msg.split(':');
            final rewardAmount = parts.length > 1 ? parts[1] : '';

            if (di.sl.isRegistered<HapticService>()) {
              di.sl<HapticService>().success();
            }
            if (di.sl.isRegistered<SoundService>()) {
              di.sl<SoundService>().playLevelComplete();
            }

            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (dialogCtx) => Stack(
                children: [
                  ModernGameDialog(
                    title: context.tr(
                      'adventure.milestone_unlocked',
                      fallback: 'MILESTONE UNLOCKED!',
                    ),
                    description: context.tr(
                      'adventure.milestone_reward_desc',
                      args: [rewardAmount],
                      fallback:
                          'You claimed $rewardAmount Coins for your epic journey!',
                    ),
                    buttonText: context.tr(
                      'common.awesome',
                      fallback: 'AWESOME',
                    ),
                    isSuccess: true,
                    onButtonPressed: () {
                      Navigator.of(dialogCtx).pop();
                    },
                  ),
                  const Positioned.fill(
                    child: IgnorePointer(
                      child: RepaintBoundary(
                        child: GameConfetti(shouldPop: false),
                      ),
                    ),
                  ),
                ],
              ),
            );
            context.read<ProgressionBloc>().add(
              const ProgressionClearMessageRequested(),
            );
          } else if (msg.isNotEmpty && !msg.startsWith('progression.')) {
            CustomSnackBar.show(
              context: context,
              message: context.tr(
                'adventure.${msg.replaceAll('-', '_')}',
                fallback: msg.replaceAll('-', ' ').toUpperCase(),
              ),
              type: CustomSnackBarType.error,
            );
            context.read<ProgressionBloc>().add(
              const ProgressionClearMessageRequested(),
            );
          }
        },
        child: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            final user = state.user;
            if (user == null) return const SizedBox.shrink();

            final currentLevel = user.level;
            final xpPerLevel = UserGameConstants.kXpPerLevel;
            final xpInCurrentLevel = xpPerLevel > 0
                ? (user.totalExp % xpPerLevel)
                : 0;
            final progress = xpPerLevel > 0
                ? (xpInCurrentLevel / xpPerLevel).clamp(0.0, 1.0)
                : 0.0;

            return Stack(
              children: [
                const MeshGradientBackground(),
                SafeArea(
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    slivers: [
                      // ── SliverAppBar ──
                      SliverAppBar(
                        pinned: true,
                        floating: true,
                        snap: true,
                        automaticallyImplyLeading: false,
                        backgroundColor: Colors.transparent,
                        surfaceTintColor: Colors.transparent,
                        elevation: 0,
                        toolbarHeight: 64.h,
                        titleSpacing: 16.w,
                        centerTitle: false,
                        title: GlassTile(
                          blur: 0,
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 6.h,
                          ),
                          borderRadius: BorderRadius.circular(20.r),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 32.r,
                                height: 32.r,
                                child: IconButton(
                                  padding: EdgeInsets.zero,
                                  iconSize: 18.r,
                                  onPressed: () => context.canPop()
                                      ? context.pop()
                                      : context.go(AppRouter.profileRoute),
                                  icon: const Icon(
                                    Icons.arrow_back_ios_new_rounded,
                                  ),
                                ),
                              ),
                              SizedBox(width: 6.w),
                              Expanded(
                                child: Text(
                                  'Adventure Level',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.w800,
                                    color: isDark
                                        ? Colors.white
                                        : AppColors.slate900,
                                  ),
                                ),
                              ),
                              SizedBox(width: 6.w),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10.w,
                                  vertical: 4.h,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF10B981,
                                  ).withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      LucideIcons.coins,
                                      color: isDark
                                          ? AppColors.emerald400
                                          : AppColors.emerald600,
                                      size: 14.r,
                                    ),
                                    SizedBox(width: 4.w),
                                    Text(
                                      '${user.coins}',
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 12.sp,
                                        fontWeight: FontWeight.w800,
                                        color: isDark
                                            ? AppColors.emerald400
                                            : const Color(0xFF047857),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // ── Body Content ──
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 0),
                          child: _buildMainLevelCard(
                            context,
                            currentLevel,
                            progress,
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 20.w,
                            vertical: 24.h,
                          ),
                          child: _buildXPProgressDetails(context, user),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: _buildLevelPerks(context, user),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(20.w, 32.h, 20.w, 0),
                          child: _buildMilestones(context, user),
                        ),
                      ),
                      if (!user.isPremium)
                        SliverToBoxAdapter(
                          child: _buildHintStore(context, user),
                        ),
                      if (!user.isPremium)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              20.w,
                              24.h,
                              20.w,
                              48.h,
                            ),
                            child: const AdRewardCard(margin: EdgeInsets.zero),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildMainLevelCard(BuildContext context, int level, double progress) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = AppColors.goldSolid;
    final iconColor = isDark ? AppColors.goldLight : AppColors.goldSolid;
    final rankTagColor = isDark ? AppColors.goldLight : AppColors.goldInk;

    return GlassTile(
      blur: 0,
      padding: EdgeInsets.all(AppSpacing.cardSpacious),
      borderRadius: BorderRadius.circular(32.r),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(16.r),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      color.withValues(alpha: 0.2),
                      color.withValues(alpha: 0.05),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(color: color.withValues(alpha: 0.2)),
                ),
                child: Icon(
                  Icons.emoji_events_rounded,
                  color: iconColor,
                  size: 32.r,
                ),
              ),
              SizedBox(width: 18.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "GLOBAL RANK",
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w900,
                        color: rankTagColor,
                        letterSpacing: 2,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      "Level $level",
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 26.sp,
                        fontWeight: FontWeight.w900,
                        color: isDark ? Colors.white : AppColors.slate900,
                        height: 1.1,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            "MASTER EXPLORER",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? AppColors.slate400
                                  : AppColors.slate600,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          Icons.trending_up_rounded,
                          size: 10.r,
                          color: iconColor.withValues(alpha: 0.8),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 24.h),
          Stack(
            children: [
              Container(
                height: 10.h,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white10
                      : Colors.black.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(5.r),
                ),
              ),
              FractionallySizedBox(
                widthFactor: progress,
                child: Container(
                  height: 10.h,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.goldSolid, AppColors.goldLight],
                    ),
                    borderRadius: BorderRadius.circular(5.r),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.goldSolid.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildXPProgressDetails(BuildContext context, UserEntity user) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final xpPerLevel = UserGameConstants.kXpPerLevel;
    final xpInCurrentLevel = xpPerLevel > 0 ? user.totalExp % xpPerLevel : 0;
    final xpNeeded = (xpPerLevel - xpInCurrentLevel).clamp(0, xpPerLevel);
    final nextLevel = user.level + 1;

    return GlassTile(
      blur: 0,
      padding: EdgeInsets.all(20.r),
      borderRadius: BorderRadius.circular(24.r),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(12.r),
            decoration: BoxDecoration(
              color: AppColors.blue500.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.bolt_rounded,
              color: AppColors.blue500,
              size: 24.r,
            ),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'NEXT MILESTONE',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w900,
                    color: isDark
                        ? const Color(0xFF60A5FA)
                        : _LocalPalette.color1d4ed8,
                    letterSpacing: 1.5,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  'Level $nextLevel',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : AppColors.slate900,
                  ),
                ),
                Text(
                  '$xpNeeded XP more to ascend',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.slate400 : AppColors.slate600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLevelPerks(BuildContext context, UserEntity user) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final perks = [
      {
        'title': context.tr(
          'adventure.perk_streak_protection_title',
          fallback: 'Streak Protection',
        ),
        'desc': context.tr(
          'adventure.perk_streak_protection_desc',
          fallback: 'No reset on missed days',
        ),
        'level': 50,
        'icon': Icons.security_rounded,
        'color': AppColors.emerald500,
        'active': user.level >= 50,
      },
      {
        'title': context.tr(
          'adventure.perk_coin_multiplier_title',
          fallback: '2x Coin Multiplier',
        ),
        'desc': context.tr(
          'adventure.perk_coin_multiplier_desc',
          fallback: 'Double rewards per quest',
        ),
        'level': 100,
        'icon': Icons.stars_rounded,
        'color': AppColors.goldSolid,
        'active': user.level >= 100,
      },
      {
        'title': context.tr(
          'adventure.perk_avatar_aura_title',
          fallback: 'Avatar Aura',
        ),
        'desc': context.tr(
          'adventure.perk_avatar_aura_desc',
          fallback: 'Holographic status glow',
        ),
        'level': 200,
        'icon': Icons.auto_awesome_rounded,
        'color': AppColors.violet500,
        'active': user.level >= 200,
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          child: Text(
            context.tr(
              'adventure.level_mastery_perks_header',
              fallback: 'LEVEL MASTERY PERKS',
            ),
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.sp,
              fontWeight: FontWeight.w900,
              color: isDark ? AppColors.slate400 : AppColors.slate600,
              letterSpacing: 1.5,
            ),
          ),
        ),
        SizedBox(height: 16.h),
        SizedBox(
          height: 156.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 20.w),
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            itemCount: perks.length,
            separatorBuilder: (context, index) => SizedBox(width: 16.w),
            itemBuilder: (context, index) {
              final perk = perks[index];
              final isActive = perk['active'] as bool;
              final color = perk['color'] as Color;
              final perkIconColor = (!isDark && color == AppColors.goldSolid)
                  ? AppColors.goldSolid
                  : ((!isDark && color == AppColors.emerald500)
                        ? AppColors.emerald600
                        : (isDark && color == AppColors.goldSolid
                              ? AppColors.goldLight
                              : color));

              return GlassTile(
                blur: 0,
                width: 240.w,
                padding: EdgeInsets.all(14.r),
                borderRadius: BorderRadius.circular(32.r),
                child: SingleChildScrollView(
                  physics: const NeverScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(10.r),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              perk['icon'] as IconData,
                              color: perkIconColor,
                              size: 20.r,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 4.h,
                            ),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? AppColors.emerald500.withValues(alpha: 0.1)
                                  : Colors.grey.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8.r),
                            ),
                            child: Text(
                              isActive
                                  ? context.tr(
                                      'adventure.perk_status_active',
                                      fallback: 'ACTIVE',
                                    )
                                  : context.tr(
                                      'adventure.perk_status_locked',
                                      fallback: 'LOCKED',
                                    ),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w900,
                                color: isActive
                                    ? (isDark
                                          ? AppColors.emerald400
                                          : const Color(0xFF047857))
                                    : (isDark
                                          ? AppColors.slate400
                                          : AppColors.slate600),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 12.h),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          perk['title'] as String,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w800,
                            color: isDark ? Colors.white : AppColors.slate900,
                          ),
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          isActive
                              ? perk['desc'] as String
                              : context.tr(
                                  'adventure.perk_unlocks_at_level',
                                  fallback: 'Unlocks at Lvl',
                                  args: ['${perk['level']}'],
                                ),
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w500,
                            color: isDark
                                ? AppColors.slate400
                                : AppColors.slate600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMilestones(BuildContext context, UserEntity user) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final badges = BadgeConstants.badges;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr(
            'adventure.upcoming_milestones_header',
            fallback: 'UPCOMING MILESTONES',
          ),
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 12.sp,
            fontWeight: FontWeight.w900,
            color: isDark ? AppColors.slate400 : AppColors.slate600,
            letterSpacing: 1.5,
          ),
        ),
        SizedBox(height: 16.h),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: badges.length,
          separatorBuilder: (context, index) => SizedBox(height: 12.h),
          itemBuilder: (context, index) {
            final badge = badges[index];
            final milestoneLevel = badge.minLevel ?? 0;
            final bool isReached = user.level >= milestoneLevel;
            final bool isClaimed = user.claimedLevelMilestones.contains(
              milestoneLevel,
            );

            final item = _buildMilestoneItem(
              context,
              context.tr(badge.nameKey),
              context.tr(
                'adventure.reach_level',
                fallback: 'Reach Level',
                args: ['$milestoneLevel'],
              ),
              badge.icon,
              badge.color,
              isReached,
              isClaimed,
              milestoneLevel,
            );
            if (VowlMotion.shouldReduceMotion(context)) {
              return item;
            }
            return item
                .animate()
                .fadeIn(delay: (index * 50).ms)
                .slideX(begin: 0.05);
          },
        ),
      ],
    );
  }

  Widget _buildMilestoneItem(
    BuildContext context,
    String title,
    String description,
    IconData icon,
    Color color,
    bool isReached,
    bool isClaimed,
    int level,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: (isReached && !isClaimed)
          ? () {
              context.read<ProgressionBloc>().add(
                ProgressionClaimLevelMilestoneRequested(
                  level,
                  level * 25, // Dynamic reward based on level
                ),
              );
            }
          : null,
      child: GlassTile(
        blur: 0,
        padding: EdgeInsets.all(16.r),
        borderRadius: BorderRadius.circular(20.r),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(10.r),
              decoration: BoxDecoration(
                color: (isReached ? color : Colors.grey).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(
                icon,
                color: isReached
                    ? ((!isDark && color.computeLuminance() > 0.28)
                          ? AppColors.goldSolid
                          : color)
                    : (isDark ? AppColors.slate400 : AppColors.slate500),
                size: 24.r,
              ),
            ),
            SizedBox(width: 16.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? (isReached ? Colors.white : AppColors.slate400)
                          : (isReached ? AppColors.slate800 : AppColors.slate600),
                    ),
                  ),
                  Text(
                    isClaimed ? 'Reward Claimed' : description,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.white60 : AppColors.slate600,
                    ),
                  ),
                ],
              ),
            ),
            if (isClaimed)
              Icon(
                Icons.check_circle_rounded,
                color: isDark ? AppColors.emerald400 : AppColors.emerald600,
                size: 24.r,
              )
            else if (isReached)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.indigo500, _LocalPalette.color1d4ed8],
                  ),
                  borderRadius: BorderRadius.circular(12.r),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.withValues(alpha: 0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Text(
                  'CLAIM',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 1,
                  ),
                ),
              )
            else
              Icon(
                Icons.lock_outline_rounded,
                color: isDark ? AppColors.slate400 : AppColors.slate500,
                size: 20.r,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHintStore(BuildContext context, UserEntity user) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hints = [
      {
        'title': 'Strategic Pack',
        'desc': 'Get 5 Hints',
        'cost': 5000,
        'amount': 5,
        'icon': Icons.lightbulb_outline_rounded,
        'color': AppColors.goldLight,
      },
      {
        'title': 'Grand Master Pack',
        'desc': 'Get 25 Hints',
        'cost': 20000,
        'amount': 25,
        'icon': Icons.auto_awesome_rounded,
        'color': AppColors.goldSolid,
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(20.w, 32.h, 20.w, 0),
          child: Text(
            'HINT SHOP',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 12.sp,
              fontWeight: FontWeight.w900,
              color: isDark ? AppColors.slate400 : AppColors.slate600,
              letterSpacing: 1.5,
            ),
          ),
        ),
        if (!user.isPremium) ...[
          SizedBox(height: 16.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w),
            child: HintAdCard(
              title: 'Quick Hint',
              subtitle: 'Watch ad for +1 Hint',
            ),
          ),
        ],
        SizedBox(height: 16.h),
        SizedBox(
          height: 108.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 20.w),
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            itemCount: hints.length,
            separatorBuilder: (context, index) => SizedBox(width: 12.w),
            itemBuilder: (context, index) {
              final item = hints[index];
              final itemColor = item['color'] as Color;
              return GlassTile(
                blur: 0,
                width: 160.w,
                padding: EdgeInsets.all(12.r),
                borderRadius: BorderRadius.circular(20.r),
                child: InkWell(
                  onTap: () => _purchaseHint(
                    context,
                    user,
                    item['cost'] as int,
                    item['amount'] as int,
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(8.r),
                        decoration: BoxDecoration(
                          color: itemColor.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          item['icon'] as IconData,
                          size: 18.r,
                          color: isDark
                              ? AppColors.goldLight
                              : AppColors.goldSolid,
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: SingleChildScrollView(
                            physics: const NeverScrollableScrollPhysics(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  item['title'] as String,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 13.sp,
                                    fontWeight: FontWeight.w800,
                                    color: isDark
                                        ? Colors.white
                                        : AppColors.slate900,
                                  ),
                                ),
                                Text(
                                  item['desc'] as String,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 10.sp,
                                    fontWeight: FontWeight.w500,
                                    color: isDark
                                        ? Colors.white60
                                        : AppColors.slate600,
                                  ),
                                ),
                                Text(
                                  '${item['cost']} Coins',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 10.sp,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? AppColors.emerald400
                                        : const Color(0xFF047857),
                                  ),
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
            },
          ),
        ),
      ],
    );
  }

  void _purchaseHint(
    BuildContext context,
    UserEntity user,
    int cost,
    int amount,
  ) {
    HintPurchaseDialog.show(
      context: context,
      user: user,
      cost: cost,
      amount: amount,
      titleBuilder: (amount) => amount > 5
          ? context.tr(
              'adventure.hint_pack_grand_master',
              fallback: 'GRAND MASTER PACK',
            )
          : context.tr('adventure.hint_pack_strategic', fallback: 'HINT PACK'),
      bodyBuilder: (cost, amount) => context.tr(
        'adventure.hint_pack_exchange_body',
        fallback: 'Trade coins for premium hint packs.',
        args: ['$cost', '$amount'],
      ),
      onConfirm: () {
        context.read<EconomyBloc>().add(
          EconomyPurchaseHintRequested(cost, hintAmount: amount),
        );
        if (di.sl.isRegistered<HapticService>()) {
          di.sl<HapticService>().heavy();
        }
        HintPurchaseDialog.showSuccessSnackbar(context, amount);
      },
    );
  }
}
