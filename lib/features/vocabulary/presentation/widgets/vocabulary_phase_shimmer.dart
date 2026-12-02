import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';

/// Shared content-only shimmer skeleton used across all 12 Vocabulary games
/// inside Learn, Practice, and Mastery phase scaffolds without duplicating
/// top headers or bottom action buttons.
class VocabularyPhaseShimmer extends StatelessWidget {
  final Color? primaryColor;

  const VocabularyPhaseShimmer({super.key, this.primaryColor});

  @override
  Widget build(BuildContext context) {
    return GameShimmerLoading(
      primaryColor: primaryColor,
      includeHeader: false,
      includeFooter: false,
    );
  }
}
