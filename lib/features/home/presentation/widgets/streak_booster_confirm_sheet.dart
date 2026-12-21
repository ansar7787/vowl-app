import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Native-dp Clean Swiss Bento confirmation bottom sheet for Streak tools (`<= 140` lines).
Future<void> showStreakBoosterConfirmSheet(
  BuildContext context, {
  required String name,
  required String description,
  required int cost,
  required int currentCoins,
  required VoidCallback onConfirmBuy,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) {
      final tokens = sheetCtx.tokens;
      final textTheme = Theme.of(sheetCtx).textTheme;
      final isDark = sheetCtx.isDark;
      final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
      final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
      final roseAccent = isDark ? const Color(0xFFFB7185) : const Color(0xFFDC2626);
      final fmt = NumberFormat.decimalPattern();
      final canAfford = currentCoins >= cost;
      final afterBalance = currentCoins - cost;

      return Container(
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          border: Border(top: BorderSide(color: tokens.border, width: 1.0)),
        ),
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          20 + MediaQuery.paddingOf(sheetCtx).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(color: tokens.divider, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                name,
                softWrap: true,
                style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900, color: tokens.textPrimary),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                softWrap: true,
                style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 14),
              VowlBentoCard(
                borderRadius: 12,
                backgroundColor: tokens.bentoCompartment,
                padding: const EdgeInsets.all(12),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const VowlCoinIcon(size: 16),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            '${fmt.format(cost)} Coins',
                            softWrap: true,
                            style: textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                              color: tokens.textPrimary,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      canAfford
                          ? 'After: ${fmt.format(afterBalance)}'
                          : 'Need ${fmt.format(cost - currentCoins)} more',
                      softWrap: true,
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: canAfford ? tokens.textSecondary : roseAccent,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (canAfford)
                VowlBentoButton(
                  label: sheetCtx.tr('streak.confirm_buy_button', fallback: 'Confirm Purchase'),
                  backgroundColor: indigoAccent,
                  onTap: () { Navigator.pop(sheetCtx); onConfirmBuy(); },
                )
              else
                VowlBentoButton(
                  label: sheetCtx.tr('economy.top_up_short', fallback: 'Get Coins'),
                  backgroundColor: amberAccent,
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    context.push(AppRouter.questCoinsRoute);
                  },
                ),
            ],
          ),
        ),
      );
    },
  );
}
