import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';

/// Shared mode-aware surface and tactile bottom-lip helpers for Vowl's
/// Playful-Crisp 60/30/10 visual system (zero rainbow gradients).
class VowlTactileTokens {
  VowlTactileTokens._();

  /// Keycap-style neutral bottom lip color calibrated for Light, Dark,
  /// and Midnight AMOLED modes.
  static Color neutralLip(BuildContext context) {
    if (context.isMidnight) return const Color(0xFF161B26);
    if (context.isDark) return const Color(0xFF090C11);
    return const Color(0xFFD8E0EB);
  }

  /// Derives a rich solid bottom lip shade when a button/card uses a custom
  /// accent color (e.g., Indigo `#4F46E5` -> `#3730A3`).
  static Color deriveLipColor(Color base, {bool isDark = false}) {
    if (base.toARGB32() == AppColors.indigo600.toARGB32() ||
        base.toARGB32() == AppColors.indigo500.toARGB32()) {
      return isDark ? const Color(0xFF3730A3) : const Color(0xFF3730A3);
    }
    if (base.toARGB32() == AppColors.emerald500.toARGB32() ||
        base.toARGB32() == AppColors.emerald600.toARGB32()) {
      return const Color(0xFF047857);
    }
    if (base.toARGB32() == AppColors.gold.toARGB32()) {
      return AppColors.goldLip;
    }
    if (base.toARGB32() == AppColors.silverFill.toARGB32()) {
      return AppColors.silverLip;
    }
    if (base.toARGB32() == AppColors.bronze.toARGB32()) {
      return AppColors.bronzeLip;
    }
    if (base.toARGB32() == AppColors.amber500.toARGB32() ||
        base.toARGB32() == AppColors.amber600.toARGB32()) {
      return const Color(0xFFB45309);
    }
    final hsl = HSLColor.fromColor(base);
    return hsl
        .withLightness((hsl.lightness - 0.16).clamp(0.08, 0.72))
        .toColor();
  }

  /// Subtle ambient elevation shadow shared cleanly across all tactile cards.
  static List<BoxShadow> cardShadow(BuildContext context) {
    if (context.isMidnight) {
      return const [];
    }
    if (context.isDark) {
      return const [
        BoxShadow(
          color: Color(0x59000000),
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ];
    }
    return const [
      BoxShadow(
        color: Color(0x140F172A),
        blurRadius: 18,
        offset: Offset(0, 6),
      ),
    ];
  }
}

/// Crisp matte tactile card with subtle ambient elevation and a sleek `2.5px`
/// solid keycap bottom lip.
///
/// Interactive instances (`onTap != null`) physically depress cleanly by `1.5px`
/// without shifting external layout height, while honoring `VowlMotion.shouldReduceMotion`.
class VowlTactileCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? lipColor;
  final double lipThickness;
  final bool enableShadow;
  final String? semanticsLabel;

  const VowlTactileCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.margin,
    this.borderRadius,
    this.backgroundColor,
    this.borderColor,
    this.lipColor,
    this.lipThickness = 2.5,
    this.enableShadow = true,
    this.semanticsLabel,
  });

  @override
  State<VowlTactileCard> createState() => _VowlTactileCardState();
}

class _VowlTactileCardState extends State<VowlTactileCard> {
  bool _isPressed = false;
  DateTime? _lastTapTime;

  void _handleTap() {
    if (widget.onTap == null) return;
    final now = clock.now();
    if (_lastTapTime == null ||
        now.difference(_lastTapTime!) >= const Duration(milliseconds: 450)) {
      _lastTapTime = now;
      HapticFeedback.lightImpact();
      widget.onTap!();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final radius = widget.borderRadius ?? 20.r;
    final rawBg = widget.backgroundColor ?? tokens.surface;
    // Composite translucent colors over opaque tokens.surface so the underlying
    // bottom lip never bleeds dark ink through the card face.
    final bg = rawBg.a < 1.0 ? Color.alphaBlend(rawBg, tokens.surface) : rawBg;
    final border = widget.borderColor ?? tokens.border;
    final lip = widget.lipColor ?? VowlTactileTokens.neutralLip(context);
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final lipSize = widget.lipThickness.clamp(0.0, 6.0);
    final pressedTravel = lipSize >= 2.0 ? (lipSize - 1.0) : lipSize;
    final currentBottom = _isPressed ? (lipSize - pressedTravel) : lipSize;
    final currentTop = _isPressed ? pressedTravel : 0.0;

    final cardCore = AnimatedContainer(
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 70),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(top: currentTop),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: lip,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: widget.enableShadow
              ? VowlTactileTokens.cardShadow(context)
              : null,
        ),
        child: AnimatedPadding(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 70),
          curve: Curves.easeOut,
          padding: EdgeInsets.only(bottom: currentBottom),
          child: Container(
            padding: widget.padding ?? EdgeInsets.all(14.r),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: border, width: 1.2),
            ),
            child: widget.child,
          ),
        ),
      ),
    );

    final wrapped = widget.margin != null
        ? Padding(padding: widget.margin!, child: cardCore)
        : cardCore;

    if (widget.onTap == null) {
      return widget.semanticsLabel != null
          ? Semantics(label: widget.semanticsLabel, child: wrapped)
          : wrapped;
    }

    return Semantics(
      button: true,
      enabled: true,
      label: widget.semanticsLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) {
          if (mounted) setState(() => _isPressed = true);
        },
        onTapUp: (_) {
          if (mounted) setState(() => _isPressed = false);
        },
        onTapCancel: () {
          if (mounted) setState(() => _isPressed = false);
        },
        onTap: _handleTap,
        child: wrapped,
      ),
    );
  }
}

