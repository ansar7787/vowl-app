import 'package:flutter_svg/flutter_svg.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:flutter/material.dart';

class _LocalPalette {
  _LocalPalette._();
  static const Color colore0f2fe = Color(0xFFE0F2FE);
  static const Color colorec4899 = Color(0xFFEC4899);
  static const Color color6366f1 = Color(0xFF6366F1);
  static const Color color06b6d4 = Color(0xFF06B6D4);
  static const Color color4f46e5 = Color(0xFF4F46E5);
  static const Color colord946ef = Color(0xFFD946EF);
  static const Color colorf97316 = Color(0xFFF97316);
  static const Color colorfef08a = Color(0xFFFEF08A);
}

/// Visual equipment slot for positioning accessories on buddy avatars.
enum AccessorySlot {
  /// Sits atop the head (e.g. caps, crowns, visors).
  head,

  /// Sits around the lower neck/chest (e.g. scarves, bells).
  neck,

  /// Ambient background particles or energy aura behind the buddy.
  aura,

  /// Equipment pin/badge held or floating on the lower flank (e.g. wands, gems, amulets).
  charm,
}

/// Centralised, immutable asset registry for Vowl mascots and accessories.
///
/// All public map constants are `const` — zero runtime allocation.
/// All lookup helpers are null-safe and return defined fallback values;
/// they must never throw or return null to prevent UI layout crashes.
@immutable
class VowlAssets {
  // ── Supported buddy emotions ────────────────────────────────────────────
  static const List<String> supportedEmotions = [
    'neutral',
    'happy',
    'closed',
    'sad',
    'worried',
    'thinking',
  ];

  /// Previewable expressive emotions shown in the wardrobe emotion switcher.
  static const List<String> previewEmotions = [
    'happy',
    'closed',
    'sad',
    'worried',
    'thinking',
  ];

  /// Paint order of foreground accessory slots above the buddy SVG.
  /// (`AccessorySlot.aura` is always painted first, behind the buddy.)
  static const List<AccessorySlot> slotPaintOrder = [
    AccessorySlot.neck,
    AccessorySlot.head,
    AccessorySlot.charm,
  ];

  // ── Mascot emoji map (ordered low-to-high by coin price) ────────────────
  static const Map<String, String> mascotMap = {
    'vowl_prime': '🦉',
    'silver_wing': '🦅',
    'crystal_swan': '🦢',
    'neon_parrot': '🦜',
    'night_bat': '🦇',
    'emerald_peacock': '🦚',
    'frost_penguin': '🐧',
    'shadow_wolf': '🐺',
    'golden_dragon': '🐉',
    'cosmic_unicorn': '🦄',
  };

  // ── Mascot display names (Short, natural, memorable names) ────────────────
  static const Map<String, String> mascotNames = {
    'vowl_prime': 'Ollie',
    'silver_wing': 'Sky',
    'crystal_swan': 'Luna',
    'neon_parrot': 'Rio',
    'night_bat': 'Bram',
    'emerald_peacock': 'Bea',
    'golden_dragon': 'Rex',
    'shadow_wolf': 'Ash',
    'frost_penguin': 'Pip',
    'cosmic_unicorn': 'Star',
  };

  // ── Mascot short tags (2-3 words, plain English) ─────────────────────────
  static const Map<String, String> mascotTraits = {
    'vowl_prime': 'Daily Study Owl',
    'silver_wing': 'Reading & Speed',
    'crystal_swan': 'Grammar & Clarity',
    'neon_parrot': 'Speaking & Flow',
    'night_bat': 'Night Study',
    'emerald_peacock': 'Word Builder',
    'golden_dragon': 'Confidence Boost',
    'shadow_wolf': 'Deep Focus',
    'frost_penguin': 'Streak Keeper',
    'cosmic_unicorn': 'Mastery Goal',
  };

  // ── Mascot prices (Balanced for real coin earnings: 10/quest + 50-90/day)
  static const Map<String, int> mascotPrices = {
    'vowl_prime': 0,
    'silver_wing': 0,
    'crystal_swan': 0,
    'neon_parrot': 0,
    'night_bat': 800,
    'emerald_peacock': 1500,
    'frost_penguin': 2500,
    'shadow_wolf': 4000,
    'golden_dragon': 6000,
    'cosmic_unicorn': 8500,
  };

