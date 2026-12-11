import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/phases/phase_shimmer.dart';

/// Shared content-only shimmer skeleton used across all 12 Vocabulary games.
///
/// Delegates directly to [PhaseShimmer].
class VocabularyPhaseShimmer extends StatelessWidget {
  final Color? primaryColor;

  const VocabularyPhaseShimmer({super.key, this.primaryColor});

  @override
  Widget build(BuildContext context) {
    return PhaseShimmer(primaryColor: primaryColor);
  }
}