/// Chunky keycap 3D primary/secondary button with solid bottom lip (`3.5px`
/// default) that depresses smoothly (`2.5px`) on press — zero rainbow gradients.
class VowlTactileButton extends StatefulWidget {
  final Widget? child;
  final String? label;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Color? lipColor;
  final Color foregroundColor;
  final Color? borderColor;
  final double? borderRadius;
  final EdgeInsetsGeometry? padding;
  final double lipThickness;
  final bool expandWidth;
  final double? fontSize;

  const VowlTactileButton({
    super.key,
    this.child,
    this.label,
    this.icon,
    this.onTap,
    this.backgroundColor,
    this.lipColor,
    this.foregroundColor = Colors.white,
    this.borderColor,
    this.borderRadius,
    this.padding,
    this.lipThickness = 3.5,
    this.expandWidth = false,
    this.fontSize,
  }) : assert(
         child != null || label != null,
         'Provide either child or label for VowlTactileButton.',
       );

  @override
  State<VowlTactileButton> createState() => _VowlTactileButtonState();
}

class _VowlTactileButtonState extends State<VowlTactileButton> {
  bool _isPressed = false;
  DateTime? _lastTapTime;

  void _handleTap() {
    if (widget.onTap == null) return;
    final now = clock.now();
    if (_lastTapTime == null ||
        now.difference(_lastTapTime!) >= const Duration(milliseconds: 450)) {
      _lastTapTime = now;
      HapticFeedback.lightImpact();
      widget.onTap!();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final enabled = widget.onTap != null;
    final baseBg =
        widget.backgroundColor ??
        (isDark ? AppColors.indigo500 : AppColors.indigo600);
    final effectiveBg = enabled
        ? baseBg
        : baseBg.withValues(alpha: isDark ? 0.45 : 0.55);
    final effectiveLip =
        widget.lipColor ??
        VowlTactileTokens.deriveLipColor(effectiveBg, isDark: isDark);
    final radius = widget.borderRadius ?? 14.r;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final lipSize = widget.lipThickness.clamp(0.0, 6.0);
    final travel = (lipSize - 1.0).clamp(0.0, lipSize);
    final pressed = _isPressed && enabled;
    final currentBottom = pressed ? (lipSize - travel) : lipSize;
    final currentTop = pressed ? travel : 0.0;

    final innerContent =
        widget.child ??
        Row(
          mainAxisSize: widget.expandWidth
              ? MainAxisSize.max
              : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.icon != null) ...[
              Icon(widget.icon, color: widget.foregroundColor, size: 17.r),
              SizedBox(width: 6.w),
            ],
            Flexible(
              child: Text(
                widget.label!,
                textAlign: TextAlign.center,
                softWrap: true,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: widget.fontSize ?? 14.sp,
                  fontWeight: FontWeight.w800,
                  color: widget.foregroundColor,
                  letterSpacing: -0.1,
                ),
              ),
            ),
          ],
        );

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled
            ? (_) {
                if (mounted) setState(() => _isPressed = true);
              }
            : null,
        onTapUp: enabled
            ? (_) {
                if (mounted) setState(() => _isPressed = false);
              }
            : null,
        onTapCancel: enabled
            ? () {
                if (mounted) setState(() => _isPressed = false);
              }
            : null,
        onTap: enabled ? _handleTap : null,
        child: AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 65),
          curve: Curves.easeOut,
          width: widget.expandWidth ? double.infinity : null,
          padding: EdgeInsets.only(top: currentTop),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: effectiveLip,
              borderRadius: BorderRadius.circular(radius),
            ),
            child: AnimatedPadding(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 65),
              curve: Curves.easeOut,
              padding: EdgeInsets.only(bottom: currentBottom),
              child: Container(
                padding:
                    widget.padding ??
                    EdgeInsets.symmetric(horizontal: 14.w, vertical: 11.h),
                decoration: BoxDecoration(
                  color: effectiveBg,
                  borderRadius: BorderRadius.circular(radius),
                  border: widget.borderColor != null
                      ? Border.all(color: widget.borderColor!, width: 1.0)
                      : null,
                ),
                child: innerContent,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
