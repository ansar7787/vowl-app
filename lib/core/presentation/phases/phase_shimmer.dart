import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';

/// Shared content-only shimmer skeleton used across 3-phase Learn, Practice,
/// and Mastery scaffolds without duplicating top headers or bottom CTAs.
class PhaseShimmer extends StatelessWidget {
  final Color? primaryColor;

  const PhaseShimmer({super.key, this.primaryColor});

  @override
  Widget build(BuildContext context) {
    return GameShimmerLoading(
      primaryColor: primaryColor,
      includeHeader: false,
      includeFooter: false,
    );
  }
}
