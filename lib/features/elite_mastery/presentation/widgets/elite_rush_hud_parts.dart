import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';

/// Compact rounded badge pill shared across Elite Mastery Learn, Practice,
/// and Mastery HUD headers.
class EliteMetaPill extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;
  final Color? borderColor;
  final IconData? icon;
  final double? iconSize;
  final double iconSpacing;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final TextStyle? textStyle;
  final bool softWrap;
  final bool wrapInFlexible;

  const EliteMetaPill({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    this.borderColor,
    this.icon,
    this.iconSize,
    this.iconSpacing = 4,
    this.padding,
    this.borderRadius = 10,
    this.textStyle,
    this.softWrap = true,
    this.wrapInFlexible = true,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedTextStyle =
        textStyle ??
        TextStyle(
          fontFamily: 'Outfit',
          fontSize: 12.sp,
          fontWeight: FontWeight.w600,
          color: textColor,
        );

    final textWidget = Text(
      label,
      softWrap: softWrap,
      style: resolvedTextStyle,
    );

    return Container(
      padding: padding ?? EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(borderRadius.r),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: icon == null
          ? textWidget
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: iconSize ?? 14.sp, color: textColor),
                SizedBox(width: iconSpacing.w),
                if (wrapInFlexible) Flexible(child: textWidget) else textWidget,
              ],
            ),
    );
  }
}

/// Animated combo-streak flame pill shared across Elite Mastery HUDs,
/// honoring reduced-motion accessibility settings.
class EliteComboStreakBadge extends StatelessWidget {
  final int streak;
  final String label;
  final IconData icon;
  final double? iconSize;
  final Color backgroundColor;
  final Color borderColor;
  final Color foregroundColor;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final TextStyle? textStyle;
  final bool animateOnChange;
  final Duration animationDuration;
  final Offset beginScale;
  final Curve? animationCurve;

  const EliteComboStreakBadge({
    super.key,
    required this.streak,
    required this.label,
    this.icon = Icons.local_fire_department_rounded,
    this.iconSize,
    required this.backgroundColor,
    required this.borderColor,
    required this.foregroundColor,
    this.padding,
    this.borderRadius = 10,
    this.textStyle,
    this.animateOnChange = true,
    this.animationDuration = const Duration(milliseconds: 200),
    this.beginScale = const Offset(0.9, 0.9),
    this.animationCurve,
  });

  @override
  Widget build(BuildContext context) {
    final pill = EliteMetaPill(
      icon: icon,
      iconSize: iconSize,
      label: label,
      backgroundColor: backgroundColor,
      borderColor: borderColor,
      textColor: foregroundColor,
      padding: padding,
      borderRadius: borderRadius,
      textStyle: textStyle,
    );

    if (!animateOnChange || VowlMotion.shouldReduceMotion(context)) {
      return pill;
    }

    return pill
        .animate(key: ValueKey(streak))
        .scale(
          begin: beginScale,
          end: const Offset(1.0, 1.0),
          duration: animationDuration,
          curve: animationCurve ?? Curves.easeOut,
        );
  }
}

/// 48dp-accessible Normal/Slow (`1.0x` / `0.7x` or `Normal` / `Slow`) audio
/// speed toggle chip shared across Elite Mastery Learn & Practice phases.
class EliteSpeedToggleChip extends StatelessWidget {
  final bool isSlow;
  final VoidCallback onToggle;
  final String label;
  final String semanticLabel;
  final Color activeColor;
  final Color activeTextColor;
  final Color inactiveTextColor;
  final bool isDark;
  final IconData? icon;
  final EdgeInsetsGeometry? padding;
  final double? minWidth;
  final Color? inactiveBorderColor;
  final TextStyle? textStyle;

  const EliteSpeedToggleChip({
    super.key,
    required this.isSlow,
    required this.onToggle,
    required this.label,
    required this.semanticLabel,
    required this.activeColor,
    required this.activeTextColor,
    required this.inactiveTextColor,
    required this.isDark,
    this.icon,
    this.padding,
    this.minWidth,
    this.inactiveBorderColor,
    this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isSlow
        ? activeColor.withValues(alpha: 0.16)
        : (isDark ? AppColors.slate800 : AppColors.slate100);
    final border = isSlow
        ? activeColor
        : (inactiveBorderColor ??
              (isDark ? AppColors.slate700 : AppColors.slate300));
    final fg = isSlow ? activeTextColor : inactiveTextColor;

    return Semantics(
      button: true,
      label: semanticLabel,
      child: ScaleButton(
        onTap: onToggle,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: minWidth ?? 0,
            minHeight: 48,
          ),
          child: Container(
            padding:
                padding ??
                EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
            alignment: icon == null ? Alignment.center : null,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: border),
            ),
            child: icon == null
                ? Text(
                    label,
                    style:
                        textStyle ??
                        TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
                          color: fg,
                        ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 16.sp, color: fg),
                      SizedBox(width: 6.w),
                      Flexible(
                        child: Text(
                          label,
                          softWrap: true,
                          style:
                              textStyle ??
                              TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 12.5.sp,
                                fontWeight: FontWeight.w600,
                                color: inactiveTextColor,
                              ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
