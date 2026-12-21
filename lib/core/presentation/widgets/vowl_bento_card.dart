import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';

/// Clean-White Swiss Bento surface card with crisp `1px` hairline border,
/// zero bottom keycap lip, zero gradients, and zero BackdropFilter overhead.
class VowlBentoCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderWidth;
  final bool clipContent;
  final String? semanticsLabel;

  const VowlBentoCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.margin,
    this.borderRadius = 18.0,
    this.backgroundColor,
    this.borderColor,
    this.borderWidth = 1.0,
    this.clipContent = true,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final rawBg = backgroundColor ?? tokens.surface;
    final bg = rawBg.a < 1.0 ? Color.alphaBlend(rawBg, tokens.surface) : rawBg;
    final resolvedBorder = borderColor ?? tokens.border;
    final radius = BorderRadius.circular(borderRadius);

    Widget content = padding != null
        ? Padding(padding: padding!, child: child)
        : child;

    if (onTap != null) {
      content = Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: content,
        ),
      );
    }

    final card = Container(
      margin: margin,
      clipBehavior: clipContent ? Clip.antiAlias : Clip.none,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: resolvedBorder, width: borderWidth),
      ),
      child: content,
    );

    if (onTap == null) {
      return semanticsLabel != null
          ? Semantics(label: semanticsLabel, child: card)
          : card;
    }

    return Semantics(
      button: true,
      enabled: true,
      label: semanticsLabel,
      child: card,
    );
  }
}

/// Clean flat Swiss Bento primary/secondary CTA button with `48dp` minimum
/// touch height, `softWrap` label safety (zero ellipsis), and zero gradients.
class VowlBentoButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Color? borderColor;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final bool expandWidth;
  final double minHeight;
  final Widget? loadingChild;

  const VowlBentoButton({
    super.key,
    required this.label,
    this.onTap,
    this.leadingIcon,
    this.trailingIcon,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
    this.borderRadius = 12.0,
    this.padding,
    this.expandWidth = true,
    this.minHeight = 48.0,
    this.loadingChild,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final textTheme = Theme.of(context).textTheme;
    final enabled = onTap != null;
    final baseBg =
        backgroundColor ??
        (isDark ? AppColors.indigo500 : AppColors.indigo600);
    final effectiveBg = enabled
        ? baseBg
        : baseBg.withValues(alpha: isDark ? 0.45 : 0.55);
    final fg = foregroundColor ?? Colors.white;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);

    final inner = loadingChild ??
        Row(
          mainAxisSize: expandWidth ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: leadingIcon == null && trailingIcon != null && expandWidth
              ? MainAxisAlignment.spaceBetween
              : MainAxisAlignment.center,
          children: [
            if (leadingIcon != null) ...[
              Icon(leadingIcon, size: 18, color: fg),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                textAlign:
                    leadingIcon == null && trailingIcon != null && expandWidth
                    ? TextAlign.start
                    : TextAlign.center,
                softWrap: true,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: fg,
                  letterSpacing: -0.1,
                ),
              ),
            ),
            if (trailingIcon != null) ...[
              const SizedBox(width: 8),
              Icon(trailingIcon, size: 18, color: fg),
            ],
          ],
        );

    final buttonBox = Container(
      width: expandWidth ? double.infinity : null,
      constraints: BoxConstraints(minWidth: 48, minHeight: minHeight),
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: effectiveBg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 1.0)
            : null,
      ),
      child: inner,
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: ScaleButton(
        onTap: onTap,
        scaleDown: reduceMotion ? 1.0 : 0.97,
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 90),
        child: buttonBox,
      ),
    );
  }
}

/// Crisp segmented Swiss progress bar (zero gradients, zero animations overhead).
class VowlSegmentedBar extends StatelessWidget {
  final double progress;
  final int segments;
  final Color activeColor;
  final Color? trackColor;
  final double height;
  final double gap;
  final double radius;
  final String? semanticsLabel;

  const VowlSegmentedBar({
    super.key,
    required this.progress,
    this.segments = 10,
    required this.activeColor,
    this.trackColor,
    this.height = 7.0,
    this.gap = 3.0,
    this.radius = 2.5,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final safeCount = segments.clamp(2, 20);
    final clamped = progress.clamp(0.0, 1.0);
    final filledCount = clamped <= 0.0
        ? 0
        : (clamped * safeCount).round().clamp(1, safeCount);
    final inactive = trackColor ?? tokens.surfaceVariant;

    return Semantics(
      label: semanticsLabel,
      value: '${(clamped * 100).round()}%',
      child: Row(
        children: [
          for (int i = 0; i < safeCount; i++) ...[
            if (i > 0) SizedBox(width: gap),
            Expanded(
              child: Container(
                height: height,
                decoration: BoxDecoration(color: i < filledCount ? activeColor : inactive, borderRadius: BorderRadius.circular(radius)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Clean single-track Swiss Bento progress bar (zero mystery multi-segment dashes,
/// true `0%` renders an empty track with zero fake colored stub, zero gradients).
class VowlProgressBar extends StatelessWidget {
  final double progress;
  final Color activeColor;
  final Color? trackColor;
  final double height;
  final String? semanticsLabel;

  const VowlProgressBar({
    super.key,
    required this.progress,
    required this.activeColor,
    this.trackColor,
    this.height = 6.0,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final clamped = progress.clamp(0.0, 1.0);
    final radius = BorderRadius.circular(height / 2);

    return Semantics(
      label: semanticsLabel,
      value: '${(clamped * 100).round()}%',
      child: ClipRRect(
        borderRadius: radius,
        child: Container(
          height: height,
          width: double.infinity,
          color: trackColor ?? tokens.surfaceVariant,
          child: clamped > 0.0
              ? FractionallySizedBox(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: clamped.clamp(0.02, 1.0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: activeColor,
                      borderRadius: radius,
                    ),
                  ),
                )
              : null,
        ),
      ),
    );
  }
}
