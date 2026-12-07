import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';

/// Premium frosted-glass card with physically realistic blur and gradient overlay.
///
/// PERFORMANCE NOTE: [BackdropFilter] is Flutter's most expensive compositing
/// operation. Each active [GlassTile] adds a full-screen offscreen render target.
/// Avoid stacking more than 3–4 simultaneously on low-end devices.
/// Set [blur] to `0` to skip the filter entirely and fall back to a solid card
/// (useful for scroll lists or lower-performance targets).
class GlassTile extends StatelessWidget {
  final Widget child;
  final double? height;
  final double? width;
  final EdgeInsetsGeometry? padding;
  final BorderRadiusGeometry? borderRadius;
  final double? glassOpacity;
  final double? borderOpacity;

  /// Backdrop blur sigma. Set to `0` to disable [BackdropFilter] entirely.
  final double? blur;
  final Color? color;
  final Color? borderColor;
  final double? borderWidth;
  final bool usePremiumStyle;
  final bool showShadow;

  /// Explicit [BoxBorder]. If provided, [borderColor] and [borderWidth] are
  /// ignored to avoid conflicting decoration sources.
  final BoxBorder? border;

  const GlassTile({
    super.key,
    required this.child,
    this.height,
    this.width,
    this.padding,
    this.borderRadius,
    this.glassOpacity,
    this.borderOpacity,
    this.blur,
    this.color,
    this.borderColor,
    this.borderWidth,
    this.usePremiumStyle = true,
    this.showShadow = false,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Detect midnight variant: pure AMOLED black canvas in dark mode.
    final isMidnight =
        isDark && (theme.scaffoldBackgroundColor == Colors.black ||
                   theme.scaffoldBackgroundColor == AppColors.black ||
                   theme.scaffoldBackgroundColor.computeLuminance() == 0.0);

    final r = borderRadius ?? BorderRadius.circular(32.r);

    // PERF: Zero BackdropFilter by default for 60/120fps scrolling.
    // Callers only incur blur cost if they explicitly pass a positive blur > 0
    // (and even then, reduceMotion disables it).
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final sigma = reduceMotion ? 0.0 : (blur ?? 0.0);
    final hasBlur = sigma > 0;

    // In light mode with Option 2, legacy slate100 borders are too faint against pure white (#FFFFFF).
    // Automatically elevate them to AppTheme.borderLight (Slate 200) for crisp, visible hairline edges.
    final effectiveBorderColor = (!isDark && borderColor == AppColors.slate100)
        ? AppTheme.borderLight
        : borderColor;

    // border prop takes precedence; otherwise build from color/width fields.
    final resolvedBorder =
        border ??
        Border.all(
          color:
              effectiveBorderColor ??
              (isDark
                  ? (isMidnight
                        ? const Color(0x24FFFFFF)
                        : AppTheme.borderDark)
                  : AppTheme.borderLight),
          width: borderWidth ?? 1.0,
        );

    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        borderRadius: r,
        border: resolvedBorder,
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: isDark ? (isMidnight ? 0.7 : 0.25) : 0.06,
                  ),
                  blurRadius: usePremiumStyle ? 20 : 12,
                  spreadRadius: usePremiumStyle ? -2 : 0,
                  offset: const Offset(0, 8),
                ),
                if (usePremiumStyle && !isDark)
                  BoxShadow(
                    color: Colors.white.withValues(alpha: 0.3),
                    blurRadius: 8,
                    spreadRadius: -2,
                    offset: const Offset(-4, -4),
                  ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: r,
        child: Stack(
          children: [
            // 1. Frosted background (conditionally skip for performance)
            Positioned.fill(
              child: hasBlur
                  ? BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                      child: _GlassOverlay(
                        isDark: isDark,
                        isMidnight: isMidnight,
                        usePremiumStyle: usePremiumStyle,
                        color: color,
                        hasBlur: hasBlur,
                        glassOpacity: glassOpacity,
                      ),
                    )
                  : _GlassOverlay(
                      isDark: isDark,
                      isMidnight: isMidnight,
                      usePremiumStyle: usePremiumStyle,
                      color: color,
                      hasBlur: hasBlur,
                      glassOpacity: glassOpacity,
                    ),
            ),
            // 2. Content — isolated in its own repaint boundary so child
            //    repaints do not invalidate the expensive blur layer.
            RepaintBoundary(
              child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Internal overlay — separated to keep the main build method readable.
// ---------------------------------------------------------------------------

class _GlassOverlay extends StatelessWidget {
  final bool isDark;
  final bool isMidnight;
  final bool usePremiumStyle;
  final Color? color;
  final bool hasBlur;
  final double? glassOpacity;

  const _GlassOverlay({
    required this.isDark,
    required this.isMidnight,
    required this.usePremiumStyle,
    required this.color,
    required this.hasBlur,
    this.glassOpacity,
  });

  @override
  Widget build(BuildContext context) {
    final defaultDarkSurface = isMidnight
        ? AppColors.midnightSurface
        : AppTheme.cardDark;

    final isWhiteBased =
        color != null &&
        (color == Colors.white ||
            (color!.r > 0.85 && color!.g > 0.85 && color!.b > 0.85));

    if (!hasBlur) {
      final opacity = glassOpacity ?? 1.0;

      // Custom non-white color surface: subtle directional sheen tinted by `color`.
      if (color != null && !isWhiteBased) {
        final c = color!;
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.alphaBlend(
                  c.withValues(alpha: isDark ? 0.16 : 0.08),
                  isDark ? defaultDarkSurface : Colors.white,
                ).withValues(alpha: opacity),
                Color.alphaBlend(
                  c.withValues(alpha: isDark ? 0.06 : 0.02),
                  isDark ? defaultDarkSurface : Colors.white,
                ).withValues(alpha: opacity),
              ],
            ),
          ),
        );
      }

      // Default neutral surface: zero-blur GPU LinearGradient sheen for depth.
      if (isDark) {
        final colors = isMidnight
            ? const [Color(0xFF151922), Color(0xFF10131A), Color(0xFF0C0E14)]
            : const [Color(0xFF1A253C), Color(0xFF172136), Color(0xFF141D30)];
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: opacity < 1.0
                  ? colors.map((c) => c.withValues(alpha: opacity)).toList()
                  : colors,
              stops: const [0.0, 0.55, 1.0],
            ),
          ),
        );
      }

      return Container(color: Colors.white.withValues(alpha: opacity));
    }

    if (isDark) {
      final c = (color != null && !isWhiteBased)
          ? color!
          : null;
      return Container(
        decoration: BoxDecoration(
          gradient: usePremiumStyle
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: c != null
                      ? [
                          c.withValues(alpha: 0.35),
                          c.withValues(alpha: 0.20),
                          c.withValues(alpha: 0.10),
                        ]
                      : (isMidnight
                            ? const [
                                Color(0xFF141926),
                                Color(0xFF0B0F19),
                                Color(0xFF070A11),
                              ]
                            : const [
                                Color(0xFF1A2337),
                                Color(0xFF131A29),
                                Color(0xFF0D1422),
                              ]),
                  stops: const [0.0, 0.5, 1.0],
                )
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: c != null
                      ? [c.withValues(alpha: 0.25), c.withValues(alpha: 0.12)]
                      : (isMidnight
                            ? const [Color(0xFF101622), Color(0xFF0B0F19)]
                            : const [Color(0xFF1A2337), Color(0xFF131A29)]),
                ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        gradient: usePremiumStyle
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  (color ?? Colors.white).withValues(alpha: 0.80),
                  Colors.white.withValues(alpha: 0.40),
                  Colors.white.withValues(alpha: 0.20),
                ],
                stops: const [0.0, 0.5, 1.0],
              )
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  (color ?? Colors.white).withValues(alpha: 0.60),
                  Colors.white.withValues(alpha: 0.20),
                ],
              ),
      ),
    );
  }
}
