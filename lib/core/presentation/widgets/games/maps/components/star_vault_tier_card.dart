import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Individual Star Vault chest tier tile (`<= 175` lines) rendered inside
/// [StarVaultBottomSheet].
class StarVaultTierCard extends StatelessWidget {
  final int tierIndex;
  final int requiredStars;
  final int currentStars;
  final bool isClaimed;
  final bool isNextTarget;
  final bool isProcessing;
  final VoidCallback? onClaim;

  const StarVaultTierCard({
    super.key,
    required this.tierIndex,
    required this.requiredStars,
    required this.currentStars,
    required this.isClaimed,
    required this.isNextTarget,
    required this.isProcessing,
    this.onClaim,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;

    final bool canClaim =
        !isClaimed && isNextTarget && currentStars >= requiredStars;
    final bool isLocked = !isClaimed && currentStars < requiredStars;
    final int minCoins = 15 + (tierIndex * 5);

    return SizedBox(
      width: 132,
      child: VowlBentoCard(
        borderRadius: 16,
        padding: const EdgeInsets.all(11),
        borderColor: canClaim
            ? amberAccent
            : (isClaimed ? emeraldAccent : tokens.border),
        backgroundColor: isClaimed ? tokens.bentoCompartment : tokens.surface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                    border: Border.all(color: tokens.border, width: 1.0),
                  ),
                  child: Text(
                    '#${tierIndex + 1}',
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: tokens.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                Icon(
                  isClaimed
                      ? Icons.check_circle_rounded
                      : (canClaim
                            ? Icons.inventory_2_rounded
                            : Icons.lock_outline_rounded),
                  size: 16,
                  color: isClaimed
                      ? emeraldAccent
                      : (canClaim ? amberAccent : tokens.textDisabled),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.star_rounded, size: 15, color: amberAccent),
                const SizedBox(width: 4),
                Text(
                  '$requiredStars',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: tokens.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            Text(
              '+$minCoins+ Coins',
              softWrap: true,
              style: textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: tokens.textSecondary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 8),
            VowlBentoButton(
              label: isClaimed
                  ? context.tr('store.claimed', fallback: 'Claimed')
                  : (canClaim
                        ? (isProcessing
                              ? '...'
                              : context.tr('store.claim', fallback: 'Claim'))
                        : (isLocked
                              ? '$currentStars/$requiredStars'
                              : context.tr(
                                  'store.claim_prev',
                                  fallback: 'Waiting',
                                ))),
              minHeight: 34,
              borderRadius: 9,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              backgroundColor: canClaim
                  ? amberAccent
                  : tokens.bentoCompartment,
              foregroundColor: canClaim ? Colors.white : tokens.textSecondary,
              borderColor: canClaim ? null : tokens.border,
              onTap: (canClaim && !isProcessing) ? onClaim : null,
            ),
          ],
        ),
      ),
    );
  }
}
