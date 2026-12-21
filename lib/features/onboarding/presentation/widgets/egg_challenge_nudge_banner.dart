import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_colors.dart';

/// Calm amber encouragement pill displayed below rounds when a hint is triggered.
class EggChallengeNudgeBanner extends StatelessWidget {
  final String message;

  const EggChallengeNudgeBanner({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final amber = isDark ? AppColors.amber400 : AppColors.amber600;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: amber.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: amber.withValues(alpha: 0.28)),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        softWrap: true,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: amber,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
