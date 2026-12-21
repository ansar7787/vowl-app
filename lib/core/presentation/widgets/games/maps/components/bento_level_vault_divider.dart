import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Compact Star Vault chest progress divider banner on `/levels`.
class BentoLevelVaultDivider extends StatelessWidget {
  final int totalStars;
  final int nextChestRequirement;
  final bool hasClaimableChest;
  final bool isClaimedAll;
  final VoidCallback onOpenVault;

  const BentoLevelVaultDivider({
    super.key,
    required this.totalStars,
    required this.nextChestRequirement,
    required this.hasClaimableChest,
    required this.isClaimedAll,
    required this.onOpenVault,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final progress = isClaimedAll || nextChestRequirement <= 0
        ? 1.0
        : (totalStars / nextChestRequirement).clamp(0.0, 1.0);

    return VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(12),
      borderColor: hasClaimableChest ? amberAccent : tokens.border,
      onTap: onOpenVault,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: tokens.bentoCompartment,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: tokens.border, width: 1.0),
                ),
                child: Icon(
                  Icons.inventory_2_rounded,
                  size: 16,
                  color: amberAccent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.tr(
                        'store.star_vault_title',
                        fallback: 'Star Vault',
                      ),
                      softWrap: true,
                      style: textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: tokens.textPrimary,
                      ),
                    ),
                    Text(
                      isClaimedAll
                          ? context.tr(
                              'store.vault_all_claimed',
                              fallback: 'All vault chests claimed',
                            )
                          : (hasClaimableChest
                                ? context.tr(
                                    'store.chest_ready_short',
                                    fallback: 'Chest ready to claim',
                                  )
                                : '$totalStars/$nextChestRequirement ★ to next chest'),
                      softWrap: true,
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: hasClaimableChest
                            ? amberAccent
                            : tokens.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: hasClaimableChest
                      ? amberAccent
                      : tokens.bentoCompartment,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: hasClaimableChest ? amberAccent : tokens.border,
                    width: 1.0,
                  ),
                ),
                child: Text(
                  hasClaimableChest
                      ? context.tr('store.claim', fallback: 'Claim')
                      : context.tr('games.view_all', fallback: 'Open'),
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: hasClaimableChest ? Colors.white : tokens.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          VowlProgressBar(
            progress: progress,
            height: 4,
            activeColor: amberAccent,
            trackColor: tokens.divider,
          ),
        ],
      ),
    );
  }
}
