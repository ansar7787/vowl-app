import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Visually consistent, static brand header shared across Auth screens
/// (Login, Sign Up, and Forgot Password).
///
/// Pairs Vowl's glossy Kit3 Owl mark inside an optical-weight-matched container
/// with Brand Indigo typography, crisp screen title, and calm subtitle—free of
/// focus-triggered text jumps or unnecessary widget rebuilds.
class AuthBrandHeader extends StatelessWidget {
  /// Primary screen heading (e.g. "Welcome back").
  final String title;

  /// Calm static 1-line supporting subtitle beneath [title].
  final String subtitle;

  const AuthBrandHeader({
    super.key,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;

    final brandColor = isDark ? AppColors.indigo400 : AppColors.indigo500;
    final titleColor = isDark ? Colors.white : AppColors.slate900;
    final subtitleColor = isDark ? AppColors.slate400 : AppColors.slate500;

    final badgeBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark
              ? AppColors.indigo950.withValues(alpha: 0.75)
              : AppColors.indigo50);
    final badgeBorder = isDark
        ? AppColors.indigo400.withValues(alpha: 0.28)
        : AppColors.indigo500.withValues(alpha: 0.20);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Hero(
          tag: 'auth_title',
          child: Material(
            color: Colors.transparent,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 36.r,
                  height: 36.r,
                  padding: EdgeInsets.all(5.r),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(11.r),
                    border: Border.all(color: badgeBorder, width: 1.0),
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
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w900,
                          color: brandColor,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 9.w),
                Text(
                  'Vowl',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 26.sp,
                    fontWeight: FontWeight.w900,
                    color: brandColor,
                    letterSpacing: -0.6,
                    height: 1.0,
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 18.h),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 25.sp,
            fontWeight: FontWeight.w800,
            color: titleColor,
            letterSpacing: -0.5,
            height: 1.2,
          ),
        ),
        SizedBox(height: 6.h),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 14.sp,
            fontWeight: FontWeight.w500,
            color: subtitleColor,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}
