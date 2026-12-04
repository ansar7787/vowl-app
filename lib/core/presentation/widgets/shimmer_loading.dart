import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/vowl_motion.dart';

// ---------------------------------------------------------------------------
// Core shimmer block
// ---------------------------------------------------------------------------

/// Theme-adaptive rectangular, circular, or rounded placeholder shimmer that
/// isolates its high-frequency slide paints inside a [RepaintBoundary].
class ShimmerLoading extends StatelessWidget {
  final double? width;
  final double? height;
  final ShapeBorder shapeBorder;
  final Color? baseColor;
  final Color? highlightColor;

  const ShimmerLoading.rectangular({
    super.key,
    this.width,
    required this.height,
    this.baseColor,
    this.highlightColor,
  }) : shapeBorder = const RoundedRectangleBorder();

  const ShimmerLoading.circular({
    super.key,
    required this.width,
    required this.height,
    this.baseColor,
    this.highlightColor,
    this.shapeBorder = const CircleBorder(),
  });

  ShimmerLoading.rounded({
    super.key,
    this.width,
    required this.height,
    double borderRadius = 12,
    this.baseColor,
    this.highlightColor,
  }) : shapeBorder = RoundedRectangleBorder(
         borderRadius: BorderRadius.circular(borderRadius.r),
       );

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;

    final defaultBaseColor = isMidnight
        ? const Color(0xFF141A26)
        : (isDark ? AppColors.slate800 : AppColors.slate200);

    final defaultHighlightColor = isMidnight
        ? const Color(0xFF242E42)
        : (isDark ? AppColors.slate700 : const Color(0xFFF8FAFC));

    final effectiveBaseColor = baseColor ?? defaultBaseColor;
    final placeholder = Container(
      width: width,
      height: height,
      decoration: ShapeDecoration(
        color: effectiveBaseColor,
        shape: shapeBorder,
      ),
    );

    if (VowlMotion.shouldReduceMotion(context)) {
      return RepaintBoundary(child: placeholder);
    }

