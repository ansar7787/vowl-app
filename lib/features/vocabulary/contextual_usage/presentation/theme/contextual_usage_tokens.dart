import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';

/// Unified typography, border, and spacing tokens for Contextual Usage screens.
///
/// Keeps text hierarchy balanced (12/14/16/17sp, weights w500–w700) and
/// card geometry consistent across Learn, Practice, and Mastery.
class ContextualUsageTokens {
  ContextualUsageTokens._();

  static const String fontFamily = 'Outfit';

  // Surface radii & padding
  static double get cardRadius => 16.r;
  static double get innerRadius => 12.r;
  static double get tagRadius => 8.r;
  static EdgeInsets get cardPadding => EdgeInsets.all(16.w);
  static EdgeInsets get innerPadding =>
      EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h);

  // Consistent 4-tier typographic scale (no micro <12sp or heavy w800)
  static TextStyle label(Color color, {FontWeight weight = FontWeight.w600}) =>
      TextStyle(
        fontFamily: fontFamily,
        fontSize: 12.sp,
        height: 1.3,
        fontWeight: weight,
        color: color,
      );

  static TextStyle body(Color color, {FontWeight weight = FontWeight.w500}) =>
      TextStyle(
        fontFamily: fontFamily,
        fontSize: 14.sp,
        height: 1.45,
        fontWeight: weight,
        color: color,
      );

  static TextStyle title(Color color, {FontWeight weight = FontWeight.w700}) =>
      TextStyle(
        fontFamily: fontFamily,
        fontSize: 16.sp,
        height: 1.35,
        fontWeight: weight,
        color: color,
      );

  static TextStyle pairTitle(Color color) => TextStyle(
    fontFamily: fontFamily,
    fontSize: 17.sp,
    height: 1.3,
    fontWeight: FontWeight.w700,
    color: color,
  );

  static TextStyle prompt(bool isDark, {FontWeight weight = FontWeight.w500}) =>
      TextStyle(
        fontFamily: fontFamily,
        fontSize: 17.sp,
        height: 1.5,
        fontWeight: weight,
        color: isDark ? Colors.white : AppColors.slate900,
      );

  static Color cardSurface(bool isDark) =>
      isDark ? AppColors.slate900 : Colors.white;

  static Color innerSurface(bool isDark) =>
      isDark ? AppColors.slate800.withValues(alpha: 0.65) : AppColors.slate50;

  static Color borderNeutral(bool isDark) =>
      isDark ? AppColors.slate700 : AppColors.slate200;

  static Color mutedText(bool isDark) =>
      isDark ? AppColors.slate400 : AppColors.slate600;
}
