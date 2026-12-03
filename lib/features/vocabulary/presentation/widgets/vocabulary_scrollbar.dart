import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/game_scrollbar.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';

/// Shared Vocabulary-tinted interactive scrollbar wrapping phase and mastery
/// scrollable bodies with a consistent thumb color and thickness.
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
  static void resetOffset(BuildContext context, ScrollController controller) {
    if (!controller.hasClients) return;
    if (VowlMotion.shouldReduceMotion(context)) {
      controller.jumpTo(0);
    } else {
      controller.animateTo(
        0,
        duration: VowlMotion.fast,
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GameScrollbar(
      controller: controller,
      thumbColor: CategoryColors.forCategory('vocabulary').withValues(alpha: 0.55),
      thickness: 3.5.w,
      child: child,
    );
  }
}
