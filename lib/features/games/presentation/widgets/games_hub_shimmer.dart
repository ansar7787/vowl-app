import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Lightweight Bento skeleton loader displayed on `GamesScreen` while
/// initial authentication/profile state hydrates.
class GamesHubShimmer extends StatelessWidget {
  const GamesHubShimmer({super.key});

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
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            box(44, radius: 12),
            const SizedBox(height: 12),
            box(36, radius: 10),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: box(96)),
                const SizedBox(width: 10),
                Expanded(child: box(96)),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: box(118)),
                const SizedBox(width: 10),
                Expanded(child: box(118)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: box(118)),
                const SizedBox(width: 10),
                Expanded(child: box(118)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
