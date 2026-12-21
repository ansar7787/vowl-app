import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/themes/level_theme_helper.dart';

/// Visual theme tokens and adaptive brightness flags resolved once for
/// Elite Mastery screens (mirroring `VocabLevelTheme`).
@immutable
class EliteLevelTheme {
  final Color primaryColor;
  final List<Color> backgroundColors;
  final bool isDark;
  final bool isMidnight;
  final ThemeResult source;

  const EliteLevelTheme({
    required this.primaryColor,
    required this.backgroundColors,
    required this.isDark,
    required this.isMidnight,
    required this.source,
  });

  /// Resolves the Elite Mastery [ThemeResult] and adaptive Light/Dark/Midnight
  /// flags for [gameTypeName] at [level].
  factory EliteLevelTheme.of(
    BuildContext context,
    String gameTypeName, {
    required int level,
  }) {
    final themeData = Theme.of(context);
    final isDark = themeData.brightness == Brightness.dark;
    final isMidnight = isDark && themeData.scaffoldBackgroundColor == Colors.black;
    final raw = LevelThemeHelper.getTheme(
      gameTypeName,
      level: level,
      isDark: isDark,
      isMidnight: isMidnight,
    );
    return EliteLevelTheme(
      primaryColor: raw.primaryColor,
      backgroundColors: raw.backgroundColors,
      isDark: isDark,
      isMidnight: isMidnight,
      source: raw,
    );
  }
}
