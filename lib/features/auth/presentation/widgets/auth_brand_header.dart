import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Minimalist, real-world mobile Auth header featuring only 2 visual elements:
/// the glossy Kit3 Owl badge and one crisp headline.
///
/// Highlights occurrences of `Vowl` inside [title] in Brand Indigo for instant
/// brand recognition without stacking separate brand rows or extra subtitles.
class AuthBrandHeader extends StatelessWidget {
  /// Concise single-line screen headline (e.g. "Sign in to Vowl").
  final String title;

  const AuthBrandHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;

    final brandColor = isDark ? AppColors.indigo400 : AppColors.indigo500;
    final titleColor = isDark ? Colors.white : AppColors.slate900;

    final badgeBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark
              ? AppColors.indigo950.withValues(alpha: 0.75)
              : AppColors.indigo50);
    final badgeBorder = isDark
        ? AppColors.indigo400.withValues(alpha: 0.28)
        : AppColors.indigo500.withValues(alpha: 0.20);

    return Hero(
      tag: 'auth_title',
      child: Material(
        color: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52.r,
              height: 52.r,
              padding: EdgeInsets.all(8.r),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: badgeBorder, width: 1.0),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.indigo500.withValues(
                      alpha: isDark ? 0.20 : 0.12,
                    ),
                    blurRadius: 16.r,
                    offset: Offset(0, 4.h),
                  ),
                ],
              ),
              child: Image.asset(
                'assets/images/vowl_logo.webp',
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
                      fontSize: 24.sp,
                      fontWeight: FontWeight.w900,
                      color: brandColor,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: 16.h),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text.rich(
                _buildStyledTitle(
                  title: title,
                  titleColor: titleColor,
                  brandColor: brandColor,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 25.sp,
                  fontWeight: FontWeight.w800,
                  color: titleColor,
                  letterSpacing: -0.5,
                  height: 1.15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  TextSpan _buildStyledTitle({
    required String title,
    required Color titleColor,
    required Color brandColor,
  }) {
    const brandToken = 'Vowl';
    final idx = title.indexOf(brandToken);
    if (idx == -1) {
      return TextSpan(
        text: title,
        style: TextStyle(color: titleColor),
      );
    }

    final prefix = title.substring(0, idx);
    final suffix = title.substring(idx + brandToken.length);
    return TextSpan(
      children: [
        if (prefix.isNotEmpty)
          TextSpan(
            text: prefix,
            style: TextStyle(color: titleColor),
          ),
        TextSpan(
          text: brandToken,
          style: TextStyle(color: brandColor, fontWeight: FontWeight.w900),
        ),
        if (suffix.isNotEmpty)
          TextSpan(
            text: suffix,
            style: TextStyle(color: titleColor),
          ),
      ],
    );
  }
}