  // ── Accessory emoji map (ordered low-to-high by coin price) ─────────────
  static const Map<String, String> accessoryMap = {
    'scholar_cap': '🎓',
    'red_scarf': '🧣',
    'round_glasses': '👓',
    'bowtie': '🎀',
    'golden_bell': '🔔',
    'cyber_visor': '🥽',
    'magic_wand': '🪄',
    'frost_aura': '❄️',
    'wind_whistler': '🌪️',
    'dragon_gem': '💎',
    'phoenix_wings': '🔥',
    'mystic_amulet': '🧿',
    'starlight_aura': '✨',
    'golden_crown': '👑',
  };

  // ── Accessory display names (Short, natural 2-word names) ───────────────
  static const Map<String, String> accessoryNames = {
    'scholar_cap': 'Grad Cap',
    'red_scarf': 'Red Scarf',
    'cyber_visor': 'Tech Visor',
    'magic_wand': 'Star Wand',
    'golden_bell': 'Gold Bell',
    'frost_aura': 'Frost Ring',
    'wind_whistler': 'Wind Aura',
    'phoenix_wings': 'Flame Wings',
    'dragon_gem': 'Ruby Gem',
    'golden_crown': 'Gold Crown',
    'starlight_aura': 'Star Aura',
    'mystic_amulet': 'Lucky Charm',
    'round_glasses': 'Round Glasses',
    'bowtie': 'Bow Tie',
  };

  // ── Accessory prices (Starter 250 -> Week 1-2 650-1200 -> Prestige 6000) ─
  static const Map<String, int> accessoryPrices = {
    'scholar_cap': 250,
    'red_scarf': 350,
    'round_glasses': 450,
    'bowtie': 650,
    'golden_bell': 800,
    'cyber_visor': 1000,
    'magic_wand': 1200,
    'frost_aura': 1500,
    'wind_whistler': 1800,
    'dragon_gem': 2200,
    'phoenix_wings': 3000,
    'mystic_amulet': 3500,
    'starlight_aura': 4500,
    'golden_crown': 6000,
  };

  // ── Accessory slot classification ────────────────────────────────────────
  static const Map<String, AccessorySlot> accessorySlots = {
    'scholar_cap': AccessorySlot.head,
    'red_scarf': AccessorySlot.neck,
    'cyber_visor': AccessorySlot.head,
    'magic_wand': AccessorySlot.charm,
    'golden_bell': AccessorySlot.neck,
    'frost_aura': AccessorySlot.aura,
    'wind_whistler': AccessorySlot.aura,
    'phoenix_wings': AccessorySlot.aura,
    'dragon_gem': AccessorySlot.charm,
    'golden_crown': AccessorySlot.head,
    'starlight_aura': AccessorySlot.aura,
    'mystic_amulet': AccessorySlot.charm,
    'round_glasses': AccessorySlot.head,
    'bowtie': AccessorySlot.neck,
  };

  /// Resolves the visual equipment slot for an accessory [key].
  static AccessorySlot getAccessorySlot(String key) =>
      accessorySlots[key] ?? AccessorySlot.charm;

  // ── Item theme colours ───────────────────────────────────────────────────
  static const Map<String, Color> itemColors = {
    // Mascots
    'vowl_prime': AppColors.blue500,
    'silver_wing': AppColors.slate500,
    'crystal_swan': _LocalPalette.colore0f2fe,
    'neon_parrot': _LocalPalette.colorec4899,
    'night_bat': _LocalPalette.color6366f1,
    'emerald_peacock': AppColors.emerald500,
    'golden_dragon': AppColors.amber500,
    'shadow_wolf': AppColors.slate700,
    'frost_penguin': _LocalPalette.color06b6d4,
    'cosmic_unicorn': AppColors.violet500,
    // Accessories
    'scholar_cap': _LocalPalette.color4f46e5,
    'red_scarf': AppColors.red500,
    'cyber_visor': AppColors.teal500,
    'magic_wand': _LocalPalette.colord946ef,
    'golden_bell': AppColors.amber400,
    'frost_aura': _LocalPalette.color06b6d4,
    'wind_whistler': AppColors.slate500,
    'phoenix_wings': _LocalPalette.colorf97316,
    'dragon_gem': _LocalPalette.colorec4899,
    'golden_crown': AppColors.amber500,
    'starlight_aura': _LocalPalette.colorfef08a,
    'mystic_amulet': AppColors.violet500,
    'round_glasses': AppColors.amber500,
    'bowtie': _LocalPalette.color6366f1,
  };

