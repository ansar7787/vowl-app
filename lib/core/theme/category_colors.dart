import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_colors.dart';

class _LocalPalette {
  _LocalPalette._();
  static const Color orange600 = Color(0xFFEA580C);
  static const Color orange50 = Color(0xFFFFF7ED);
  static const Color orange700 = Color(0xFFC2410C);
  static const Color white = Color(0xFFFFFFFF);
  static const Color pink600 = Color(0xFFDB2777);
  static const Color pink50 = Color(0xFFFDF2F8);
  static const Color pink800 = Color(0xFF9D174D);
  static const Color emerald600 = Color(0xFF059669);
  static const Color emerald50 = Color(0xFFECFDF5);
  static const Color emerald700 = Color(0xFF047857);
  static const Color indigo600 = Color(0xFF4F46E5);
  static const Color indigo50 = Color(0xFFEEF2FF);
  static const Color indigo800 = Color(0xFF3730A3);
  static const Color blue600 = Color(0xFF2563EB);
  static const Color blue50 = Color(0xFFEFF6FF);
  static const Color blue700 = Color(0xFF1D4ED8);
  static const Color purple600 = Color(0xFF9333EA);
  static const Color purple50 = Color(0xFFFAF5FF);
  static const Color purple700 = Color(0xFF7E22CE);
  static const Color cyan600 = Color(0xFF0891B2);
  static const Color cyan50 = Color(0xFFECFEFF);
  static const Color cyan700 = Color(0xFF0E7490);
  static const Color red600 = Color(0xFFDC2626);
  static const Color red50 = Color(0xFFFEF2F2);
  static const Color red700 = Color(0xFFB91C1C);
  static const Color amber600 = Color(0xFFD97706);
  static const Color amber50 = Color(0xFFFFFBEB);
  static const Color amber800 = Color(0xFFB45309);
}

/// Production category color token system for Vowl.
///
/// Audited 2026-12 for cross-app consistency, clean 360-degree hue separation,
/// WCAG contrast with pure white foregrounds on every filled surface, and
/// identical category identity across Light, Dark, and Midnight modes.
class CategoryColors {
  CategoryColors._(); // Non-instantiable.

  // ─── Speaking ─────────────────────────────────────────────────────
  /// Vibrant tangerine — vocal energy, warmth, expression.
  static const Color speaking = _LocalPalette.orange600;
  static const Color speakingLight = _LocalPalette.orange50;
  static const Color speakingDark = _LocalPalette.orange700;
  static const Color onSpeaking = _LocalPalette.white;

  // ─── Listening ────────────────────────────────────────────────────
  /// Deep rose — emotional receptivity, immersion, deep attention.
  static const Color listening = _LocalPalette.pink600;
  static const Color listeningLight = _LocalPalette.pink50;
  static const Color listeningDark = _LocalPalette.pink800;
  static const Color onListening = _LocalPalette.white;

  // ─── Reading ──────────────────────────────────────────────────────
  /// Forest green — growth, comprehension, steady progress.
  static const Color reading = _LocalPalette.emerald600;
  static const Color readingLight = _LocalPalette.emerald50;
  static const Color readingDark = _LocalPalette.emerald700;
  static const Color onReading = _LocalPalette.white;

  // ─── Writing ──────────────────────────────────────────────────────
  /// Fountain indigo — clarity, composition, cleanly separated from Vocabulary purple.
  static const Color writing = _LocalPalette.indigo600;
  static const Color writingLight = _LocalPalette.indigo50;
  static const Color writingDark = _LocalPalette.indigo800;
  static const Color onWriting = _LocalPalette.white;

  // ─── Grammar ──────────────────────────────────────────────────────
  /// True blue — structure, rules, precision, clarity.
  static const Color grammar = _LocalPalette.blue600;
  static const Color grammarLight = _LocalPalette.blue50;
  static const Color grammarDark = _LocalPalette.blue700;
  static const Color onGrammar = _LocalPalette.white;

  // ─── Vocabulary ───────────────────────────────────────────────────
  /// Royal violet — wisdom, discovery, intellectual depth.
  static const Color vocabulary = _LocalPalette.purple600;
  static const Color vocabularyLight = _LocalPalette.purple50;
  static const Color vocabularyDark = _LocalPalette.purple700;
  static const Color onVocabulary = _LocalPalette.white;

  // ─── Accent ───────────────────────────────────────────────────────
  /// Cyan-teal — sound clarity, precision, audio focus.
  static const Color accent = _LocalPalette.cyan600;
  static const Color accentLight = _LocalPalette.cyan50;
  static const Color accentDark = _LocalPalette.cyan700;
  static const Color onAccent = _LocalPalette.white;

  // ─── Roleplay ─────────────────────────────────────────────────────
  /// Theatre red — drama, performance, social scenarios.
  static const Color roleplay = _LocalPalette.red600;
  static const Color roleplayLight = _LocalPalette.red50;
  static const Color roleplayDark = _LocalPalette.red700;
  static const Color onRoleplay = _LocalPalette.white;

