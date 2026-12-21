import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Compact flat Swiss Bento rank change indicator (`▲+2`, `▼-1`, `—`).
class LeaderboardRankDeltaChip extends StatelessWidget {
  final int currentRank;
  final int? previousRank;

  const LeaderboardRankDeltaChip({
    super.key,
    required this.currentRank,
    required this.previousRank,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final delta = previousRank == null ? 0 : (previousRank! - currentRank);

    final Color fg;
    final String label;
    if (delta > 0) {
      fg = isDark ? AppColors.emerald400 : AppColors.emerald600;
      label = '▲$delta';
    } else if (delta < 0) {
      fg = tokens.error;
      label = '▼${delta.abs()}';
    } else {
      fg = tokens.textSecondary;
      label = '—';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: tokens.border, width: 1.0),
      ),
      child: Text(
        label,
        style: textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w900,
          color: fg,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
