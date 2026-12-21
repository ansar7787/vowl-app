import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/home/presentation/widgets/mascot/accessory_grid_card.dart';
import 'package:vowl/features/home/presentation/widgets/mascot/buddy_grid_card.dart';
import 'package:vowl/features/home/presentation/widgets/mascot/wardrobe_slot_strip.dart';

/// Intrinsically sized 2-up (mobile) / 3-up (tablet) Bento catalog for Buddies
/// and Gear, eliminating fixed `mainAxisExtent` grid overflow hazards.
class NestCatalogGrid extends StatelessWidget {
  final UserEntity user;
  final int activeTabIndex;
  final AccessorySlot? selectedSlot;
  final String? processingId;
  final HapticService hapticService;
  final void Function(String id, bool isOwned, int price) onMascotTap;
  final ValueChanged<AccessorySlot?> onSlotFilterChanged;
  final void Function(
    String id,
    int price,
    AccessorySlot slot,
    bool isOwned,
    bool isEquipped,
  )
  onAccessoryActionTap;

  const NestCatalogGrid({
    super.key,
    required this.user,
    required this.activeTabIndex,
    required this.selectedSlot,
    required this.processingId,
    required this.hapticService,
    required this.onMascotTap,
    required this.onSlotFilterChanged,
    required this.onAccessoryActionTap,
  });

  int _columnsFor(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    if (width < 310 || (width < 340 && textScale >= 1.5)) return 1;
    return width > 600 ? 3 : 2;
  }

  List<Widget> _buildBentoRows(List<Widget> cards, int columns) {
    final rows = <Widget>[];
    for (var i = 0; i < cards.length; i += columns) {
      if (i > 0) rows.add(const SizedBox(height: 10));
      if (columns == 1) {
        rows.add(cards[i]);
        continue;
      }
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var c = 0; c < columns; c++) ...[
                if (c > 0) const SizedBox(width: 10),
                Expanded(
                  child: (i + c < cards.length)
                      ? cards[i + c]
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final columns = _columnsFor(context);

    if (activeTabIndex == 0) {
      final mascots = VowlAssets.mascotMap.keys.toList()
        ..sort(
          (a, b) => VowlAssets.getMascotPrice(
            a,
          ).compareTo(VowlAssets.getMascotPrice(b)),
        );

      final cards = [
        for (final id in mascots)
          BuddyGridCard(
            mascotId: id,
            name: VowlAssets.resolveBuddyDisplayName(
              id,
              customNickname: user.getBuddyNickname(id),
              context: context,
            ),
            isSelected:
                user.vowlMascot == id ||
                (user.vowlMascot == null && id == 'vowl_prime'),
            isOwned: user.vowlOwnedMascots.contains(id),
            isProcessing: processingId == id,
            price: VowlAssets.getMascotPrice(id),
            user: user,
            onTap:
                (user.vowlMascot == id ||
                        (user.vowlMascot == null && id == 'vowl_prime')) ||
                    processingId == id
                ? null
                : () => onMascotTap(
                    id,
                    user.vowlOwnedMascots.contains(id),
                    VowlAssets.getMascotPrice(id),
                  ),
          ),
      ];

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _buildBentoRows(cards, columns),
      );
    }

    final equipped = user.effectiveEquippedAccessories;
    final allAccessories = VowlAssets.accessoryMap.keys.toList();
    final filtered =
        allAccessories
            .where(
              (id) =>
                  selectedSlot == null ||
                  VowlAssets.getAccessorySlot(id) == selectedSlot,
            )
            .toList()
          ..sort(
            (a, b) => VowlAssets.getAccessoryPrice(
              a,
            ).compareTo(VowlAssets.getAccessoryPrice(b)),
          );

    final cards = [
      for (final id in filtered)
        AccessoryGridCard(
          accessoryId: id,
          name: VowlAssets.getAccessoryName(id, context: context),
          emoji: VowlAssets.getAccessoryEmoji(id),
          price: VowlAssets.getAccessoryPrice(id),
          slot: VowlAssets.getAccessorySlot(id),
          isOwned: user.vowlOwnedAccessories.contains(id),
          isEquipped: equipped[VowlAssets.getAccessorySlot(id)] == id,
          isProcessing: processingId == id,
          user: user,
          onActionTap: processingId == id
              ? null
              : () => onAccessoryActionTap(
                  id,
                  VowlAssets.getAccessoryPrice(id),
                  VowlAssets.getAccessorySlot(id),
                  user.vowlOwnedAccessories.contains(id),
                  equipped[VowlAssets.getAccessorySlot(id)] == id,
                ),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChip(
                key: const ValueKey('slot_filter_all'),
                label: 'All (${allAccessories.length})',
                isSelected: selectedSlot == null,
                onTap: () {
                  hapticService.selection();
                  onSlotFilterChanged(null);
                },
              ),
              for (final slot in AccessorySlot.values) ...[
                const SizedBox(width: 8),
                _FilterChip(
                  key: ValueKey('slot_filter_${slot.name}'),
                  label:
                      '${WardrobeSlotStrip.slotLabel(slot)} (${allAccessories.where((id) => VowlAssets.getAccessorySlot(id) == slot).length})',
                  isSelected: selectedSlot == slot,
                  onTap: () {
                    hapticService.selection();
                    onSlotFilterChanged(slot);
                  },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        ..._buildBentoRows(cards, columns),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final brandAccent = context.isDark
        ? AppColors.indigo400
        : AppColors.indigo600;

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: isSelected ? AppColors.indigo600 : tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected ? brandAccent : tokens.borderSubtle,
              ),
            ),
            child: Text(
              label,
              style: textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: isSelected ? Colors.white : tokens.textSecondary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
