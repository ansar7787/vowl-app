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
        ? const Color(0xFF141821)
        : (isDark ? const Color(0xFF1F232C) : AppColors.slate200);

    final defaultHighlightColor = isMidnight
        ? const Color(0xFF222836)
        : (isDark ? const Color(0xFF2D323E) : Colors.white);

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
    final tokens = context.tokens;
    final cardBg = tokens.surface;
    final borderColor = tokens.border;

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
    final tokens = context.tokens;

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),

            // 1. Swiss Command Header + Coins|Translate HUD Shimmer
            Row(
              children: [
                ShimmerLoading.rounded(width: 44, height: 44, borderRadius: 12),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ShimmerLoading.rounded(
                        height: 14,
                        width: 108,
                        borderRadius: 6,
                      ),
                      const SizedBox(height: 5),
                      ShimmerLoading.rounded(
                        height: 12,
                        width: 112,
                        borderRadius: 4,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ShimmerLoading.rounded(
                  width: 82,
                  height: 36,
                  borderRadius: 11,
                ),
              ],
            ),
            const SizedBox(height: 14),

            // 2. Swiss Bento Hero Lesson Stage Shimmer
            const HomeHeroLessonSkeleton(),
            const SizedBox(height: 16),

            // 3. Today's 30 XP Goal & 7-Day Habit Cells Shimmer
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(16),
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: tokens.border, width: 1.0),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.bentoCompartment,
                      border: Border(
                        bottom: BorderSide(color: tokens.border, width: 1.0),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ShimmerLoading.rounded(
                          height: 14,
                          width: 112,
                          borderRadius: 6,
                        ),
                        ShimmerLoading.rounded(
                          height: 12,
                          width: 56,
                          borderRadius: 5,
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ShimmerLoading.rounded(
                          height: 8,
                          width: double.infinity,
                          borderRadius: 4,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            for (int i = 0; i < 7; i++) ...[
                              if (i > 0) const SizedBox(width: 6),
                              Expanded(
                                child: ShimmerLoading.rounded(
                                  height: 36,
                                  borderRadius: 8,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.bentoCompartment,
                      border: Border(
                        top: BorderSide(color: tokens.border, width: 1.0),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ShimmerLoading.rounded(
                          height: 12,
                          width: 96,
                          borderRadius: 5,
                        ),
                        ShimmerLoading.rounded(
                          height: 12,
                          width: 88,
                          borderRadius: 5,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 4. Symmetric 2-Col KPI Strip Shimmer (matching tokens.surface cards)
            Row(
              children: [
                for (int i = 0; i < 2; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      height: 112,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      foregroundDecoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: tokens.border, width: 1.0),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.bentoCompartment,
                              border: Border(
                                bottom: BorderSide(
                                  color: tokens.border,
                                  width: 1.0,
                                ),
                              ),
                            ),
                            child: ShimmerLoading.rounded(
                              height: 10,
                              width: 74,
                              borderRadius: 4,
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  ShimmerLoading.rounded(
                                    height: 15,
                                    width: 78,
                                    borderRadius: 5,
                                  ),
                                  ShimmerLoading.rounded(
                                    height: 4,
                                    width: double.infinity,
                                    borderRadius: 2,
                                  ),
                                  ShimmerLoading.rounded(
                                    height: 10,
                                    width: 84,
                                    borderRadius: 4,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.bentoCompartment,
                              border: Border(
                                top: BorderSide(
                                  color: tokens.border,
                                  width: 1.0,
                                ),
                              ),
                            ),
                            child: ShimmerLoading.rounded(
                              height: 10,
                              width: 82,
                              borderRadius: 4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),

            // 5. Full-Width Power Word Shimmer
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(16),
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: tokens.border, width: 1.0),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.bentoCompartment,
                      border: Border(
                        bottom: BorderSide(color: tokens.border, width: 1.0),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ShimmerLoading.rounded(
                          height: 11,
                          width: 126,
                          borderRadius: 4,
                        ),
                        ShimmerLoading.rounded(
                          height: 11,
                          width: 36,
                          borderRadius: 4,
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerLoading.rounded(
                          height: 4,
                          width: double.infinity,
                          borderRadius: 2,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            ShimmerLoading.rounded(
                              height: 20,
                              width: 140,
                              borderRadius: 6,
                            ),
                            ShimmerLoading.rounded(
                              height: 32,
                              width: 112,
                              borderRadius: 9,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ShimmerLoading.rounded(
                          height: 13,
                          width: double.infinity,
                          borderRadius: 4,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            for (int i = 0; i < 3; i++) ...[
                              if (i > 0) const SizedBox(width: 8),
                              Expanded(
                                child: ShimmerLoading.rounded(
                                  height: 34,
                                  borderRadius: 10,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // 6. Top Arena / Word Bank Pair + 2x2 Skill Practice Shimmer
            Row(
              children: [
                for (int i = 0; i < 2; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      height: 104,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: tokens.border, width: 1.0),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          ShimmerLoading.rounded(height: 10, width: 76, borderRadius: 4),
                          ShimmerLoading.rounded(height: 16, width: 108, borderRadius: 5),
                          ShimmerLoading.rounded(height: 18, width: 118, borderRadius: 6),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ShimmerLoading.rounded(
                  height: 16,
                  width: 116,
                  borderRadius: 6,
                ),
                ShimmerLoading.rounded(
                  height: 22,
                  width: 68,
                  borderRadius: 8,
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (int r = 0; r < 2; r++) ...[
              if (r > 0) const SizedBox(height: 10),
              Row(
                children: [
                  for (int i = 0; i < 2; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        height: 92,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: tokens.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: tokens.border, width: 1.0),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            ShimmerLoading.rounded(
                              height: 10,
                              width: 68,
                              borderRadius: 4,
                            ),
                            ShimmerLoading.rounded(
                              height: 16,
                              width: 112,
                              borderRadius: 5,
                            ),
                            ShimmerLoading.rounded(
                              height: 10,
                              width: 84,
                              borderRadius: 4,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
            const SizedBox(height: 32),
          ],
        ),
      ),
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
    final tokens = context.tokens;
    final cardBg = tokens.surface;
    final borderColor = tokens.border;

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

/// Shared skeleton matching `HomeHeroLessonCard` geometry and tokens 1:1.
///
/// Used by both [HomeShimmerLoading] and `HomeHeroLessonCard.shimmer()` so
/// initial feed load and card-level loading never flash mismatched proportions.
class HomeHeroLessonSkeleton extends StatelessWidget {
  const HomeHeroLessonSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return RepaintBoundary(
      child: Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: tokens.border, width: 1.0),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: tokens.bentoCompartment,
                border: Border(bottom: BorderSide(color: tokens.border, width: 1.0)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ShimmerLoading.rounded(width: 112, height: 11, borderRadius: 4),
                  ShimmerLoading.rounded(width: 84, height: 11, borderRadius: 4),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  ShimmerLoading.rounded(width: 180, height: 22, borderRadius: 6),
                  const SizedBox(height: 10),
                  ShimmerLoading.rounded(
                    width: double.infinity,
                    height: 7,
                    borderRadius: 3,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ShimmerLoading.rounded(width: 140, height: 12, borderRadius: 4),
                      ShimmerLoading.rounded(width: 34, height: 12, borderRadius: 4),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: tokens.border, width: 1.0)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      child: Row(
                        children: [
                          ShimmerLoading.rounded(width: 36, height: 36, borderRadius: 10),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ShimmerLoading.rounded(
                              width: double.infinity,
                              height: 24,
                              borderRadius: 6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(width: 1.0, height: 58, color: tokens.border),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      child: Row(
                        children: [
                          ShimmerLoading.rounded(width: 36, height: 36, borderRadius: 10),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ShimmerLoading.rounded(
                              width: double.infinity,
                              height: 24,
                              borderRadius: 6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              decoration: BoxDecoration(
                color: tokens.bentoCompartment,
                border: Border(top: BorderSide(color: tokens.border, width: 1.0)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: ShimmerLoading.rounded(
                      width: double.infinity,
                      height: 48,
                      borderRadius: 10,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ShimmerLoading.rounded(
                    width: 78,
                    height: 48,
                    borderRadius: 10,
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