  // =========================================================================
  // Null-safe lookup helpers — never return null, never throw.
  // =========================================================================

  /// Resolves the theme colour for a mascot or accessory [key].
  static Color getItemColor(
    String key, {
    Color fallback = AppColors.indigo500,
  }) => itemColors[key] ?? fallback;

  /// Resolves the emoji for a mascot [key].
  static String getMascotEmoji(String key, {String fallback = '🦉'}) =>
      mascotMap[key] ?? fallback;

  /// Resolves the display name for a mascot [key].
  static String getMascotName(
    String key, {
    BuildContext? context,
    String? fallback,
  }) {
    final resolvedFallback =
        fallback ??
        context?.tr('vowl_mascot.companion_fallback', fallback: 'Companion') ??
        'Companion';
    return mascotNames[key] ?? resolvedFallback;
  }

  /// Resolves a user's effective buddy name, preferring [customNickname] when
  /// non-empty and otherwise falling back to [getMascotName].
  static String resolveBuddyDisplayName(
    String? mascotKey, {
    String? customNickname,
    BuildContext? context,
  }) {
    final custom = customNickname?.trim();
    if (custom != null && custom.isNotEmpty) return custom;
    return getMascotName(resolveMascotKey(mascotKey), context: context);
  }

  /// Resolves the lore trait for a mascot [key].
  static String getMascotTrait(
    String key, {
    BuildContext? context,
    String? fallback,
  }) {
    final raw = mascotTraits[key];
    if (context != null && raw != null) {
      return context.tr('vowl_mascot.trait_$key', fallback: raw);
    }
    if (raw != null) return raw;
    return fallback ??
        context?.tr(
          'vowl_mascot.study_buddy_fallback',
          fallback: 'Study Buddy',
        ) ??
        'Study Buddy';
  }

  /// Resolves the Vowl Coin price for a mascot [key].
  static int getMascotPrice(String key, {int fallback = 800}) =>
      mascotPrices[key] ?? fallback;

  /// Resolves the emoji for an accessory [key].
  static String getAccessoryEmoji(String key, {String fallback = '✨'}) =>
      accessoryMap[key] ?? fallback;

  /// Resolves the display name for an accessory [key].
  static String getAccessoryName(
    String key, {
    BuildContext? context,
    String? fallback,
  }) {
    final raw = accessoryNames[key];
    if (context != null && raw != null) {
      return context.tr('vowl_mascot.acc_$key', fallback: raw);
    }
    if (raw != null) return raw;
    return fallback ??
        context?.tr('vowl_mascot.item_fallback', fallback: 'Item') ??
        'Item';
  }

  /// Resolves a buddy key safely to a valid key in [mascotMap].
  static String resolveMascotKey(String? key) =>
      (key != null && mascotMap.containsKey(key)) ? key : 'vowl_prime';

  /// Returns `true` when [key] is a registered accessory in [accessoryMap].
  static bool hasAccessory(String? key) =>
      key != null && accessoryMap.containsKey(key);

  /// SVG path for a buddy's neutral pose. Unknown keys fall back to `vowl_prime`.
  static String mascotSvg(String key) =>
      'assets/images/mascot/buddies/${resolveMascotKey(key)}.svg';

  /// SVG path for a buddy's [emotion] pose (`neutral`, `happy`, `closed`,
  /// `sad`, `worried`, `thinking`). Unknown keys/emotions fall back safely.
  static String mascotEmotionSvg(String key, String emotion) {
    final safeKey = resolveMascotKey(key);
    if (emotion == 'neutral' || !supportedEmotions.contains(emotion)) {
      return mascotSvg(safeKey);
    }
    return 'assets/images/mascot/buddies/emotions/${safeKey}_$emotion.svg';
  }

  /// Positioned 200x200 SVG layer path for an equipped accessory [key].
  static String accessorySvg(String key) =>
      'assets/images/mascot/accessories/$key.svg';

