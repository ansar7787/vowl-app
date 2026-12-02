import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';

/// Design tokens, pacing constants, and asset paths for the Academic Word game.
abstract final class AcademicWordConstants {
  static const String gameType = 'academicWord';
  static const String category = 'vocabulary';

  /// Total seconds allocated per Mastery quest in Peer Review Blitz.
  static const int masterySecondsPerQuest = 25;

  /// Streak count required to activate a 2x / 3x combo multiplier badge.
  static const int streakTier2 = 2;
  static const int streakTier3 = 3;

  /// Standard horizontal page margin matching Vowl layout guidelines.
  static const double horizontalPadding = 16.0;

  /// Minimum interactive touch target dimension for accessibility (48dp).
  static const double minTouchTarget = 48.0;

  static String learnAssetPath(int level) {
    final batchIndex = ((level - 1) ~/ 10) + 1;
    final startLevel = (batchIndex - 1) * 10 + 1;
    final endLevel = batchIndex * 10;
    return 'assets/curriculum/vocabulary/academicWord_learn_${startLevel}_$endLevel.json';
  }

  static String practiceAssetPath(int level) {
    final batchIndex = ((level - 1) ~/ 10) + 1;
    final startLevel = (batchIndex - 1) * 10 + 1;
    final endLevel = batchIndex * 10;
    return 'assets/curriculum/vocabulary/academicWord_practice_${startLevel}_$endLevel.json';
  }
}

/// Color helpers scoped to Academic Word phases.
abstract final class AcademicWordPalette {
  static const Color validEmerald = AppColors.emerald500;
  static const Color flawRose = AppColors.rose500;
  static const Color cautionAmber = AppColors.amber500;
  static const Color infoIndigo = AppColors.indigo500;

  static Color cardSurface(bool isDark) =>
      isDark ? AppColors.slate900 : Colors.white;

  static Color cardSubSurface(bool isDark) =>
      isDark ? AppColors.slate800 : AppColors.slate50;

  static Color cardBorder(bool isDark) =>
      isDark ? AppColors.slate700 : AppColors.slate200;

  static Color primaryText(bool isDark) =>
      isDark ? Colors.white : AppColors.slate900;

  static Color secondaryText(bool isDark) =>
      isDark ? AppColors.slate300 : AppColors.slate600;
}

/// Standardized card radii & border widths across Learn, Practice, and Mastery.
abstract final class AcademicWordSpace {
  static const double cardRadius = 16.0;
  static const double tileRadius = 12.0;
  static const double pillRadius = 8.0;
  static const double borderIdle = 1.2;
  static const double borderActive = 1.8;
}

/// Consistent, balanced type hierarchy (zero micro 9-10sp shouting ALL-CAPS).
abstract final class AcademicWordType {
  static TextStyle heroWord(Color color) => TextStyle(
    fontFamily: 'Outfit',
    fontSize: 26.sp,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.3,
    color: color,
  );

  static TextStyle heading(Color color) => TextStyle(
    fontFamily: 'Outfit',
    fontSize: 16.sp,
    fontWeight: FontWeight.w600,
    height: 1.35,
    color: color,
  );

  static TextStyle body(Color color, {FontStyle style = FontStyle.normal}) =>
      TextStyle(
        fontFamily: 'Outfit',
        fontSize: 14.5.sp,
        fontWeight: FontWeight.w500,
        fontStyle: style,
        height: 1.45,
        color: color,
      );

  static TextStyle button(Color color) => TextStyle(
    fontFamily: 'Outfit',
    fontSize: 14.5.sp,
    fontWeight: FontWeight.w600,
    color: color,
  );

  static TextStyle caption(Color color) => TextStyle(
    fontFamily: 'Outfit',
    fontSize: 12.5.sp,
    fontWeight: FontWeight.w500,
    height: 1.35,
    color: color,
  );

  static TextStyle label(Color color) => TextStyle(
    fontFamily: 'Outfit',
    fontSize: 11.5.sp,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
    color: color,
  );
}
