import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Shared glossy Kit3 Owl badge used across authentication and setup screens
/// for a cohesive visual identity in Light, Dark, and Midnight modes.
class VowlBrandBadge extends StatelessWidget {
  final double? size;

  const VowlBrandBadge({super.key, this.size});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;

    final brandColor = isDark ? AppColors.indigo400 : AppColors.indigo500;
    final badgeBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark
              ? AppColors.indigo950.withValues(alpha: 0.75)
              : AppColors.indigo50);
    final badgeBorder = isDark
        ? AppColors.indigo400.withValues(alpha: 0.28)
        : AppColors.indigo500.withValues(alpha: 0.20);
    final badgeSize = size ?? 52.r;

    return Container(
      width: badgeSize,
      height: badgeSize,
      padding: EdgeInsets.all(badgeSize * (8.0 / 52.0)),
      decoration: BoxDecoration(
        color: badgeBg,
        borderRadius: BorderRadius.circular(badgeSize * (16.0 / 52.0)),
        border: Border.all(color: badgeBorder, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: AppColors.indigo500.withValues(alpha: isDark ? 0.20 : 0.12),
            blurRadius: 16.r,
            offset: Offset(0, 4.h),
          ),
        ],
      ),
      child: Image.asset(
        'assets/images/vowl_logo.webp',
        cacheWidth: 192,
        cacheHeight: 192,
        fit: BoxFit.contain,
        semanticLabel: context.tr(
          'auth.brand_logo_label',
          fallback: 'Vowl logo',
        ),
        errorBuilder: (_, _, _) => Center(
          child: Text(
            'V',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: badgeSize * 0.46,
              fontWeight: FontWeight.w900,
              color: brandColor,
            ),
          ),
        ),
      ),
    );
  }
}

/// Unified side-by-side brand header (`[ 🦉 ] Vowl` + single-line/wrapping
/// screen prompt) shared across Welcome Setup and Auth screens.
class VowlBrandHeader extends StatelessWidget {
  /// Concise screen prompt shown below the brand lockup.
  final String subtitle;

  /// Square badge size in logical pixels before `.r` scaling.
  final double badgeSize;

  const VowlBrandHeader({
    super.key,
    required this.subtitle,
    this.badgeSize = 42,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final brandColor = isDark ? AppColors.indigo400 : AppColors.indigo500;
    final subtitleColor = isDark
        ? Colors.white.withValues(alpha: 0.72)
        : AppColors.slate600;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Keep the Latin `[ 🦉 ] Vowl` lockup in LTR reading order even in RTL UIs.
            Directionality(
              textDirection: TextDirection.ltr,
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10.w,
                runSpacing: 6.h,
                children: [
                  VowlBrandBadge(size: badgeSize.r),
                  Text(
                    'Vowl',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 25.sp,
                      fontWeight: FontWeight.w900,
                      color: brandColor,
                      letterSpacing: -0.5,
                      height: 1.0,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
                height: 1.35,
                color: subtitleColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
