import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/illustration_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/core/presentation/widgets/ad_reward_card.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/navigation_helpers.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/utils/locale_service.dart';

import 'package:vowl/features/home/presentation/widgets/streak_hero.dart';
import 'package:vowl/features/home/presentation/widgets/streak_calendar.dart';
import 'package:vowl/features/home/presentation/widgets/streak_milestones.dart';
import 'package:vowl/features/home/presentation/widgets/streak_boosters_shop.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';

class _LocalPalette {
  _LocalPalette._();
  static const Color color38bdf8 = Color(0xFF38BDF8);
}

/// Streak hub screen tracking continuous learning habits, freezes, and milestone rewards.
class StreakScreen extends StatefulWidget {
  /// Creates a [StreakScreen].
  const StreakScreen({super.key});

  @override
  State<StreakScreen> createState() => _StreakScreenState();
}

class _StreakScreenState extends State<StreakScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        (Theme.of(context).brightness == Brightness.dark &&
        Theme.of(context).scaffoldBackgroundColor == Colors.black);
    final bgColor = isMidnight
        ? Colors.black
        : (isDark ? AppColors.slate900 : AppColors.white);
    final contentColor = Theme.of(context).colorScheme.onSurface;

    return PopScope(
      canPop: NavigationHelpers.canPopInRouterOrTest(context),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          context.go(AppRouter.homeRoute);
        }
      },
      child: Scaffold(
      backgroundColor: bgColor,
      body: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          final user = state.user;
          if (user == null) {
            return const SafeArea(child: HomeShimmerLoading());
          }

          return Stack(
            children: [
              // 1. Immersive Background
              const MeshGradientBackground(showLetters: false),

              // 2. Dynamic Scrollable Body
              CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  // Safe area space matching the floating app bar
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: MediaQuery.of(context).padding.top + 95.h,
                    ),
                  ),

                  // 3. Main Streak Metrics/Contents
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      24.h,
                      AppSpacing.screen,
                      100.h,
                    ),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        RepaintBoundary(child: StreakHero(user: user)),
                        SizedBox(height: 24.h),
                        RepaintBoundary(child: StreakCalendar(user: user)),
                        SizedBox(height: 24.h),
                        RepaintBoundary(child: StreakMilestones(user: user)),
                        SizedBox(height: 24.h),
                        RepaintBoundary(child: StreakBoostersShop(user: user)),
                        if (!user.isPremium) ...[
                          SizedBox(height: 24.h),
                          // Earn More Coins section — contextualizes the ad card
                          // within the streak/booster economy
                          Text(
                            context.tr(
                              'streak.earn_more_coins_title',
                              fallback: 'EARN MORE COINS',
                            ),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 20.sp,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                              color: contentColor,
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            context.tr(
                              'streak.earn_more_coins_subtitle',
                              fallback:
                                  'Fuel your boosters and protect your streak.',
                            ),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w500,
                              color: isDark
                                  ? Colors.white54
                                  : AppColors.slate500,
                            ),
                          ),
                          SizedBox(height: 16.h),
                          const RepaintBoundary(
                            child: AdRewardCard(margin: EdgeInsets.zero),
                          ),
                        ],
                      ]),
                    ),
                  ),
                ],
              ),

              // 4. Floating Glass Island AppBar
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: RepaintBoundary(
                  child: _buildFloatingGlassAppBar(
                    context,
                    isDark,
                    contentColor,
                    user,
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

  Widget _buildFloatingGlassAppBar(
    BuildContext context,
    bool isDark,
    Color contentColor,
    UserEntity user,
  ) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 12.h,
        bottom: 16.h,
        left: AppSpacing.screen,
        right: AppSpacing.screen,
      ),
      decoration: BoxDecoration(
        color:
            (isDark &&
                Theme.of(context).scaffoldBackgroundColor == Colors.black)
            ? Colors.black.withValues(alpha: 0.94)
            : (isDark
                  ? AppColors.slate900.withValues(alpha: 0.92)
                  : Colors.white.withValues(alpha: 0.92)),
        border: Border(
          bottom: BorderSide(
            color: (isDark ? Colors.white : Colors.black).withValues(
              alpha: 0.08,
            ),
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Semantics(
            button: true,
            label: context.tr('common.back', fallback: 'Back'),
            child: ScaleButton(
              onTap: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRouter.homeRoute);
                }
              },
              child: Container(
                constraints: BoxConstraints(minWidth: 48.r, minHeight: 48.r),
                alignment: Alignment.center,
                child: ExcludeSemantics(
                  child: Container(
                    padding: EdgeInsets.all(10.r),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.black.withValues(alpha: 0.03),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: (isDark ? Colors.white : Colors.black)
                            .withValues(alpha: 0.1),
                      ),
                    ),
                    child: Icon(
                      isRtl
                          ? Icons.arrow_forward_ios_rounded
                          : Icons.arrow_back_ios_new_rounded,
                      color: contentColor,
                      size: 20.r,
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Centered Title Pill
          Flexible(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: IllustrationColors.warmOrange.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(24.r),
                border: Border.all(
                  color: IllustrationColors.warmOrange.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.local_fire_department_rounded,
                    color: isDark
                        ? const Color(0xFFFB923C)
                        : const Color(0xFFEA580C),
                    size: 16.r,
                  ),
                  SizedBox(width: 8.w),
                  Flexible(
                    child: Text(
                      context.tr(
                        'streak.daily_streak_title',
                        fallback: 'DAILY STREAK',
                      ),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w900,
                        color: contentColor,
                        letterSpacing: 1.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Streak Freeze Inventory Pill
          _buildStreakFreezeChip(context, user),
        ],
      ),
    );
  }

  Widget _buildStreakFreezeChip(BuildContext context, UserEntity user) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final freezeCount = user.streakFreezes;
    final color = freezeCount > 0
        ? (isDark ? _LocalPalette.color38bdf8 : const Color(0xFF0369A1))
        : (isDark ? AppColors.slate400 : AppColors.slate600);

    return Semantics(
      label: context.tr(
        'streak.freeze_count_label',
        args: [freezeCount.toString()],
        fallback: '$freezeCount streak shields',
      ),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.shield_rounded, color: color, size: 16.r),
              SizedBox(width: 6.w),
              Text(
                'x$freezeCount',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
                maxLines: 1,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
