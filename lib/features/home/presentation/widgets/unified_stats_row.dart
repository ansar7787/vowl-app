import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/illustration_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/leaderboard/presentation/pages/leaderboard_screen.dart';

/// Compact 4-item telemetry shelf on the home screen (The Apex Telemetry Shelf).
///
/// Consolidates high-frequency player metrics into a unified, high-status
/// cockpit cluster with accessible typography (>= 10.5sp):
/// - 🔥 Streak: Current consecutive days of practice. Routes to [AppRouter.streakRoute].
/// - 💰 Coins: Current wallet economy balance. Routes to [AppRouter.questCoinsRoute].
/// - 🦉 Buddy: Active companion mascot avatar and name. Routes to [AppRouter.vowlMascotRoute].
/// - 🌐 Rank: Global leaderboard standing position. Routes to [AppRouter.leaderboardRoute].
class UnifiedStatsRow extends StatelessWidget {
  /// Current authenticated [user] entity. May be null in shimmer mode.
  final UserEntity? user;

  /// Current global leaderboard rank position, or `null`.
  final int? globalRank;

  /// Whether the entire 4-card stats row is in a loading/shimmer state.
  final bool isLoading;

  /// Whether the active buddy tile is currently fetching/refreshing.
  final bool isBuddyLoading;

  /// Whether leaderboard rank calculation is currently in flight.
  final bool isRankLoading;

  /// Creates a [UnifiedStatsRow] for [user] with optional [globalRank].
  const UnifiedStatsRow({
    super.key,
    required UserEntity this.user,
    this.globalRank,
    this.isLoading = false,
    this.isBuddyLoading = false,
    this.isRankLoading = false,
  });

  /// Shimmer placeholder constructor for pre-load and skeleton states.
  const UnifiedStatsRow.shimmer({super.key})
    : user = null,
      globalRank = null,
      isLoading = true,
      isBuddyLoading = true,
      isRankLoading = true;

