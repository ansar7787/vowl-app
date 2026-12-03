import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';

/// Standardized modal bottom-sheet frame for Vocabulary vault, peek, and
/// mini-quiz sheets: uniform max-height cap, top radius, drag handle, and
/// Android 3-button / gesture safe bottom insets.
class VocabularyBottomSheetFrame extends StatelessWidget {
  final double? maxHeightFraction;
  final double topRadius;
  final Color? backgroundColor;
  final Border? border;
  final List<BoxShadow>? boxShadow;
  final EdgeInsetsGeometry? padding;
  final double? bottomPaddingOverride;
  final bool includeKeyboardInset;
  final bool showDragHandle;
  final double dragHandleWidth;
  final Color? dragHandleColor;
  final double dragHandleBottomSpacing;
  final bool decorateSurface;
  final bool safeAreaTopFalse;
  final Widget child;

  const VocabularyBottomSheetFrame({
    super.key,
    this.maxHeightFraction = 0.85,
    this.topRadius = 24,
    this.backgroundColor,
    this.border,
    this.boxShadow,
    this.padding,
    this.bottomPaddingOverride,
    this.includeKeyboardInset = false,
    this.showDragHandle = true,
    this.dragHandleWidth = 40,
    this.dragHandleColor,
    this.dragHandleBottomSpacing = 12,
    this.decorateSurface = true,
    this.safeAreaTopFalse = false,
    required this.child,
  });

  /// Helper computing safe bottom padding honoring 3-button navigation bars
  /// and optional keyboard insets.
  static double safeBottomPadding(
    BuildContext context, {
    double minBase = 20,
    double extra = 16,
    bool includeKeyboardInset = false,
  }) {
    final mq = MediaQuery.of(context);
    final navInset = mq.viewPadding.bottom > 0
        ? mq.viewPadding.bottom
        : mq.padding.bottom;
    if (includeKeyboardInset && mq.viewInsets.bottom > 0) {
      return mq.viewInsets.bottom + extra.h;
    }
    return math.max(minBase, extra.h + navInset);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mq = MediaQuery.of(context);
    final resolvedBottom =
        bottomPaddingOverride ??
        safeBottomPadding(
          context,
          includeKeyboardInset: includeKeyboardInset,
        );
    final resolvedPadding =
        padding ?? EdgeInsets.fromLTRB(20.w, 12.h, 20.w, resolvedBottom);

    Widget content = child;
    if (showDragHandle) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: dragHandleWidth.w,
              height: 4.h,
              decoration: BoxDecoration(
                color:
                    dragHandleColor ??
                    (isDark ? AppColors.slate700 : AppColors.slate300),
                borderRadius: BorderRadius.circular(999.r),
              ),
            ),
          ),
          SizedBox(height: dragHandleBottomSpacing.h),
          Flexible(child: child),
        ],
      );
    }

    if (safeAreaTopFalse) {
      content = SafeArea(top: false, child: content);
    }

    if (decorateSurface) {
      content = Container(
        constraints: maxHeightFraction != null
            ? BoxConstraints(maxHeight: mq.size.height * maxHeightFraction!)
            : null,
        decoration: BoxDecoration(
          color: backgroundColor ?? (isDark ? AppColors.slate900 : Colors.white),
          borderRadius: BorderRadius.vertical(top: Radius.circular(topRadius.r)),
          border: border,
          boxShadow: boxShadow,
        ),
        padding: resolvedPadding,
        child: content,
      );
    } else {
      content = ConstrainedBox(
        constraints: maxHeightFraction != null
            ? BoxConstraints(maxHeight: mq.size.height * maxHeightFraction!)
            : const BoxConstraints(),
        child: Padding(padding: resolvedPadding, child: content),
      );
    }

    return content;
  }
}