    return RepaintBoundary(
      child: Shimmer.fromColors(
        baseColor: effectiveBaseColor,
        highlightColor: highlightColor ?? defaultHighlightColor,
        period: const Duration(milliseconds: 1500),
        child: placeholder,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Game category shimmer screen
// ---------------------------------------------------------------------------

/// Full-screen or content-only shimmer skeleton for game loading states.
class GameShimmerLoading extends StatelessWidget {
  final Color? primaryColor;
  final bool includeHeader;
  final bool includeFooter;

  const GameShimmerLoading({
    super.key,
    this.primaryColor,
    this.includeHeader = true,
    this.includeFooter = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final borderColor = isMidnight
        ? Colors.white.withValues(alpha: 0.12)
        : (isDark
              ? Colors.white.withValues(alpha: 0.08)
              : AppTheme.borderLight);

    Widget buildBodyColumn(bool stretchFooter) {
      return Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.screen,
          vertical: includeHeader ? 16.h : 14.h,
        ),
        child: Column(
          mainAxisAlignment: stretchFooter
              ? MainAxisAlignment.spaceBetween
              : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              children: [
                if (includeHeader) ...[
                  Row(
                    children: [
                      ShimmerLoading.circular(width: 45.r, height: 45.r),
                      SizedBox(width: 16.w),
                      Expanded(
                        child: ShimmerLoading.rounded(
                          height: 12.h,
                          borderRadius: 6,
                        ),
                      ),
                      SizedBox(width: 40.w),
                      ShimmerLoading.rounded(
                        width: 80.w,
                        height: 35.h,
                        borderRadius: 20,
                      ),
                    ],
                  ),
                  SizedBox(height: 28.h),
                ],
                // Prompt / header card placeholder
                ShimmerLoading.rounded(
                  width: double.infinity,
                  height: includeHeader ? 84.h : 108.h,
                  borderRadius: 16,
                ),
                SizedBox(height: 14.h),
                // Main interactive content card
                Container(
                  width: double.infinity,
                  height: includeHeader ? 260.h : 220.h,
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(color: borderColor, width: 1.0),
                  ),
                  child: ShimmerLoading.rounded(
                    height: includeHeader ? 260.h : 220.h,
                    borderRadius: 20,
                  ),
                ),
                if (!includeFooter) ...[
                  SizedBox(height: 14.h),
                  ShimmerLoading.rounded(
                    width: double.infinity,
                    height: 110.h,
                    borderRadius: 16,
                  ),
                ],
              ],
            ),
            if (includeFooter) ...[
              SizedBox(height: 24.h),
              Row(
                children: [
                  Expanded(
                    child: ShimmerLoading.rounded(
                      height: 54.h,
                      borderRadius: 16,
                    ),
                  ),
                  SizedBox(width: 16.w),
                  Expanded(
                    child: ShimmerLoading.rounded(
                      height: 54.h,
                      borderRadius: 16,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
    }

    if (!includeHeader && !includeFooter) {
      return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: buildBodyColumn(false),
      );
    }

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final hasBounded = constraints.hasBoundedHeight;
          return SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: hasBounded
                ? ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: buildBodyColumn(includeFooter),
                  )
                : buildBodyColumn(false),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Leaderboard shimmer
// ---------------------------------------------------------------------------

/// Nexus Hub leaderboard rankings shimmer loader.
class LeaderboardShimmerLoading extends StatelessWidget {
  const LeaderboardShimmerLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final cardBg = tokens.surface;
    final borderColor = tokens.border;

    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.screen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 8.h),

          // 1. Header skeleton (title icon, Leaderboard title, sync countdown pill)
          Row(
            children: [
              ShimmerLoading.rounded(width: 34.r, height: 34.r, borderRadius: 12),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ShimmerLoading.rounded(
                          width: 128.w,
                          height: 20.h,
                          borderRadius: 6,
                        ),
                        ShimmerLoading.rounded(
                          width: 82.w,
                          height: 22.h,
                          borderRadius: 20,
                        ),
                      ],
                    ),
                    SizedBox(height: 4.h),
                    ShimmerLoading.rounded(
                      width: 112.w,
                      height: 11.h,
                      borderRadius: 4,
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: 14.h),

          // 2. WeeklyLeagueRewardsBanner skeleton (top capsules + 4-tier prize grid)
          Container(
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(22.r),
              border: Border.all(color: borderColor, width: 1.0),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ShimmerLoading.rounded(
                      width: 132.w,
                      height: 24.h,
                      borderRadius: 10,
                    ),
                    ShimmerLoading.rounded(
                      width: 100.w,
                      height: 24.h,
                      borderRadius: 10,
                    ),
                  ],
                ),
                SizedBox(height: 14.h),
                Row(
                  children: [
                    for (int i = 0; i < 4; i++) ...[
                      Expanded(
                        child: ShimmerLoading.rounded(
                          width: double.infinity,
                          height: 58.h,
                          borderRadius: 12,
                        ),
                      ),
                      if (i < 3) SizedBox(width: 6.w),
                    ],
                  ],
                ),
              ],
            ),
          ),

          SizedBox(height: 18.h),

          // 3. Podium (Top 3) skeleton
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: _portalShimmer(82)),
              SizedBox(width: 8.w),
              Expanded(child: _portalShimmer(102, isFirst: true)),
              SizedBox(width: 8.w),
              Expanded(child: _portalShimmer(72)),
            ],
          ),

          SizedBox(height: 12.h),

          // 4. Sticky Current User Rank Card skeleton
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(22.r),
              border: Border.all(color: borderColor, width: 1.0),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    ShimmerLoading.circular(width: 36.r, height: 36.r),
                    SizedBox(width: 10.w),
                    ShimmerLoading.circular(width: 36.r, height: 36.r),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ShimmerLoading.rounded(
                            width: 84.w,
                            height: 10.h,
                            borderRadius: 4,
                          ),
                          SizedBox(height: 5.h),
                          ShimmerLoading.rounded(
                            width: 124.w,
                            height: 14.h,
                            borderRadius: 6,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10.h),
                ShimmerLoading.rounded(
                  width: double.infinity,
                  height: 5.h,
                  borderRadius: 3,
                ),
              ],
            ),
          ),

          SizedBox(height: 14.h),

          // 5. Rankings list skeleton (matches LeaderboardRankTile 22.r geometry)
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 4,
            itemBuilder: (context, index) => Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Container(
                height: 70.h,
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.cardCompact,
                  vertical: 12.h,
                ),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(22.r),
                  border: Border.all(color: borderColor, width: 1.0),
                ),
                child: Row(
                  children: [
                    ShimmerLoading.rounded(
                      width: 32.w,
                      height: 18.h,
                      borderRadius: 6,
                    ),
                    SizedBox(width: 12.w),
                    ShimmerLoading.circular(width: 36.r, height: 36.r),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ShimmerLoading.rounded(
                            width: 110.w,
                            height: 13.h,
                            borderRadius: 6,
                          ),
                          SizedBox(height: 5.h),
                          ShimmerLoading.rounded(
                            width: 68.w,
                            height: 10.h,
                            borderRadius: 4,
                          ),
                        ],
                      ),
                    ),
                    ShimmerLoading.rounded(
                      width: 58.w,
                      height: 24.h,
                      borderRadius: 10,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _portalShimmer(double h, {bool isFirst = false}) {
    final avatarSize = isFirst ? 62.r : 50.r;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ShimmerLoading.circular(width: avatarSize, height: avatarSize),
        SizedBox(height: 8.h),
        ShimmerLoading.rounded(
          width: double.infinity,
          height: h.h,
          borderRadius: 20,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Home Dashboard shimmer
// ---------------------------------------------------------------------------

/// Home dashboard skeleton loader matching the true home screen hierarchy.
class HomeShimmerLoading extends StatelessWidget {
  const HomeShimmerLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final borderColor = isMidnight
        ? Colors.white.withValues(alpha: 0.12)
        : (isDark
              ? Colors.white.withValues(alpha: 0.08)
              : AppTheme.borderLight);

    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.screen),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: MediaQuery.of(context).padding.top + 16.h),

            // 1. Hero Header (Avatar + Identity + Trio HUD) Shimmer
            Row(
              children: [
                ShimmerLoading.circular(width: 56.r, height: 56.r),
                SizedBox(width: 11.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ShimmerLoading.rounded(
                        height: 11.h,
                        width: 78.w,
                        borderRadius: 5,
                      ),
                      SizedBox(height: 5.h),
                      ShimmerLoading.rounded(
                        height: 20.h,
                        width: 118.w,
                        borderRadius: 6,
                      ),
                      SizedBox(height: 5.h),
                      ShimmerLoading.rounded(
                        height: 11.h,
                        width: 132.w,
                        borderRadius: 5,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                ShimmerLoading.rounded(
                  width: 124.w,
                  height: 38.h,
                  borderRadius: 20,
                ),
              ],
            ),
            SizedBox(height: 16.h),

            // 2. Continue Learning Card Shimmer (shared 1:1 layout)
            const ContinueLearningCardSkeleton(),
            SizedBox(height: 14.h),

            // 2.5 Daily Words Sprint Card Shimmer
            ShimmerLoading.rounded(height: 70.h, borderRadius: 22),
            SizedBox(height: 14.h),

            // 3. 4-Card Unified Stats Row Shimmer (Streak | Coins | Badges | Rank)
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(22.r),
                border: Border.all(
                  color: isDark ? borderColor : AppColors.slate200,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _buildStatTileSkeleton(
                      valueWidth: 26.w,
                      labelWidth: 36.w,
                      isDark: isDark,
                      isMidnight: isMidnight,
                    ),
                  ),
                  SizedBox(width: 4.w),
                  Expanded(
                    child: _buildStatTileSkeleton(
                      valueWidth: 34.w,
                      labelWidth: 30.w,
                      isDark: isDark,
                      isMidnight: isMidnight,
                    ),
                  ),
                  SizedBox(width: 4.w),
                  Expanded(
                    child: _buildStatTileSkeleton(
                      valueWidth: 22.w,
                      labelWidth: 38.w,
                      isDark: isDark,
                      isMidnight: isMidnight,
                    ),
                  ),
                  SizedBox(width: 4.w),
                  Expanded(
                    child: _buildStatTileSkeleton(
                      valueWidth: 28.w,
                      labelWidth: 26.w,
                      isDark: isDark,
                      isMidnight: isMidnight,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 28.h),

            // 4. Quest Arena Header & Bento Skeleton
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ShimmerLoading.rounded(
                  height: 18.h,
                  width: 130.w,
                  borderRadius: 6,
                ),
                ShimmerLoading.rounded(
                  height: 14.h,
                  width: 56.w,
                  borderRadius: 6,
                ),
              ],
            ),
            SizedBox(height: 14.h),
            ShimmerLoading.rounded(height: 130.h, borderRadius: 24),
            SizedBox(height: 24.h),

            // 5. Global Progress Card Shimmer
            ShimmerLoading.rounded(height: 112.h, borderRadius: 22),
            SizedBox(height: 40.h),
          ],
        ),
      ),
    );
  }

  static Widget _buildStatTileSkeleton({
    required double valueWidth,
    required double labelWidth,
    required bool isDark,
    bool isMidnight = false,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 2.w),
      decoration: BoxDecoration(
        color: isMidnight
            ? Colors.white.withValues(alpha: 0.04)
            : (isDark
                  ? Colors.white.withValues(alpha: 0.03)
                  : AppColors.slate100),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isMidnight
              ? Colors.white.withValues(alpha: 0.08)
              : (isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : AppTheme.borderLight),
          width: 1.0,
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

// ---------------------------------------------------------------------------
// Profile shimmer
// ---------------------------------------------------------------------------

/// Profile screen skeleton loader.
class ProfileShimmerLoading extends StatelessWidget {
  const ProfileShimmerLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final borderColor = isMidnight
        ? Colors.white.withValues(alpha: 0.12)
        : (isDark
              ? Colors.white.withValues(alpha: 0.08)
              : AppTheme.borderLight);

    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        child: Column(
          children: [
            SizedBox(height: 30.h),
            // Header card
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(20.r),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(28.r),
                border: Border.all(color: borderColor, width: 1.0),
              ),
              child: Column(
                children: [
                  const ShimmerLoading.circular(width: 80, height: 80),
                  SizedBox(height: 14.h),
                  ShimmerLoading.rounded(
                    height: 20.h,
                    width: 150.w,
                    borderRadius: 8,
                  ),
                  SizedBox(height: 8.h),
                  ShimmerLoading.rounded(
                    height: 12.h,
                    width: 100.w,
                    borderRadius: 6,
                  ),
                  SizedBox(height: 18.h),
                  ShimmerLoading.rounded(
                    height: 8.h,
                    width: double.infinity,
                    borderRadius: 4,
                  ),
                ],
              ),
            ),
            SizedBox(height: 16.h),
            // 4 Bento Stats Row
            Row(
              children: List.generate(
                4,
                (i) => Expanded(
                  child: Container(
                    height: 72.h,
                    margin: EdgeInsets.only(right: i < 3 ? 8.w : 0),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(18.r),
                      border: Border.all(color: borderColor, width: 1.0),
                    ),
                    child: Center(
                      child: ShimmerLoading.circular(width: 28.r, height: 28.r),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: 16.h),
            // Arena card
            Container(
              width: double.infinity,
              height: 120.h,
              padding: EdgeInsets.all(16.r),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(22.r),
                border: Border.all(color: borderColor, width: 1.0),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerLoading.rounded(
                    height: 16.h,
                    width: 140.w,
                    borderRadius: 6,
                  ),
                  const Spacer(),
                  ShimmerLoading.rounded(
                    height: 40.h,
                    width: double.infinity,
                    borderRadius: 14,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared skeleton matching `ContinueLearningCard` geometry and tokens 1:1.
///
/// Used by both [HomeShimmerLoading] and `ContinueLearningCard.shimmer()` so
/// initial feed load and card-level loading never flash mismatched proportions.
class ContinueLearningCardSkeleton extends StatelessWidget {
  const ContinueLearningCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = context.isDark;
    final isMidnight = context.isMidnight;
    final borderColor = isMidnight
        ? Colors.white.withValues(alpha: 0.12)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : tokens.border);

    return RepaintBoundary(
      child: Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: tokens.surface,
          gradient: isDark
              ? LinearGradient(
                  colors: isMidnight
                      ? const [Color(0xFF0B0F19), Color(0xFF060910)]
                      : const [Color(0xFF131A29), Color(0xFF0D1320)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          borderRadius: BorderRadius.circular(22.r),
          border: Border.all(color: borderColor, width: 1.0),
        ),
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(16.w, 14.h, 14.w, 14.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ShimmerLoading.rounded(
                    width: 96.w,
                    height: 22.h,
                    borderRadius: 100.r,
                  ),
                  ShimmerLoading.rounded(
                    width: 88.w,
                    height: 22.h,
                    borderRadius: 100.r,
                  ),
                ],
              ),
              SizedBox(height: 10.h),
              ShimmerLoading.rounded(
                width: 164.w,
                height: 20.h,
                borderRadius: 6.r,
              ),
              SizedBox(height: 5.h),
              ShimmerLoading.rounded(
                width: 210.w,
                height: 13.h,
                borderRadius: 4.r,
              ),
              SizedBox(height: 12.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 9.h),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.035)
                      : tokens.surfaceVariant,
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : tokens.borderSubtle,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              ShimmerLoading.rounded(
                                width: 88.w,
                                height: 12.h,
                                borderRadius: 4.r,
                              ),
                              ShimmerLoading.rounded(
                                width: 32.w,
                                height: 12.h,
                                borderRadius: 4.r,
                              ),
                            ],
                          ),
                          SizedBox(height: 6.h),
                          ShimmerLoading.rounded(
                            width: double.infinity,
                            height: 6.h,
                            borderRadius: 100.r,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 12.w),
                    ShimmerLoading.rounded(
                      width: 74.w,
                      height: 32.h,
                      borderRadius: 12.r,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