  @override
  Widget build(BuildContext context) {
    if (isLoading || user == null) {
      return _buildShimmerShelf(context);
    }

    final currentUser = user!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final activeMascotId = VowlAssets.resolveMascotKey(currentUser.vowlMascot);
    final activeBuddyName = VowlAssets.resolveBuddyDisplayName(
      activeMascotId,
      customNickname: currentUser.getBuddyNickname(activeMascotId),
      context: context,
    );
    final ownedBuddiesCount = currentUser.vowlOwnedMascots
        .where(VowlAssets.mascotMap.containsKey)
        .toSet()
        .length;
    final totalBuddiesCount = VowlAssets.mascotMap.length;
    final buddyCollectionText = '$ownedBuddiesCount/$totalBuddiesCount';

    final shelfWidget = RepaintBoundary(
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: isMidnight
              ? AppColors.midnightSurface
              : (isDark ? const Color(0xFF131A29) : Colors.white),
          borderRadius: BorderRadius.circular(22.r),
          border: Border.all(
            color: isMidnight
                ? Colors.white.withValues(alpha: 0.12)
                : (isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : AppColors.slate200),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: _buildTelemetryTile(
                context,
                label: context.tr('home.streak', fallback: 'STREAK'),
                value: '${currentUser.currentStreak}',
                icon: Icons.local_fire_department_rounded,
                color: isDark
                    ? const Color(0xFFFB923C)
                    : const Color(0xFFEA580C),
                haloColor: IllustrationColors.warmOrange,
                route: AppRouter.streakRoute,
              ),
            ),
            SizedBox(width: 4.w),
            Expanded(
              child: _buildTelemetryTile(
                context,
                label: context.tr('home.coins', fallback: 'COINS'),
                value: _formatNumber(currentUser.coins),
                icon: LucideIcons.coins,
                color: isDark ? AppColors.emerald400 : AppColors.emerald600,
                haloColor: AppColors.emerald500,
                route: AppRouter.questCoinsRoute,
              ),
            ),
            SizedBox(width: 4.w),
            Expanded(
              child: _buildTelemetryTile(
                context,
                label: context.tr(
                  'profile.mascot_buddy',
                  fallback: 'BUDDY',
                ),
                value: buddyCollectionText,
                semanticsValue: '$activeBuddyName, $buddyCollectionText',
                iconWidget: BuddyAvatar(
                  buddyKey: activeMascotId,
                  emotion: 'happy',
                  equipped: currentUser.effectiveEquippedAccessories,
                  size: 23.r,
                ),
                haloColor: AppColors.violet500,
                route: AppRouter.vowlMascotRoute,
                isLoadingValue: isBuddyLoading,
                shimmerValueWidth: 30.w,
              ),
            ),
            SizedBox(width: 4.w),
            Expanded(
              child: _buildTelemetryTile(
                context,
                label: context.tr('home.rank_label', fallback: 'Rank'),
                value: globalRank != null ? '#$globalRank' : '—',
                icon: Icons.public_rounded,
                color: isDark ? AppColors.indigo400 : AppColors.indigo600,
                haloColor: AppColors.indigo500,
                route: '${AppRouter.leaderboardRoute}?tab=global',
                extra: LeaderboardTimeframe.allTime,
                isLoadingValue: isRankLoading,
              ),
            ),
          ],
        ),
      ),
    );

    if (VowlMotion.shouldReduceMotion(context)) return shelfWidget;

    return shelfWidget
        .animate()
        .fadeIn(duration: 400.ms)
        .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic);
  }

  String _formatNumber(int n) {
    if (n < 0) return '0';
    if (n >= 10000) return '${(n / 1000).toStringAsFixed(0)}k';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k';
    return n.toString();
  }

  Widget _buildTelemetryTile(
    BuildContext context, {
    required String label,
    required String value,
    String? semanticsValue,
    IconData? icon,
    Widget? iconWidget,
    Color? color,
    required Color haloColor,
    required String route,
    Object? extra,
    bool isLoadingValue = false,
    double? shimmerValueWidth,
  }) {
    assert(icon != null || iconWidget != null);
    final tokens = context.tokens;
    final isDark = context.isDark;
    final isMidnight = context.isMidnight;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);

    final Widget badgeIcon = (isLoadingValue && iconWidget != null)
        ? ShimmerLoading.circular(width: 30.r, height: 30.r)
        : Container(
            width: 30.r,
            height: 30.r,
            decoration: BoxDecoration(
              color: haloColor.withValues(alpha: isDark ? 0.16 : 0.10),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: iconWidget ?? Icon(icon, color: color, size: 15.r),
            ),
          );

    final valueWidget = isLoadingValue
        ? Padding(
            padding: EdgeInsets.symmetric(vertical: 2.h),
            child: ShimmerLoading.rounded(
              width: shimmerValueWidth ?? 28.w,
              height: 14.h,
              borderRadius: 4.r,
            ),
          )
        : AutoSizeText(
            value,
            key: ValueKey(value),
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 16.sp,
              fontWeight: FontWeight.w900,
              color: tokens.textPrimary,
              letterSpacing: -0.3,
              height: 1.1,
            ),
            maxLines: 1,
            minFontSize: 11,
            overflow: TextOverflow.ellipsis,
          );

    return Semantics(
      button: true,
      label: isLoadingValue ? label : '$label: ${semanticsValue ?? value}',
      child: ScaleButton(
        onTap: () {
          try {
            di.sl<HapticService>().selection();
          } catch (_) {}
          context.push(route, extra: extra);
        },
        child: ExcludeSemantics(
          child: Container(
            padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 2.w),
            decoration: BoxDecoration(
              color: isMidnight
                  ? Colors.white.withValues(alpha: 0.05)
                  : (isDark
                        ? Colors.white.withValues(alpha: 0.04)
                        : tokens.surfaceVariant),
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: isMidnight
                    ? Colors.white.withValues(alpha: 0.09)
                    : (isDark
                          ? Colors.white.withValues(alpha: 0.07)
                          : tokens.borderSubtle),
                width: 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Inset circular halo (shimmers when custom avatar data is loading)
                badgeIcon,
                SizedBox(height: 6.h),

                // Metric numeric or companion name value (fixed box keeps all 4 tiles level)
                SizedBox(
                  height: 20.h,
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 250),
                      child: valueWidget,
                    ),
                  ),
                ),
                SizedBox(height: 2.h),

                // Metric uppercase label (strictly >= 10.5sp, minFontSize: 9)
                AutoSizeText(
                  label,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w800,
                    color: tokens.textSecondary,
                    letterSpacing: 0.6,
                  ),
                  maxLines: 1,
                  minFontSize: 9,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShimmerShelf(BuildContext context) {
    final tokens = context.tokens;
    final isDark = context.isDark;
    final isMidnight = context.isMidnight;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: isMidnight
            ? AppColors.midnightSurface
            : (isDark ? const Color(0xFF131A29) : tokens.surface),
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(
          color: isMidnight
              ? Colors.white.withValues(alpha: 0.14)
              : (isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : tokens.border),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildShimmerTile(
              context,
              labelWidth: 34.w,
              valueWidth: 24.w,
            ),
          ),
          SizedBox(width: 4.w),
          Expanded(
            child: _buildShimmerTile(
              context,
              labelWidth: 30.w,
              valueWidth: 32.w,
            ),
          ),
          SizedBox(width: 4.w),
          Expanded(
            child: _buildShimmerTile(
              context,
              labelWidth: 36.w,
              valueWidth: 20.w,
            ),
          ),
          SizedBox(width: 4.w),
          Expanded(
            child: _buildShimmerTile(
              context,
              labelWidth: 28.w,
              valueWidth: 26.w,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerTile(
    BuildContext context, {
    required double labelWidth,
    required double valueWidth,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 2.w),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.02)
            : AppColors.slate100,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.04)
              : Colors.black.withValues(alpha: 0.03),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          ShimmerLoading.circular(width: 28.r, height: 28.r),
          SizedBox(height: 7.h),
          ShimmerLoading.rounded(
            width: valueWidth,
            height: 14.h,
            borderRadius: 4.r,
          ),
          SizedBox(height: 5.h),
          ShimmerLoading.rounded(
            width: labelWidth,
            height: 9.h,
            borderRadius: 3.r,
          ),
        ],
      ),
    );
  }
}
