import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Profile dashboard Clean-White Swiss Bento skeleton loader.
class ProfileShimmerLoading extends StatelessWidget {
  const ProfileShimmerLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: tokens.border, width: 1.0),
            ),
            child: Column(
              children: [
                const ShimmerLoading.circular(width: 76, height: 76),
                const SizedBox(height: 14),
                ShimmerLoading.rounded(height: 20, width: 150, borderRadius: 8),
                const SizedBox(height: 8),
                ShimmerLoading.rounded(height: 12, width: 100, borderRadius: 6),
                const SizedBox(height: 16),
                ShimmerLoading.rounded(
                  height: 8,
                  width: double.infinity,
                  borderRadius: 4,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (int i = 0; i < 4; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    height: 72,
                    decoration: BoxDecoration(
                      color: tokens.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: tokens.border, width: 1.0),
                    ),
                    child: const Center(
                      child: ShimmerLoading.circular(width: 28, height: 28),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            height: 112,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: tokens.border, width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerLoading.rounded(height: 16, width: 140, borderRadius: 6),
                const Spacer(),
                ShimmerLoading.rounded(
                  height: 40,
                  width: double.infinity,
                  borderRadius: 12,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared Clean-White Swiss Bento outlined card container used by skeleton layouts.
class ShimmerBentoShell extends StatelessWidget {
  final Widget child;
  final double? height;
  final EdgeInsetsGeometry? padding;

  const ShimmerBentoShell({
    super.key,
    required this.child,
    this.height,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      height: height,
      padding: padding,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.border, width: 1.0),
      ),
      child: child,
    );
  }
}
