import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Shared skeleton matching `HomeHeroLessonCard` geometry and tokens 1:1.
class HomeHeroLessonSkeleton extends StatelessWidget {
  const HomeHeroLessonSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return RepaintBoundary(
      child: ShimmerBentoShell(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: tokens.bentoCompartment,
                border: Border(bottom: BorderSide(color: tokens.border)),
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
                border: Border(top: BorderSide(color: tokens.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      child: Row(
                        children: [
                          ShimmerLoading.rounded(
                            width: 36,
                            height: 36,
                            borderRadius: 10,
                          ),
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      child: Row(
                        children: [
                          ShimmerLoading.rounded(
                            width: 36,
                            height: 36,
                            borderRadius: 10,
                          ),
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
                border: Border(top: BorderSide(color: tokens.border)),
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
                  ShimmerLoading.rounded(width: 78, height: 48, borderRadius: 10),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
