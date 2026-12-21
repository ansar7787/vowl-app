import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';

export 'package:vowl/core/presentation/widgets/shimmer_hero_skeleton.dart';
export 'package:vowl/core/presentation/widgets/shimmer_home_skeleton.dart';
export 'package:vowl/core/presentation/widgets/shimmer_shell_skeletons.dart';

/// Theme-adaptive rectangular, circular, or rounded placeholder shimmer that
/// isolates high-frequency paint sweeps inside a [RepaintBoundary] using pure
/// native logical `dp` dimensions for fast, flicker-free loading states.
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
         borderRadius: BorderRadius.circular(borderRadius),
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

/// Full-screen or content-only skeleton loader used across curriculum games.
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

    Widget buildBodyColumn(bool stretchFooter) {
      return Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: includeHeader ? 16 : 14,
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
                      const ShimmerLoading.circular(width: 44, height: 44),
                      const SizedBox(width: 14),
                      Expanded(
                        child: ShimmerLoading.rounded(height: 12, borderRadius: 6),
                      ),
                      const SizedBox(width: 32),
                      ShimmerLoading.rounded(
                        width: 80,
                        height: 36,
                        borderRadius: 16,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
                ShimmerLoading.rounded(
                  width: double.infinity,
                  height: includeHeader ? 84 : 108,
                  borderRadius: 16,
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  height: includeHeader ? 240 : 210,
                  decoration: BoxDecoration(
                    color: tokens.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: tokens.border, width: 1.0),
                  ),
                  child: ShimmerLoading.rounded(
                    height: includeHeader ? 240 : 210,
                    borderRadius: 16,
                  ),
                ),
                if (!includeFooter) ...[
                  const SizedBox(height: 14),
                  ShimmerLoading.rounded(
                    width: double.infinity,
                    height: 104,
                    borderRadius: 16,
                  ),
                ],
              ],
            ),
            if (includeFooter) ...[
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: ShimmerLoading.rounded(height: 50, borderRadius: 14),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ShimmerLoading.rounded(height: 50, borderRadius: 14),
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
