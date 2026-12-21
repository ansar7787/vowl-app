import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Compact 4-slot inline SVG dock (`Head`, `Neck`, `Aura`, `Charm`) inside the
/// pinned Buddy Studio Stage. Automatically wraps 2x2 on narrow viewports.
class WardrobeSlotStrip extends StatelessWidget {
  final Map<AccessorySlot, String> equipped;
  final void Function(AccessorySlot slot, String? equippedId) onSlotTap;

  const WardrobeSlotStrip({
    super.key,
    required this.equipped,
    required this.onSlotTap,
  });

  static String slotLabel(AccessorySlot slot) {
    switch (slot) {
      case AccessorySlot.head:
        return 'Head';
      case AccessorySlot.neck:
        return 'Neck';
      case AccessorySlot.aura:
        return 'Aura';
      case AccessorySlot.charm:
        return 'Charm';
    }
  }

  static IconData slotIcon(AccessorySlot slot) {
    switch (slot) {
      case AccessorySlot.head:
        return LucideIcons.crown;
      case AccessorySlot.neck:
        return LucideIcons.tag;
      case AccessorySlot.aura:
        return LucideIcons.sparkles;
      case AccessorySlot.charm:
        return LucideIcons.gem;
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final twoByTwo = width < 350 || textScale >= 1.35;

    final tiles = [
      for (final slot in AccessorySlot.values)
        _SlotTile(
          slot: slot,
          equippedId: equipped[slot],
          onTap: () => onSlotTap(slot, equipped[slot]),
        ),
    ];

    if (twoByTwo) {
      return Column(
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: tiles[0]),
                const SizedBox(width: 6),
                Expanded(child: tiles[1]),
              ],
            ),
          ),
          const SizedBox(height: 6),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: tiles[2]),
                const SizedBox(width: 6),
                Expanded(child: tiles[3]),
              ],
            ),
          ),
        ],
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < tiles.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(child: tiles[i]),
          ],
        ],
      ),
    );
  }
}

class _SlotTile extends StatelessWidget {
  final AccessorySlot slot;
  final String? equippedId;
  final VoidCallback onTap;

  const _SlotTile({
    required this.slot,
    required this.equippedId,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final brandAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final isEquipped = equippedId != null;
    final label = WardrobeSlotStrip.slotLabel(slot);

    return Semantics(
      button: true,
      label: isEquipped ? 'Unequip $label' : 'Browse $label accessories',
      child: Material(
        color: isEquipped ? tokens.brandTint : tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isEquipped
                    ? brandAccent.withValues(alpha: 0.45)
                    : tokens.borderSubtle,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isEquipped)
                  SvgPicture.asset(
                    VowlAssets.accessoryShopIconSvg(equippedId!),
                    width: 22,
                    height: 22,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => Icon(
                      WardrobeSlotStrip.slotIcon(slot),
                      size: 16,
                      color: brandAccent,
                    ),
                  )
                else
                  Icon(
                    WardrobeSlotStrip.slotIcon(slot),
                    size: 16,
                    color: tokens.textTertiary,
                  ),
                const SizedBox(height: 3),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    fontWeight: isEquipped ? FontWeight.w800 : FontWeight.w600,
                    color: isEquipped ? brandAccent : tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
