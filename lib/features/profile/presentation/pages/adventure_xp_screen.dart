import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/ad_reward_card.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/progression_bloc.dart';
import 'package:vowl/features/profile/presentation/widgets/adventure_daily_xp_chart.dart';
import 'package:vowl/features/profile/presentation/widgets/adventure_mastery_grid.dart';
import 'package:vowl/features/profile/presentation/widgets/adventure_recent_activities.dart';
import 'package:vowl/features/profile/presentation/widgets/adventure_store_section.dart';
import 'package:vowl/features/profile/presentation/widgets/adventure_total_xp_card.dart';

/// Screen presenting experience points breakdown, daily charts, and mastery grid.
class AdventureXPScreen extends StatelessWidget {
  /// Creates an [AdventureXPScreen].
  const AdventureXPScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final pillSurface = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);

    return BlocListener<ProgressionBloc, ProgressionState>(
      listenWhen: (previous, current) =>
          current.message != null && current.message != previous.message,
      listener: (context, state) {
        if (state.message != null) {
          final rawMessage = state.message!;
          final lowerMsg = rawMessage.toLowerCase();
          final isCoinError =
              lowerMsg.contains('not enough') ||
              lowerMsg.contains('insufficient') ||
              lowerMsg.contains('lacking');
          final isMaxShieldsError =
              lowerMsg.contains('max-streak-shields') ||
              lowerMsg.contains('max shields');
          final isError =
              state.lastPurchaseSuccess == false ||
              isCoinError ||
              isMaxShieldsError ||
              lowerMsg.contains('failed');

          String displayMessage;
          if (isCoinError) {
            displayMessage = context.tr(
              'adventure.insufficient_coins',
              fallback: 'Insufficient Vowl Coins!',
            );
          } else if (isMaxShieldsError) {
            displayMessage = context.tr(
              'streak.max_shields_reached',
              fallback: 'You already hold the maximum Streak Shields!',
            );
          } else if (rawMessage.startsWith('Exception: ') ||
              rawMessage.startsWith('ServerFailure: ') ||
              isError) {
            if (rawMessage.startsWith('Exception: ') ||
                rawMessage.startsWith('ServerFailure: ')) {
              if (di.sl.isRegistered<AppLogger>()) {
                di.sl<AppLogger>().error(
                  'Unhandled ProgressionBloc message shown as generic error',
                  error: rawMessage,
                );
              }
            }
            displayMessage = context.tr(
              'adventure.generic_error',
              fallback: 'Something went wrong. Please try again.',
            );
          } else {
            displayMessage = rawMessage;
          }

          if (di.sl.isRegistered<HapticService>()) {
            di.sl<HapticService>().light();
          }

          CustomSnackBar.show(
            context: context,
            message: displayMessage,
            type: isError
                ? CustomSnackBarType.error
                : CustomSnackBarType.success,
          );

          context.read<ProgressionBloc>().add(
            const ProgressionClearMessageRequested(),
          );
        }
      },
      child: Builder(
        builder: (context) {
          final bgColor = Theme.of(context).scaffoldBackgroundColor;
          return Scaffold(
            backgroundColor: bgColor,
            body: BlocBuilder<AuthBloc, AuthState>(
              builder: (context, state) {
                final user = state.user;
                if (user == null) return const SizedBox.shrink();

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
                            // ── App Bar ──────────────────────────────────
                            SliverAppBar(
                              pinned: true,
                              floating: true,
                              snap: true,
                              automaticallyImplyLeading: false,
                              backgroundColor: Colors.transparent,
                              surfaceTintColor: Colors.transparent,
                              elevation: 0,
                              toolbarHeight: 64.h,
                              titleSpacing: 16.r,
                              centerTitle: false,
                              title: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10.r,
                                  vertical: 6.r,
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
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Semantics(
                                      label: context.tr(
                                        'adventure.back_label',
                                        fallback: 'Go back',
                                      ),
                                      child: SizedBox(
                                        width: 32.r,
                                        height: 32.r,
                                        child: IconButton(
                                          padding: EdgeInsets.zero,
                                          iconSize: 18.r,
                                          color: tokens.textPrimary,
                                          onPressed: () => context.canPop()
                                              ? context.pop()
                                              : context.go(
                                                  AppRouter.profileRoute,
                                                ),
                                          icon: const Icon(
                                            Icons.arrow_back_ios_new_rounded,
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: 6.r),
                                    Flexible(
                                      child: Text(
                                        context.tr(
                                          'adventure.screen_title',
                                          fallback: 'Adventure XP',
                                        ),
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
                                  ],
                                ),
                              ),
                            ),

                            // ── Body Content ────────────────────────────
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  20.w,
                                  20.h,
                                  20.w,
                                  0,
                                ),
                                child: AdventureTotalXpCard(user: user),
                              ),
                            ),
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 22.h),
                                child: AdventureDailyXpChart(
                                  history: user.dailyXpHistory,
                                ),
                              ),
                            ),
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 20.w),
                                child: AdventureMasteryGrid(user: user),
                              ),
                            ),
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 22.h),
                                child: AdventureStoreSection(user: user),
                              ),
                            ),
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  20.w,
                                  0,
                                  20.w,
                                  user.isPremium ? 40.h : 0,
                                ),
                                child: AdventureRecentActivities(user: user),
                              ),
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
                                  child: const AdRewardCard(
                                    margin: EdgeInsets.zero,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}
