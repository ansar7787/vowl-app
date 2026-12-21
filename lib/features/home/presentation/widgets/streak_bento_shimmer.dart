import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Native-dp Clean Swiss Bento loading skeleton for `/streak` (`<= 58` lines).
class StreakBentoShimmer extends StatelessWidget {
  const StreakBentoShimmer({super.key});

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

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: tokens.surface,
              border: Border(bottom: BorderSide(color: tokens.border)),
            ),
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(
              children: [
                SizedBox(width: 38, child: box(38, radius: 10)),
                const SizedBox(width: 10),
                Expanded(child: box(22, radius: 6)),
                const SizedBox(width: 16),
                SizedBox(width: 72, child: box(32, radius: 9)),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                box(240),
                const SizedBox(height: 10),
                box(165),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: box(112)),
                    const SizedBox(width: 10),
                    Expanded(child: box(112)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
