import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:vowl/core/constants/badge_constants.dart';
import 'package:vowl/core/presentation/widgets/ad_reward_card.dart';
import 'package:vowl/core/presentation/widgets/game_confetti.dart';
import 'package:vowl/core/presentation/widgets/hint_ad_card.dart';
import 'package:vowl/core/presentation/widgets/hint_purchase_dialog.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/presentation/widgets/modern_game_dialog.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/features/auth/domain/constants/user_game_constants.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/economy_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/progression_bloc.dart';

class _LocalPalette {
  _LocalPalette._();
  static const Color color1d4ed8 = Color(0xFF1D4ED8);
}

/// Screen displaying adventure level milestones, progression tiers, and rewards.
class AdventureLevelScreen extends StatefulWidget {
  /// Creates an [AdventureLevelScreen].
  const AdventureLevelScreen({super.key});

  @override
  State<AdventureLevelScreen> createState() => _AdventureLevelScreenState();
}

class _AdventureLevelScreenState extends State<AdventureLevelScreen> {
  static const int _starterPackHints = 5;
  static const int _starterPackCost = 750;
  static const int _bestPackHints = 10;
  static const int _bestPackCost = 1000;

  int _pendingHintAmount = 0;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final bgColor = Theme.of(context).scaffoldBackgroundColor;
    final pillSurface = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);

    return Scaffold(
      backgroundColor: bgColor,
      body: MultiBlocListener(
        listeners: [
          BlocListener<ProgressionBloc, ProgressionState>(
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
          ),
          BlocListener<EconomyBloc, EconomyState>(
            listenWhen: (previous, current) =>
                current.lastPurchaseType == 'hint' &&
                !current.isLoading &&
                (previous.isLoading ||
                    previous.lastPurchaseSuccess != current.lastPurchaseSuccess ||
                    previous.message != current.message),
            listener: (context, state) {
              if (state.lastPurchaseSuccess == true && _pendingHintAmount > 0) {
                final boughtAmount = _pendingHintAmount;
                _pendingHintAmount = 0;
                HintPurchaseDialog.showSuccessSnackbar(context, boughtAmount);
              } else if (state.lastPurchaseSuccess == false &&
                  state.message != null) {
                _pendingHintAmount = 0;
                CustomSnackBar.show(
                  context: context,
                  message: context.tr(
                    state.message!,
                    fallback: 'Could not complete hint purchase.',
                  ),
                  type: CustomSnackBarType.error,
                );
              }
            },
          ),
        ],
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
                  child: RefreshIndicator(
                    color: AppColors.indigo500,
                    onRefresh: () async {
                      context.read<AuthBloc>().add(const AuthRefreshUser());
                      await Future<void>.delayed(
                        const Duration(milliseconds: 350),
                      );
                    },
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
                          title: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10.w,
                              vertical: 6.h,
                            ),
                            decoration: BoxDecoration(
                              color: pillSurface,
                              borderRadius: BorderRadius.circular(20.r),
                              border: Border.all(
                                color: isMidnight
                                    ? Colors.white.withValues(alpha: 0.12)
                                    : tokens.borderSubtle,
                              ),
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 32.r,
                                  height: 32.r,
                                  child: IconButton(
                                    padding: EdgeInsets.zero,
                                    iconSize: 18.r,
                                    color: tokens.textPrimary,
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
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 14.sp,
                                      fontWeight: FontWeight.w800,
                                      color: tokens.textPrimary,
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
                                    color: AppColors.goldSolid.withValues(
                                      alpha: 0.14,
                                    ),
                                    borderRadius: BorderRadius.circular(12.r),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      VowlCoinIcon(size: 15.r),
                                      SizedBox(width: 4.w),
                                      Text(
                                        NumberFormat.decimalPattern().format(
                                          user.coins,
                                        ),
                                        style: TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 12.sp,
                                          fontWeight: FontWeight.w800,
                                          color: isDark
                                              ? AppColors.goldLight
                                              : AppColors.goldInk,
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
                            padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 0),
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
                              vertical: 20.h,
                            ),
                            child: _buildXPProgressDetails(context, user),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: _buildLevelPerks(context, user),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(20.w, 28.h, 20.w, 0),
                            child: _buildMilestones(context, user),
                          ),
                        ),
                        if (!user.isPremium)
                          SliverToBoxAdapter(
                            child: _buildHintStore(context, user),
                          ),
                        SliverToBoxAdapter(
                          child: !user.isPremium
                              ? Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    20.w,
                                    24.h,
                                    20.w,
                                    48.h,
                                  ),
                                  child: const AdRewardCard(
                                    margin: EdgeInsets.zero,
                                  ),
                                )
                              : SizedBox(height: 40.h),
                        ),
                      ],
                    ),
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
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final cardSurface = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final trackBg = isMidnight
        ? Colors.black
        : (isDark ? AppColors.slate900 : AppColors.slate100);
    final color = AppColors.goldSolid;
    final iconColor = isDark ? AppColors.goldLight : AppColors.goldSolid;
    final rankTagColor = isDark ? AppColors.goldLight : AppColors.goldInk;

    return Container(
      padding: EdgeInsets.all(AppSpacing.cardSpacious),
      decoration: BoxDecoration(
        color: cardSurface,
        borderRadius: BorderRadius.circular(28.r),
        border: Border.all(
          color: isMidnight
              ? Colors.white.withValues(alpha: 0.12)
              : tokens.borderSubtle,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(16.r),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: isDark ? 0.16 : 0.12),
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(color: color.withValues(alpha: 0.25)),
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
                      'GLOBAL RANK',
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
                      'Level $level',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 26.sp,
                        fontWeight: FontWeight.w900,
                        color: tokens.textPrimary,
                        height: 1.1,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'MASTER EXPLORER',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w700,
                              color: tokens.textSecondary,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        SizedBox(width: 6.w),
                        Icon(
                          Icons.trending_up_rounded,
                          size: 12.r,
                          color: iconColor,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 20.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(6.r),
            child: Container(
              height: 10.h,
              width: double.infinity,
              color: trackBg,
              alignment: AlignmentDirectional.centerStart,
              child: FractionallySizedBox(
                widthFactor: progress,
                child: Container(
                  height: 10.h,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.goldSolid, AppColors.goldLight],
                    ),
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildXPProgressDetails(BuildContext context, UserEntity user) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final cardSurface = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final xpPerLevel = UserGameConstants.kXpPerLevel;
    final xpInCurrentLevel = xpPerLevel > 0 ? user.totalExp % xpPerLevel : 0;
    final xpNeeded = (xpPerLevel - xpInCurrentLevel).clamp(0, xpPerLevel);
    final nextLevel = user.level + 1;

    return Container(
      padding: EdgeInsets.all(20.r),
      decoration: BoxDecoration(
        color: cardSurface,
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(
          color: isMidnight
              ? Colors.white.withValues(alpha: 0.12)
              : tokens.borderSubtle,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(12.r),
            decoration: BoxDecoration(
              color: AppColors.blue500.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.bolt_rounded,
              color: isDark ? const Color(0xFF60A5FA) : AppColors.blue500,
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
                    color: tokens.textPrimary,
                  ),
                ),
                Text(
                  '$xpNeeded XP more to ascend',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: tokens.textSecondary,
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
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final cardSurface = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final insetSurface = isMidnight ? Colors.black : tokens.surfaceVariant;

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
              color: tokens.textSecondary,
              letterSpacing: 1.5,
            ),
          ),
        ),
        SizedBox(height: 14.h),
        SizedBox(
          height: 158.h < 148 ? 148 : 158.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 20.w),
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            itemCount: perks.length,
            separatorBuilder: (context, index) => SizedBox(width: 14.w),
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

              return Container(
                width: 232.w,
                padding: EdgeInsets.all(14.r),
                decoration: BoxDecoration(
                  color: cardSurface,
                  borderRadius: BorderRadius.circular(24.r),
                  border: Border.all(
                    color: isMidnight
                        ? Colors.white.withValues(alpha: 0.12)
                        : tokens.borderSubtle,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(10.r),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.12),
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
                            horizontal: 9.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: isActive
                                ? AppColors.emerald500.withValues(alpha: 0.12)
                                : insetSurface,
                            borderRadius: BorderRadius.circular(10.r),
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
                                  : tokens.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            perk['title'] as String,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 15.5.sp,
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ),
                        SizedBox(height: 2.h),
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
                              color: tokens.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMilestones(BuildContext context, UserEntity user) {
    final tokens = context.tokens;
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
            color: tokens.textSecondary,
            letterSpacing: 1.5,
          ),
        ),
        SizedBox(height: 14.h),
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
              context: context,
              title: context.tr(badge.nameKey, fallback: badge.fallbackTitle),
              description: context.tr(
                'adventure.reach_level',
                fallback: 'Reach Level',
                args: ['$milestoneLevel'],
              ),
              icon: badge.icon,
              badgeInk: badge.accessibleInk(isDark: isDark),
              isReached: isReached,
              isClaimed: isClaimed,
              level: milestoneLevel,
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

  Widget _buildMilestoneItem({
    required BuildContext context,
    required String title,
    required String description,
    required IconData icon,
    required Color badgeInk,
    required bool isReached,
    required bool isClaimed,
    required int level,
  }) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final cardSurface = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final insetSurface = isMidnight ? Colors.black : tokens.surfaceVariant;
    final rewardCoins = NumberFormat.decimalPattern().format(level * 25);

    final rowContent = Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: cardSurface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: (isReached && !isClaimed)
              ? AppColors.indigo500
              : (isMidnight
                    ? Colors.white.withValues(alpha: 0.12)
                    : tokens.borderSubtle),
          width: (isReached && !isClaimed) ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(10.r),
            decoration: BoxDecoration(
              color: isReached
                  ? badgeInk.withValues(alpha: isDark ? 0.18 : 0.12)
                  : insetSurface,
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Icon(
              icon,
              color: isReached ? badgeInk : tokens.textTertiary,
              size: 22.r,
            ),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 15.5.sp,
                    fontWeight: FontWeight.w800,
                    color: isReached ? tokens.textPrimary : tokens.textSecondary,
                  ),
                ),
                SizedBox(height: 2.h),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        isClaimed ? 'Reward Claimed' : description,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w500,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                    if (!isClaimed) ...[
                      SizedBox(width: 8.w),
                      Text(
                        '+$rewardCoins Coins',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? AppColors.goldLight
                              : AppColors.goldInk,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          SizedBox(width: 10.w),
          if (isClaimed)
            Icon(
              Icons.check_circle_rounded,
              color: isDark ? AppColors.emerald400 : AppColors.emerald600,
              size: 24.r,
            )
          else if (isReached)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 7.h),
              decoration: BoxDecoration(
                color: AppColors.indigo600,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Text(
                'CLAIM',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 0.8,
                ),
              ),
            )
          else
            Icon(
              Icons.lock_outline_rounded,
              color: tokens.textTertiary,
              size: 20.r,
            ),
        ],
      ),
    );

    if (isReached && !isClaimed) {
      return ScaleButton(
        onTap: () {
          if (di.sl.isRegistered<HapticService>()) {
            di.sl<HapticService>().selection();
          }
          context.read<ProgressionBloc>().add(
            ProgressionClaimLevelMilestoneRequested(level, level * 25),
          );
        },
        child: rowContent,
      );
    }
    return rowContent;
  }

  Widget _buildHintStore(BuildContext context, UserEntity user) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final cardSurface = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final insetSurface = isMidnight ? Colors.black : tokens.surfaceVariant;
    final goldInk = isDark ? AppColors.goldLight : AppColors.goldInk;
    final emeraldInk = isDark
        ? AppColors.emerald400
        : const Color(0xFF047857);

    final packs = [
      (
        title: context.tr(
          'economy.hints_amount',
          fallback: '5 Hints',
          args: ['$_starterPackHints'],
        ),
        subtitle: context.tr(
          'adventure.hint_pack_per_unit',
          fallback: 'Starter Pack · 150 Coins / hint',
        ),
        cost: _starterPackCost,
        amount: _starterPackHints,
        icon: Icons.lightbulb_rounded,
        isBest: false,
      ),
      (
        title: context.tr(
          'economy.hints_amount',
          fallback: '10 Hints',
          args: ['$_bestPackHints'],
        ),
        subtitle: context.tr(
          'adventure.hint_pack_save',
          fallback: 'Save 33% · 100 Coins / hint',
        ),
        cost: _bestPackCost,
        amount: _bestPackHints,
        icon: Icons.auto_awesome_rounded,
        isBest: true,
      ),
    ];

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 32.h),
          // Section Header + Live Hints Owned Pill
          Row(
            children: [
              Expanded(
                child: Text(
                  'HINT SHOP',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w900,
                    color: tokens.textSecondary,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: cardSurface,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: tokens.borderSubtle),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lightbulb_rounded, size: 14.r, color: goldInk),
                    SizedBox(width: 4.w),
                    Text(
                      '${user.hintCount} owned',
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
          SizedBox(height: 14.h),

          // Full-Width Watch Ad Quick Hint Card
          const HintAdCard(
            margin: EdgeInsets.zero,
            title: 'Quick Hint',
            subtitle: 'Watch Ad for +1 Free Hint',
          ),
          SizedBox(height: 14.h),

          // Full-Width Hint Packs (zero truncation / zero ellipsis)
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              color: cardSurface,
              borderRadius: BorderRadius.circular(24.r),
              border: Border.all(
                color: isMidnight
                    ? Colors.white.withValues(alpha: 0.12)
                    : tokens.borderSubtle,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr(
                    'economy.hint_packs_label',
                    fallback: 'COIN PACKS',
                  ),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w900,
                    color: tokens.textSecondary,
                    letterSpacing: 1.2,
                  ),
                ),
                SizedBox(height: 12.h),
                ...packs.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final pack = entry.value;
                  final canAfford = user.coins >= pack.cost;

                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: idx == packs.length - 1 ? 0 : 10.h,
                    ),
                    child: ScaleButton(
                      onTap: () => _purchaseHint(
                        context,
                        user,
                        pack.cost,
                        pack.amount,
                      ),
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(14.r),
                        decoration: BoxDecoration(
                          color: canAfford
                              ? (isMidnight
                                    ? Colors.black
                                    : (isDark
                                          ? AppColors.slate900
                                          : const Color(0xFFFEFCE8)))
                              : insetSurface,
                          borderRadius: BorderRadius.circular(18.r),
                          border: Border.all(
                            color: canAfford
                                ? AppColors.goldSolid.withValues(
                                    alpha: isDark ? 0.45 : 0.40,
                                  )
                                : tokens.borderSubtle,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 42.r,
                              height: 42.r,
                              decoration: BoxDecoration(
                                color: canAfford
                                    ? AppColors.goldSolid.withValues(
                                        alpha: isDark ? 0.20 : 0.14,
                                      )
                                    : tokens.borderSubtle.withValues(
                                        alpha: 0.3,
                                      ),
                                borderRadius: BorderRadius.circular(13.r),
                              ),
                              child: Icon(
                                pack.icon,
                                size: 20.r,
                                color: canAfford
                                    ? goldInk
                                    : tokens.textTertiary,
                              ),
                            ),
                            SizedBox(width: 12.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Wrap(
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 8.w,
                                    runSpacing: 4.h,
                                    children: [
                                      Text(
                                        pack.title,
                                        style: TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 15.sp,
                                          fontWeight: FontWeight.w900,
                                          color: tokens.textPrimary,
                                        ),
                                      ),
                                      if (pack.isBest)
                                        Container(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 7.w,
                                            vertical: 2.h,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.emerald600,
                                            borderRadius: BorderRadius.circular(
                                              6.r,
                                            ),
                                          ),
                                          child: Text(
                                            'BEST VALUE',
                                            style: TextStyle(
                                              fontFamily: 'Outfit',
                                              fontSize: 9.sp,
                                              fontWeight: FontWeight.w900,
                                              color: Colors.white,
                                              letterSpacing: 0.4,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  SizedBox(height: 3.h),
                                  Text(
                                    pack.subtitle,
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 11.5.sp,
                                      fontWeight: FontWeight.w600,
                                      color: pack.isBest
                                          ? emeraldInk
                                          : tokens.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: 10.w),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 11.w,
                                vertical: 8.h,
                              ),
                              decoration: BoxDecoration(
                                color: canAfford
                                    ? AppColors.goldSolid
                                    : tokens.surface,
                                borderRadius: BorderRadius.circular(12.r),
                                border: canAfford
                                    ? null
                                    : Border.all(color: tokens.borderSubtle),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  VowlCoinIcon(
                                    size: 14.r,
                                    color: canAfford
                                        ? Colors.white
                                        : tokens.textTertiary,
                                  ),
                                  SizedBox(width: 4.w),
                                  Text(
                                    NumberFormat.decimalPattern().format(
                                      pack.cost,
                                    ),
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 12.5.sp,
                                      fontWeight: FontWeight.w900,
                                      color: canAfford
                                          ? Colors.white
                                          : tokens.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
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
      titleBuilder: (amount) => context.tr(
        'economy.unlock_hints_plural',
        fallback: 'Unlock $amount Hints',
        args: ['$amount'],
      ),
      bodyBuilder: (cost, amount) => context.tr(
        'economy.purchase_confirm_body',
        fallback:
            'This will deduct ${NumberFormat.decimalPattern().format(cost)} coins from your balance.',
        args: [NumberFormat.decimalPattern().format(cost)],
      ),
      onConfirm: () {
        _pendingHintAmount = amount;
        context.read<EconomyBloc>().add(
          EconomyPurchaseHintRequested(cost, hintAmount: amount),
        );
        if (di.sl.isRegistered<HapticService>()) {
          di.sl<HapticService>().heavy();
        }
      },
    );
  }
}
