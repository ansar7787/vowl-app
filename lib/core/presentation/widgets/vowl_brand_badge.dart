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

/// Builds a [TextSpan] highlighting the `Vowl` brand token in [brandColor]
/// when present, keeping the surrounding text in [titleColor].
TextSpan buildVowlBrandTitleSpan({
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