  // ─── Elite Mastery ────────────────────────────────────────────────
  /// Warm saffron amber-orange — distinct premium category identity (separate from 24k Gold).
  static const Color eliteMastery = _LocalPalette.amber600;
  static const Color eliteMasteryLight = _LocalPalette.amber50;
  static const Color eliteMasteryDark = _LocalPalette.amber800;
  static const Color onEliteMastery = _LocalPalette.white;

  // ─── Utility Methods ──────────────────────────────────────────────

  /// Returns the primary category color for [category].
  static Color forCategory(String category) {
    switch (category
        .trim()
        .toLowerCase()
        .replaceAll(' ', '')
        .replaceAll('_', '')) {
      case 'speaking':
        return speaking;
      case 'listening':
        return listening;
      case 'reading':
        return reading;
      case 'writing':
        return writing;
      case 'grammar':
        return grammar;
      case 'vocabulary':
        return vocabulary;
      case 'accent':
        return accent;
      case 'roleplay':
        return roleplay;
      case 'elitemastery':
        return eliteMastery;
      default:
        return grammar;
    }
  }

  /// Returns light tint (for light-mode backgrounds) for [category].
  static Color lightTint(String category) {
    switch (category
        .trim()
        .toLowerCase()
        .replaceAll(' ', '')
        .replaceAll('_', '')) {
      case 'speaking':
        return speakingLight;
      case 'listening':
        return listeningLight;
      case 'reading':
        return readingLight;
      case 'writing':
        return writingLight;
      case 'grammar':
        return grammarLight;
      case 'vocabulary':
        return vocabularyLight;
      case 'accent':
        return accentLight;
      case 'roleplay':
        return roleplayLight;
      case 'elitemastery':
        return eliteMasteryLight;
      default:
        return grammarLight;
    }
  }

  /// Returns dark variant (for dark-mode text or emphasis) for [category].
  static Color darkVariant(String category) {
    switch (category
        .trim()
        .toLowerCase()
        .replaceAll(' ', '')
        .replaceAll('_', '')) {
      case 'speaking':
        return speakingDark;
      case 'listening':
        return listeningDark;
      case 'reading':
        return readingDark;
      case 'writing':
        return writingDark;
      case 'grammar':
        return grammarDark;
      case 'vocabulary':
        return vocabularyDark;
      case 'accent':
        return accentDark;
      case 'roleplay':
        return roleplayDark;
      case 'elitemastery':
        return eliteMasteryDark;
      default:
        return grammarDark;
    }
  }

  /// Returns the canonical solid fill color for [category] (paired with [onColor] white).
  static Color fill(String category) => forCategory(category);

  /// Returns the canonical surface-readable text/border ink for [category].
  static Color ink(String category, {required bool isDark}) =>
      accessibleAccent(forCategory(category), isDark: isDark);

  /// Returns the appropriate text/icon color to place **on** the primary
  /// category surface (white across all categories, including Elite Mastery).
  static Color onColor(String category) {
    return _LocalPalette.white;
  }

  /// Returns a crisp, WCAG-AA readable jewel-tone accent for card borders,
  /// icons, progress bars, map paths, and text-on-surface in Light, Dark, and
  /// Midnight modes without washing out into chalky pastels (Dark) or dull
  /// murky tones (Light).
  static Color accessibleAccent(Color base, {required bool isDark}) {
    if (isDark) {
      switch (base.toARGB32()) {
        case 0xFFEA580C: // speaking
          return const Color(0xFFFF7D33);
        case 0xFFDB2777: // listening
          return const Color(0xFFF24E93);
        case 0xFF059669: // reading
          return const Color(0xFF1ED495);
        case 0xFF4F46E5: // writing
        case 0xFF7C3AED: // legacy writing
          return const Color(0xFF7B74FF);
        case 0xFF2563EB: // grammar
          return const Color(0xFF4D8FFF);
        case 0xFF9333EA: // vocabulary
          return const Color(0xFFB35CFF);
        case 0xFF0891B2: // accent
          return const Color(0xFF1CCBE0);
        case 0xFFDC2626: // roleplay
          return const Color(0xFFF04E4E);
        case 0xFFD97706: // eliteMastery (Premium Amber-Orange)
        case 0xFFF59E0B:
          return const Color(0xFFFFAE1F);
        case 0xFFF0AD00: // luminous 24k gold
        case 0xFFC89304:
          return AppColors.goldLight;
      }
      final hsl = HSLColor.fromColor(base);
      final targetLightness = math.max(hsl.lightness, 0.64).clamp(0.60, 0.72);
      final targetSaturation = hsl.saturation < 0.78
          ? 0.78
          : math.min(hsl.saturation, 0.90);
      return hsl
          .withLightness(targetLightness)
          .withSaturation(targetSaturation)
          .toColor();
    }

    if (base.toARGB32() == AppColors.gold.toARGB32()) {
      return AppColors.goldInk;
    }
    return base;
  }
}
