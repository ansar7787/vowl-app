import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Clean-White Swiss Bento confirmation modal before purchasing an XP boost.
Future<bool> showAdventurePurchaseConfirmation(
  BuildContext context, {
  required String title,
  required String description,
  required int cost,
  required int currentBalance,
  required IconData icon,
  required Color color,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final tokens = dialogContext.tokens;
      final textTheme = Theme.of(dialogContext).textTheme;
      final isDark = dialogContext.isDark;
      final canAfford = currentBalance >= cost;
      final remaining = currentBalance - cost;
      final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;
      final dangerColor = tokens.error;
      final nf = NumberFormat.decimalPattern();

      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Container(
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: tokens.border),
            ),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: isDark ? 0.16 : 0.10),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: color.withValues(alpha: 0.28)),
                      ),
                      child: Icon(icon, size: 22, color: color),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      title,
                      softWrap: true,
                      textAlign: TextAlign.center,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      description,
                      softWrap: true,
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: tokens.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      decoration: BoxDecoration(
                        color: tokens.bentoCompartment,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: tokens.border),
                      ),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      dialogContext.tr('adventure.item_cost', fallback: 'COST'),
                                      style: textTheme.labelSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: tokens.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const VowlCoinIcon(size: 14),
                                        const SizedBox(width: 5),
                                        Flexible(
                                          child: Text(
                                            nf.format(cost),
                                            style: textTheme.titleSmall?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              color: goldAccent,
                                              fontFeatures: const [FontFeature.tabularFigures()],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            VerticalDivider(width: 1, thickness: 1, color: tokens.border),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      dialogContext.tr('adventure.after_balance', fallback: 'AFTER'),
                                      style: textTheme.labelSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: tokens.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      canAfford
                                          ? '${nf.format(remaining)} Coins'
                                          : 'Need ${nf.format(cost - currentBalance)}',
                                      softWrap: true,
                                      style: textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: canAfford ? tokens.textPrimary : dangerColor,
                                        fontFeatures: const [FontFeature.tabularFigures()],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (!canAfford) ...[
                      const SizedBox(height: 10),
                      Text(
                        dialogContext.tr(
                          'adventure.insufficient_coins',
                          fallback: 'Insufficient Vowl Coins!',
                        ),
                        textAlign: TextAlign.center,
                        softWrap: true,
                        style: textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: dangerColor,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: VowlBentoButton(
                            label: dialogContext.tr('adventure.cancel', fallback: 'Cancel'),
                            backgroundColor: tokens.bentoCompartment,
                            foregroundColor: tokens.textPrimary,
                            borderColor: tokens.border,
                            onTap: () => Navigator.of(dialogContext).pop(false),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: VowlBentoButton(
                            label: dialogContext.tr('adventure.purchase', fallback: 'Purchase'),
                            backgroundColor: isDark ? AppColors.indigo500 : AppColors.indigo600,
                            onTap: canAfford ? () => Navigator.of(dialogContext).pop(true) : null,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
  return result ?? false;
}
