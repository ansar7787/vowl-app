import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/phases/phase_scrollbar.dart';

/// Shared Vocabulary-tinted interactive scrollbar wrapping phase and mastery
/// scrollable bodies.
///
/// Delegates to [PhaseScrollbar] with `category: 'vocabulary'`.
class VocabularyScrollbar extends StatelessWidget {
  final ScrollController? controller;
  final Widget child;

  const VocabularyScrollbar({
    super.key,
    this.controller,
    required this.child,
  });

  /// Resets [controller] back to top cleanly when advancing between items,
  /// honoring reduced-motion accessibility settings.
  static void resetOffset(BuildContext context, ScrollController controller) =>
      PhaseScrollbar.resetOffset(context, controller);

  @override
  Widget build(BuildContext context) {
    return PhaseScrollbar(
      controller: controller,
      category: 'vocabulary',
      child: child,
    );
  }
}
