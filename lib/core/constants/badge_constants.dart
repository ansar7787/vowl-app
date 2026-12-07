import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_colors.dart';

class _LocalPalette {
  _LocalPalette._();
  static const Color colorCd7f32 = Color(0xFFCD7F32);
  static const Color color9A3412 = Color(0xFF9A3412);
  static const Color color22d3ee = Color(0xFF22D3EE);
  static const Color color0E7490 = Color(0xFF0E7490);
  static const Color color3b82f6 = Color(0xFF3B82F6);
  static const Color color1D4ED8 = Color(0xFF1D4ED8);
}

/// Represents the data model and metadata configuration for a gamified level milestone badge.
@immutable
class BadgeData {
  /// Unique identifier of the badge.
  final String id;

  /// Translation key for the badge's display name (NOT literal display
  /// text - this is a compile-time const class with no BuildContext
  /// available, so it can't resolve translations itself). Resolve with
  /// `context.tr(badge.nameKey)` at the point of display.
  final String nameKey;

  /// Fallback English title when localization is unavailable.
  final String fallbackTitle;

  /// Visual Icon representing the trophy/achievement tier.
  final IconData icon;

  /// Primary hex color representing the badge's tier (e.g. Bronze, Silver, Gold).
  final Color color;

  /// High-contrast jewel color suitable for Light mode icons and text.
  final Color lightInkColor;

  /// Bright high-contrast jewel color suitable for Dark/Midnight mode icons and text.
  final Color darkInkColor;

  /// The minimum user level milestone required to unlock/claim this badge.
  final int? minLevel;

  const BadgeData({
    required this.id,
    required this.nameKey,
    required this.fallbackTitle,
    required this.icon,
    required this.color,
    required this.lightInkColor,
    required this.darkInkColor,
    this.minLevel,
  });

  /// Coin reward granted when claiming this milestone on Adventure Level.
  int get coinReward => (minLevel ?? 0) * 25;

  /// Resolves an accessible jewel accent against [isDark] card surfaces.
  Color accessibleInk({required bool isDark}) =>
      isDark ? darkInkColor : lightInkColor;
}

/// Namespace for milestone progression and badge metadata constants.
///
/// Progression thresholds are calibrated against Vowl's real XP economy
/// (`250 XP` per user level, `~5 XP` per unique completed game level, and
/// `200` levels across 100 games -> `Lvl 401` natural curriculum cap) and
/// align with the top Adventure Mastery Perk at Level `200`.
@immutable
abstract class BadgeConstants {
  // Private constructor to prevent instantiation.
  const BadgeConstants._();

  /// Static collection of all curriculum milestone badges available in the app.
  static const List<BadgeData> badges = [
    BadgeData(
      id: 'bronze_wings',
      nameKey: 'badges.bronze_wings',
      fallbackTitle: 'Bronze Wings',
      icon: LucideIcons.feather,
      color: _LocalPalette.colorCd7f32,
      lightInkColor: _LocalPalette.color9A3412,
      darkInkColor: Color(0xFFFB923C),
      minLevel: 3,
    ),
    BadgeData(
      id: 'silver_vanguard',
      nameKey: 'badges.silver_vanguard',
      fallbackTitle: 'Silver Vanguard',
      icon: LucideIcons.shield,
      color: AppColors.slate400,
      lightInkColor: AppColors.slate700,
      darkInkColor: AppColors.slate200,
      minLevel: 8,
    ),
    BadgeData(
      id: 'gold_legend',
      nameKey: 'badges.gold_legend',
      fallbackTitle: 'Gold Legend',
      icon: LucideIcons.sparkles,
      color: AppColors.amber400,
      lightInkColor: AppColors.goldSolid,
      darkInkColor: AppColors.goldLight,
      minLevel: 15,
    ),
    BadgeData(
      id: 'platinum_master',
      nameKey: 'badges.platinum_master',
      fallbackTitle: 'Platinum Master',
      icon: LucideIcons.trophy,
      color: _LocalPalette.color22d3ee,
      lightInkColor: _LocalPalette.color0E7490,
      darkInkColor: Color(0xFF67E8F9),
      minLevel: 30,
    ),
    BadgeData(
      id: 'emerald_elite',
      nameKey: 'badges.emerald_elite',
      fallbackTitle: 'Emerald Elite',
      icon: LucideIcons.gem,
      color: AppColors.emerald500,
      lightInkColor: Color(0xFF047857),
      darkInkColor: AppColors.emerald400,
      minLevel: 50,
    ),
    BadgeData(
      id: 'sapphire_sovereign',
      nameKey: 'badges.sapphire_sovereign',
      fallbackTitle: 'Sapphire Sovereign',
      icon: LucideIcons.crown,
      color: _LocalPalette.color3b82f6,
      lightInkColor: _LocalPalette.color1D4ED8,
      darkInkColor: Color(0xFF60A5FA),
      minLevel: 85,
    ),
    BadgeData(
      id: 'ruby_royalty',
      nameKey: 'badges.ruby_royalty',
      fallbackTitle: 'Ruby Royalty',
      icon: LucideIcons.heart,
      color: AppColors.red500,
      lightInkColor: Color(0xFFB91C1C),
      darkInkColor: Color(0xFFF87171),
      minLevel: 130,
    ),
    BadgeData(
      id: 'galactic_grandmaster',
      nameKey: 'badges.galactic_grandmaster',
      fallbackTitle: 'Galactic Grandmaster',
      icon: LucideIcons.mountain,
      color: AppColors.violet500,
      lightInkColor: Color(0xFF6D28D9),
      darkInkColor: Color(0xFFC084FC),
      minLevel: 200,
    ),
  ];
}
