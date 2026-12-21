import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/shimmer_loading.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/presentation/widgets/vowl_micro_loader.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/home/presentation/widgets/mascot/wardrobe_slot_strip.dart';

/// Clean Swiss Bento accessory unlock/equip/remove card.
class AccessoryGridCard extends StatelessWidget {
  final String accessoryId;
  final String name;
  final String emoji;
  final int price;
  final AccessorySlot slot;
  final bool isOwned;
  final bool isEquipped;
  final bool isProcessing;
  final UserEntity user;
  final VoidCallback? onActionTap;

  const AccessoryGridCard({
    super.key,
    required this.accessoryId,
    required this.name,
    required this.emoji,
    required this.price,
    required this.slot,
    required this.isOwned,
    required this.isEquipped,
    required this.isProcessing,
    required this.user,
    this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final brandAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final canAfford = user.coins >= price;
    final equipped = user.effectiveEquippedAccessories;
    final hasSlotSwap =
        !isEquipped && equipped.containsKey(slot) && equipped[slot] != accessoryId;

    final actionLabel = isOwned
        ? (isEquipped
              ? context.tr('vowl_mascot.remove_btn', fallback: 'Remove')
              : (hasSlotSwap
                    ? context.tr('vowl_mascot.swap_btn', fallback: 'Swap')
                    : context.tr('vowl_mascot.equip_btn', fallback: 'Equip')))
        : NumberFormat.decimalPattern().format(price);

    return VowlBentoCard(
      onTap: onActionTap,
      borderRadius: 16,
      backgroundColor: isEquipped ? tokens.brandTint : tokens.surface,
      borderColor: isEquipped
          ? brandAccent.withValues(alpha: 0.55)
          : tokens.border,
      padding: const EdgeInsets.all(12),
      semanticsLabel: '$name, $actionLabel',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.bentoCompartment,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: tokens.borderSubtle),
                    ),
                    child: Text(
                      WardrobeSlotStrip.slotLabel(slot).toUpperCase(),
                      style: textTheme.labelSmall?.copyWith(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ),
                  if (isEquipped)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.indigo600,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'ON',
                        style: textTheme.labelSmall?.copyWith(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              AnimatedOpacity(
                opacity: (!isOwned && !canAfford) ? 0.48 : 1.0,
                duration: const Duration(milliseconds: 200),
                child: SvgPicture.asset(
                  VowlAssets.accessoryShopIconSvg(accessoryId),
                  width: 44,
                  height: 44,
                  fit: BoxFit.contain,
                  placeholderBuilder: (_) =>
                      const ShimmerLoading.circular(width: 40, height: 40),
                  errorBuilder: (_, _, _) =>
                      Text(emoji, style: const TextStyle(fontSize: 32, height: 1.0)),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                name,
                textAlign: TextAlign.center,
                softWrap: true,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: tokens.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            decoration: BoxDecoration(
              color: isEquipped
                  ? AppColors.indigo600
                  : isOwned
                  ? tokens.bentoCompartment
                  : (canAfford ? tokens.rewardContainer : tokens.bentoCompartment),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isEquipped
                    ? AppColors.indigo600
                    : isOwned
                    ? brandAccent.withValues(alpha: 0.30)
                    : (canAfford
                          ? (isDark ? AppColors.amber400 : AppColors.amber600)
                                .withValues(alpha: 0.35)
                          : tokens.borderSubtle),
              ),
            ),
            child: isProcessing
                ? Center(
                    child: VowlMicroLoader(
                      size: 14,
                      color: isEquipped ? Colors.white : brandAccent,
                    ),
                  )
                : isOwned
                ? Text(
                    actionLabel,
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: isEquipped ? Colors.white : brandAccent,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const VowlCoinIcon(size: 14),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          actionLabel,
                          softWrap: true,
                          style: textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: canAfford
                                ? tokens.textPrimary
                                : tokens.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
