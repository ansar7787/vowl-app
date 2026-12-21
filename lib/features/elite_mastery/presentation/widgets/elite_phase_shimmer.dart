import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/phases/phase_shimmer.dart';
import 'package:vowl/core/theme/category_colors.dart';

/// Shared content-only shimmer skeleton used across all 4 Elite Mastery games
/// (mirroring `VocabularyPhaseShimmer`).
///
/// Delegates directly to [PhaseShimmer].
class ElitePhaseShimmer extends StatelessWidget {
  final Color? primaryColor;

  const ElitePhaseShimmer({super.key, this.primaryColor});

  @override
  Widget build(BuildContext context) {
    return PhaseShimmer(
      primaryColor: primaryColor ?? CategoryColors.eliteMastery,
    );
  }
}
