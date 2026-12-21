import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Lightweight Bento skeleton loader displayed on `LeaderboardScreen`.
class LeaderboardBentoShimmer extends StatelessWidget {
  const LeaderboardBentoShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    Widget box(double height, {double radius = 16}) => Container(
      height: height,
      decoration: BoxDecoration(
        color: tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: tokens.border, width: 1.0),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: box(106)),
              const SizedBox(width: 10),
              Expanded(child: box(106)),
            ],
          ),
          const SizedBox(height: 12),
          box(134),
          const SizedBox(height: 14),
          for (int i = 0; i < 4; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            box(60, radius: 14),
          ],
        ],
      ),
    );
  }
}
