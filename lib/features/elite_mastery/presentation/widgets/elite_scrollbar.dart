import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/phases/phase_scrollbar.dart';

/// Shared Elite Mastery-tinted interactive scrollbar wrapping phase and
/// mastery scrollable bodies (mirroring `VocabularyScrollbar`).
///
/// Delegates to [PhaseScrollbar] with `category: 'elite_mastery'`.
class EliteScrollbar extends StatelessWidget {
  final ScrollController? controller;
  final Widget child;
  final Color? thumbColor;

  const EliteScrollbar({
    super.key,
    this.controller,
    required this.child,
    this.thumbColor,
  });

  /// Resets [controller] back to top cleanly when advancing between items,
  /// honoring reduced-motion accessibility settings.
  static void resetOffset(BuildContext context, ScrollController controller) =>
      PhaseScrollbar.resetOffset(context, controller);

  @override
  Widget build(BuildContext context) {
    return PhaseScrollbar(
      controller: controller,
      category: 'elite_mastery',
      thumbColor: thumbColor,
      child: child,
    );
  }
}
