import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:vowl/core/presentation/utils/vowl_assets.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/presentation/widgets/vowl_micro_loader.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Clean Swiss Bento companion selection/unlock card.
class BuddyGridCard extends StatelessWidget {
  final String mascotId;
  final String name;
  final bool isSelected;
  final bool isOwned;
  final bool isProcessing;
  final int price;
  final UserEntity user;
  final VoidCallback? onTap;

  const BuddyGridCard({
    super.key,
    required this.mascotId,
    required this.name,
    required this.isSelected,
    required this.isOwned,
    required this.isProcessing,
    required this.price,
    required this.user,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final brandAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final canAfford = isOwned || user.coins >= price;
    final trait = VowlAssets.getMascotTrait(mascotId, context: context);

    final statusLabel = isSelected
        ? context.tr('vowl_mascot.equipped_status', fallback: 'Active')
        : isOwned
        ? context.tr('vowl_mascot.owned_label', fallback: 'Select')
        : NumberFormat.decimalPattern().format(price);

    return VowlBentoCard(
      onTap: onTap,
      borderRadius: 16,
      backgroundColor: isSelected ? tokens.brandTint : tokens.surface,
      borderColor: isSelected
          ? brandAccent.withValues(alpha: 0.55)
          : tokens.border,
      padding: const EdgeInsets.all(12),
      semanticsLabel: '$name, $statusLabel',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected
                      ? tokens.surface
                      : tokens.bentoCompartment,
                  border: Border.all(
                    color: isSelected
                        ? brandAccent.withValues(alpha: 0.35)
                        : tokens.borderSubtle,
                  ),
                ),
                child: Center(
                  child: AnimatedOpacity(
                    opacity: isProcessing
                        ? 0.45
                        : ((!isOwned && !canAfford) ? 0.50 : 1.0),
                    duration: const Duration(milliseconds: 200),
                    child: RepaintBoundary(
                      child: BuddyAvatar(
                        buddyKey: mascotId,
                        emotion: isSelected ? 'happy' : 'neutral',
                        equipped: isSelected
                            ? user.effectiveEquippedAccessories
                            : const {},
                        size: 48,
                      ),
                    ),
                  ),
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
              const SizedBox(height: 2),
              Text(
                trait,
                textAlign: TextAlign.center,
                softWrap: true,
                style: textTheme.labelSmall?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.indigo600
                  : isOwned
                  ? tokens.bentoCompartment
                  : (canAfford ? tokens.rewardContainer : tokens.bentoCompartment),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected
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
                      color: isSelected ? Colors.white : brandAccent,
                    ),
                  )
                : isOwned
                ? Text(
                    statusLabel,
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: isSelected ? Colors.white : brandAccent,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const VowlCoinIcon(size: 14),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          statusLabel,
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
