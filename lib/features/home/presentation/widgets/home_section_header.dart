import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/mesh_gradient_background.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_spacing.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

Color _accessibleHeaderAccent(Color color, bool isDark) {
  final hsl = HSLColor.fromColor(color);
  if (isDark) {
    return hsl
        .withLightness(hsl.lightness < 0.72 ? 0.72 : hsl.lightness)
        .withSaturation(hsl.saturation > 0.85 ? 0.85 : hsl.saturation)
        .toColor();
  }
  return hsl
      .withLightness(hsl.lightness > 0.36 ? 0.36 : hsl.lightness)
      .toColor();
}

/// Visual section header displaying a title, subtitle, indicator bar, and action CTA.
class HomeSectionHeader extends StatelessWidget {
  /// Primary header title text.
  final String title;

  /// Secondary subtitle or context text.
  final String subtitle;

  /// Accent color applied to the leading indicator bar.
  final Color categoryColor;

  /// Callback executed when the "See All" button is pressed.
  final VoidCallback? onSeeAll;

  /// Optional badge widget displayed adjacent to the title.
  final Widget? badge;

  /// Localization key for the section title.
  final String? localizedTitleKey;

  /// Localization key for the section subtitle.
  final String? localizedSubtitleKey;

  /// Creates a [HomeSectionHeader].
  const HomeSectionHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.categoryColor,
    this.onSeeAll,
    this.badge,
    this.localizedTitleKey,
    this.localizedSubtitleKey,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final pillAccent = _accessibleHeaderAccent(categoryColor, isDark);
    final contrastColor = MeshGradientBackground.getContrastColor(context);
    final secondaryColor = contrastColor.withValues(alpha: 0.65);
    final resolvedTitle = localizedTitleKey != null
        ? context.tr(localizedTitleKey!, fallback: title)
        : title;
    final resolvedSubtitle = localizedSubtitleKey != null
        ? context.tr(localizedSubtitleKey!, fallback: subtitle)
        : subtitle;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Premium vertical indicator
        Container(
          width: 4.w,
          height: 32.h,
          decoration: BoxDecoration(
            color: categoryColor,
            borderRadius: BorderRadius.circular(2.r),
            boxShadow: [
              BoxShadow(
                color: categoryColor.withValues(alpha: 0.3),
                blurRadius: 8,
                spreadRadius: 1,
              ),
            ],
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      resolvedTitle.toUpperCase(),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w900,
                        color: contrastColor,
                        letterSpacing: 1.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (badge != null) ...[SizedBox(width: 10.w), badge!],
                ],
              ),
              Text(
                resolvedSubtitle,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w600,
                  color: secondaryColor,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        if (onSeeAll != null)
          Semantics(
            button: true,
            label:
                '${context.tr('common.see_all', fallback: 'SEE ALL')} $resolvedTitle',
            child: ScaleButton(
              onTap: onSeeAll,
              child: Container(
                // Outer box only ENLARGES the tappable area to the 48dp
                // accessibility minimum; it paints nothing itself, so the
                // visible pill below keeps its original compact size.
                constraints: BoxConstraints(minWidth: 48.r, minHeight: 48.r),
                alignment: Alignment.center,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: categoryColor.withValues(alpha: isDark ? 0.14 : 0.10),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: pillAccent.withValues(alpha: isDark ? 0.32 : 0.22),
                    ),
                  ),
                  child: ExcludeSemantics(
                    child: Text(
                      context.tr('common.see_all', fallback: 'SEE ALL'),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 10.5.sp,
                        fontWeight: FontWeight.w900,
                        color: pillAccent,
                        letterSpacing: 0.8,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Renders a sliver wrapper around [HomeSectionHeader] for custom scroll views.
class HomeSliverSectionHeader extends StatelessWidget {
  /// The section header title text.
  final String title;

  /// The descriptive subtitle text.
  final String subtitle;

  /// The category theme color for the accent bar and icon.
  final Color categoryColor;

  /// Optional callback invoked when tapping the see-all action.
  final VoidCallback? onSeeAll;

  /// Creates a [HomeSliverSectionHeader] widget.
  const HomeSliverSectionHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.categoryColor,
    this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.screen),
      sliver: SliverToBoxAdapter(
        child: Column(
          children: [
            SizedBox(height: 24.h),
            HomeSectionHeader(
              title: title,
              subtitle: subtitle,
              categoryColor: categoryColor,
              onSeeAll: onSeeAll,
            ),
            SizedBox(height: 16.h),
          ],
        ),
      ),
    );
  }
}
