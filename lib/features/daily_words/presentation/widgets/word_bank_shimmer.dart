import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Clean Swiss Bento skeleton loader rendered on entry to `WordBankScreen`,
/// matching its AppBar, Search bar, 4-tab Filter bar, and Word Card geometry 1:1.
class WordBankShimmerLoading extends StatelessWidget {
  const WordBankShimmerLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.screen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          Row(
            children: [
              ShimmerLoading.rounded(width: 40, height: 40, borderRadius: 12),
              const SizedBox(width: 12),
              ShimmerLoading.rounded(width: 132, height: 22, borderRadius: 6),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: tokens.border, width: 1.0),
            ),
            child: Row(
              children: [
                ShimmerLoading.rounded(width: 20, height: 20, borderRadius: 6),
                const SizedBox(width: 10),
                ShimmerLoading.rounded(width: 160, height: 14, borderRadius: 4),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: tokens.border, width: 1.0),
            ),
            child: Row(
              children: [
                for (int i = 0; i < 4; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Expanded(
                    child: ShimmerLoading.rounded(
                      height: 40,
                      borderRadius: 10,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          ShimmerLoading.rounded(width: 112, height: 13, borderRadius: 4),
          const SizedBox(height: 12),
          for (int i = 0; i < 4; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: tokens.border, width: 1.0),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerLoading.rounded(
                          width: 124,
                          height: 18,
                          borderRadius: 5,
                        ),
                        const SizedBox(height: 6),
                        ShimmerLoading.rounded(
                          width: 96,
                          height: 12,
                          borderRadius: 4,
                        ),
                      ],
                    ),
                  ),
                  ShimmerLoading.rounded(
                    width: 28,
                    height: 28,
                    borderRadius: 8,
                  ),
                  const SizedBox(width: 8),
                  ShimmerLoading.rounded(
                    width: 72,
                    height: 26,
                    borderRadius: 10,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
