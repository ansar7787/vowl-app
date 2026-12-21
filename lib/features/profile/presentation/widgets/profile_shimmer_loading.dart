import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Clean Swiss Bento skeleton loader matching `/profile` (`<= 70` lines).
class ProfileShimmerLoading extends StatelessWidget {
  const ProfileShimmerLoading({super.key});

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

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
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
                  Expanded(child: box(24, radius: 6)),
                  const SizedBox(width: 96),
                  SizedBox(width: 38, child: box(38, radius: 10)),
                  const SizedBox(width: 8),
                  SizedBox(width: 38, child: box(38, radius: 10)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  box(118),
                  const SizedBox(height: 10),
                  box(112),
                  const SizedBox(height: 10),
                  box(106),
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
      ),
    );
  }
}