  /// Cropped, centered SVG shop icon path for an accessory card.
  static String accessoryShopIconSvg(String key) =>
      'assets/images/mascot/accessories/icons/$key.svg';

  /// Equips [accessoryId] into its [AccessorySlot], replacing any item in that slot.
  static Map<AccessorySlot, String> equipAccessoryInSlot(
    Map<AccessorySlot, String> current,
    String accessoryId,
  ) {
    if (!hasAccessory(accessoryId)) {
      return Map<AccessorySlot, String>.unmodifiable(current);
    }
    final next = Map<AccessorySlot, String>.from(current);
    next[getAccessorySlot(accessoryId)] = accessoryId;
    return Map<AccessorySlot, String>.unmodifiable(next);
  }

  /// Unequips whatever accessory is currently in [slot].
  static Map<AccessorySlot, String> unequipSlot(
    Map<AccessorySlot, String> current,
    AccessorySlot slot,
  ) {
    if (!current.containsKey(slot)) {
      return Map<AccessorySlot, String>.unmodifiable(current);
    }
    final next = Map<AccessorySlot, String>.from(current)..remove(slot);
    return Map<AccessorySlot, String>.unmodifiable(next);
  }

  /// Parses Firestore `vowlEquippedAccessories` (`{slotName: accessoryId}`),
  /// migrating a legacy single [legacyAccessory] into its slot when empty.
  static Map<AccessorySlot, String> parseEquippedAccessories(
    dynamic raw, {
    String? legacyAccessory,
  }) {
    final parsed = <AccessorySlot, String>{};
    if (raw is Map) {
      for (final entry in raw.entries) {
        final slotName = entry.key?.toString();
        final accId = entry.value?.toString();
        if (slotName == null || accId == null || !hasAccessory(accId)) continue;
        for (final slot in AccessorySlot.values) {
          if (slot.name == slotName) {
            parsed[slot] = accId;
            break;
          }
        }
      }
    }
    if (parsed.isEmpty && hasAccessory(legacyAccessory)) {
      parsed[getAccessorySlot(legacyAccessory!)] = legacyAccessory;
    }
    return Map<AccessorySlot, String>.unmodifiable(parsed);
  }

  /// Resolves the Vowl Coin price for an accessory [key].
  static int getAccessoryPrice(String key, {int fallback = 0}) =>
      accessoryPrices[key] ?? fallback;

  // =========================================================================
  // Official App Opponent Buddy (Revo) — strictly isolated from user shop,
  // buddy picker, nest, unlock lists, and inventory.
  // =========================================================================

  /// Default display name for the official 1v1 Mastery Duel opponent buddy.
  static const String opponentDefaultName = 'Revo';

  /// Supported opponent moods matching bundled SVG layers & emotion assets.
  static const List<String> opponentSupportedMoods = [
    'neutral',
    'happy',
    'closed',
    'sad',
    'smug',
    'determined',
    'thinking',
    'surprised',
    'worried',
    'win',
    'loss',
  ];

  /// Static SVG path for the opponent buddy in [mood].
  static String opponentSvg([String mood = 'neutral', bool scarf = true]) {
    final safeMood = opponentSupportedMoods.contains(mood) ? mood : 'neutral';
    final dir = scarf
        ? 'assets/images/mascot/opponent'
        : 'assets/images/mascot/opponent/no_scarf';
    if (scarf) {
      return safeMood == 'neutral'
          ? '$dir/vex.svg'
          : '$dir/emotions/vex_$safeMood.svg';
    }
    return safeMood == 'neutral' ? '$dir/vex.svg' : '$dir/vex_$safeMood.svg';
  }

  /// Layered SVG component path (`vex_body`, `vex_eyes_happy`, etc.) for [OpponentBuddy].
  static String opponentLayerSvg(String layerName) =>
      'assets/images/mascot/opponent/layers/$layerName.svg';

  /// Pre-warms compiled SVG bytes in `svg.cache` without allocating or leaking
  /// an unowned native `ui.Picture` handle.
  static Future<bool> prewarmSvg(String path) async {
    try {
      await SvgAssetLoader(path).loadBytes(null);
      return true;
    } catch (_) {
      return false;
    }
  }
}
