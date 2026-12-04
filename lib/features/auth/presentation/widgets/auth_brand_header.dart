import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/vowl_brand_badge.dart';
import 'package:vowl/core/theme/app_colors.dart';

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
    final brandColor = isDark ? AppColors.indigo400 : AppColors.indigo500;
    final titleColor = isDark ? Colors.white : AppColors.slate900;

    return Hero(
      tag: 'auth_title',
      child: Material(
        color: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const VowlBrandBadge(),
            SizedBox(height: 16.h),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text.rich(
                buildVowlBrandTitleSpan(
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
}
