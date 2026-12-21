import 'package:flutter/material.dart';

/// Canonical Vowl Warm Gold Ceramic Porcelain egg palette for Light (`#FFFFFF`),
/// Dark (`#111318`), and Midnight (`#000000`) surfaces.
@immutable
class EggPorcelainPalette {
  final Color shellTop;
  final Color shellBottom;
  final Color wingCol;
  final Color outline;
  final Color groove;
  final Color bevel;
  final Color lidColor;
  final Color highlight;

  const EggPorcelainPalette({
    required this.shellTop,
    required this.shellBottom,
    required this.wingCol,
    required this.outline,
    required this.groove,
    required this.bevel,
    required this.lidColor,
    required this.highlight,
  });

  /// Resolves the single unified soft-tinted Warm Gold Porcelain palette.
  static EggPorcelainPalette resolve({
    required bool isDark,
    required bool isMidnight,
  }) {
    if (!isDark) {
      return const EggPorcelainPalette(
        shellTop: Color(0xFFFFF8E7),
        shellBottom: Color(0xFFFDE68A),
        wingCol: Color(0xFFFCD34D),
        outline: Color(0xFFE5B869),
        groove: Color(0xFFC48B3B),
        bevel: Color(0xFFFFFDF7),
        lidColor: Color(0xFFB87A2B),
        highlight: Color(0xFFFFFFFF),
      );
    }

    return EggPorcelainPalette(
      shellTop: isMidnight ? const Color(0xFF241E14) : const Color(0xFF2D2518),
      shellBottom:
          isMidnight ? const Color(0xFF17130C) : const Color(0xFF201A10),
      wingCol: const Color(0xFF78521A),
      outline: const Color(0xFF8A6A35),
      groove: const Color(0xFF59421D),
      bevel: const Color(0xFFC49B54).withValues(alpha: 0.45),
      lidColor: const Color(0xFFD4A459),
      highlight: Colors.white.withValues(alpha: 0.22),
    );
  }
}
