import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Home dashboard skeleton loader matching the Clean-White Swiss Bento layout.
class HomeShimmerLoading extends StatelessWidget {
  const HomeShimmerLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            Row(
              children: [
                ShimmerLoading.rounded(width: 44, height: 44, borderRadius: 12),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ShimmerLoading.rounded(height: 14, width: 108, borderRadius: 6),
                      const SizedBox(height: 5),
                      ShimmerLoading.rounded(height: 12, width: 112, borderRadius: 4),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ShimmerLoading.rounded(width: 82, height: 36, borderRadius: 11),
              ],
            ),
            const SizedBox(height: 14),
            const HomeHeroLessonSkeleton(),
            const SizedBox(height: 12),
            ShimmerBentoShell(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: tokens.bentoCompartment,
                      border: Border(bottom: BorderSide(color: tokens.border)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ShimmerLoading.rounded(height: 14, width: 112, borderRadius: 6),
                        ShimmerLoading.rounded(height: 12, width: 56, borderRadius: 5),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(14),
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
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (int i = 0; i < 2; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    child: ShimmerBentoShell(
                      height: 108,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          ShimmerLoading.rounded(height: 10, width: 74, borderRadius: 4),
                          ShimmerLoading.rounded(height: 16, width: 78, borderRadius: 5),
                          ShimmerLoading.rounded(
                            height: 4,
                            width: double.infinity,
                            borderRadius: 2,
                          ),
                          ShimmerLoading.rounded(height: 10, width: 84, borderRadius: 4),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            ShimmerBentoShell(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ShimmerLoading.rounded(height: 20, width: 140, borderRadius: 6),
                      ShimmerLoading.rounded(height: 32, width: 108, borderRadius: 9),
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
            const SizedBox(height: 12),
            Row(
              children: [
                for (int i = 0; i < 2; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    child: ShimmerBentoShell(
                      height: 100,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          ShimmerLoading.rounded(height: 10, width: 72, borderRadius: 4),
                          ShimmerLoading.rounded(height: 16, width: 108, borderRadius: 5),
                          ShimmerLoading.rounded(height: 14, width: 96, borderRadius: 5),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
