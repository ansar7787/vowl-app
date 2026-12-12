import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';
import 'package:vowl/features/elite_mastery/presentation/utils/elite_phase_helper.dart';

/// Flat, zero-gradient, zero-glow surface and typography helpers scoped to Idiom Match,
/// unified around [CategoryColors.eliteMastery].
class IdiomSurfaceStyle {
  IdiomSurfaceStyle._();

  static Color categoryAccent(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    return CategoryColors.accessibleAccent(
      CategoryColors.eliteMastery,
      isDark: dark,
    );
  }

  static Color categoryTextInk(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    return dark
        ? CategoryColors.accessibleAccent(
            CategoryColors.eliteMastery,
            isDark: true,
          )
        : CategoryColors.eliteMasteryDark;
  }

  static Color onCategorySolid(BuildContext context) =>
      ElitePhaseHelper.isDark(context)
      ? CategoryColors.onEliteMastery
      : Colors.white;

  static Color cardBg(BuildContext context) {
    final dark = ElitePhaseHelper.isDark(context);
    if (!dark) return Colors.white;
    final isMidnight =
        Theme.of(context).scaffoldBackgroundColor == Colors.black;
    return isMidnight ? AppColors.midnightSurface : AppColors.slate900;
  }

  static BoxDecoration flatCard(
    BuildContext context, {
    Color? borderColor,
    double borderWidth = 1.2,
    double radius = 16,
    Color? fillColor,
  }) {
    final dark = ElitePhaseHelper.isDark(context);
    return BoxDecoration(
      color: fillColor ?? cardBg(context),
      borderRadius: BorderRadius.circular(radius.r),
      border: Border.all(
        color: borderColor ?? (dark ? AppColors.slate700 : AppColors.slate200),
        width: borderWidth,
      ),
    );
  }

  static TextStyle eyebrowStyle(Color color) => TextStyle(
    fontFamily: 'Outfit',
    fontSize: 12.sp,
    fontWeight: FontWeight.w600,
    color: color,
    letterSpacing: 0.2,
  );

  static TextStyle bodyStyle(Color color) => TextStyle(
    fontFamily: 'Outfit',
    fontSize: 14.5.sp,
    fontWeight: FontWeight.w400,
    color: color,
    height: 1.45,
  );
}
