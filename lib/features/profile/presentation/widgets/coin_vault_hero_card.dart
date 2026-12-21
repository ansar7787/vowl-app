import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:vowl/core/presentation/widgets/key_shop_bottom_sheet.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/profile/domain/utils/coin_ledger_localizer.dart';

/// Clean Swiss Bento Treasury Balance & 7-Day Cashflow Card (`<= 235` lines).
class CoinVaultHeroCard extends StatelessWidget {
  final UserEntity user;
  final VoidCallback onOpenHintPacks;
  final VoidCallback onHaptic;

  const CoinVaultHeroCard({
    super.key,
    required this.user,
    required this.onOpenHintPacks,
    required this.onHaptic,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final roseAccent = isDark ? const Color(0xFFFB7185) : const Color(0xFFDC2626);

    final fmt = NumberFormat.decimalPattern();
    final cashflow = CoinLedgerLocalizer.computeWeeklyCashflow(user);
    final netPrefix = cashflow.net >= 0 ? '+' : '-';
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackCols = MediaQuery.sizeOf(context).width < 340 || scale >= 1.5;

    return VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('economy.total_balance', fallback: 'TOTAL BALANCE'),
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: amberAccent,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      fmt.format(user.coins),
                      softWrap: true,
                      style: textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: tokens.textPrimary,
                        height: 1.05,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: tokens.bentoCompartment,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: tokens.border, width: 1.0),
                ),
                child: const Center(child: VowlCoinIcon.stack(size: 26)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: tokens.border, width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (stackCols) ...[
                  _CashflowCell(
                    label: context.tr('economy.cashflow_earned_7d', fallback: '7d Earned'),
                    value: '+${fmt.format(cashflow.earned)}',
                    color: emeraldAccent,
                  ),
                  Divider(height: 12, thickness: 1, color: tokens.divider),
                  _CashflowCell(
                    label: context.tr('economy.cashflow_spent_7d', fallback: '7d Spent'),
                    value: '-${fmt.format(cashflow.spent)}',
                    color: roseAccent,
                  ),
                  Divider(height: 12, thickness: 1, color: tokens.divider),
                  _CashflowCell(
                    label: context.tr('economy.cashflow_net_7d', fallback: 'Weekly Net'),
                    value: '$netPrefix${fmt.format(cashflow.net.abs())}',
                    color: indigoAccent,
                  ),
                ] else
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _CashflowCell(
                            label: context.tr('economy.cashflow_earned_7d', fallback: '7d Earned'),
                            value: '+${fmt.format(cashflow.earned)}',
                            color: emeraldAccent,
                          ),
                        ),
                        VerticalDivider(width: 12, thickness: 1, color: tokens.divider),
                        Expanded(
                          child: _CashflowCell(
                            label: context.tr('economy.cashflow_spent_7d', fallback: '7d Spent'),
                            value: '-${fmt.format(cashflow.spent)}',
                            color: roseAccent,
                          ),
                        ),
                        VerticalDivider(width: 12, thickness: 1, color: tokens.divider),
                        Expanded(
                          child: _CashflowCell(
                            label: context.tr('economy.cashflow_net_7d', fallback: 'Weekly Net'),
                            value: '$netPrefix${fmt.format(cashflow.net.abs())}',
                            color: indigoAccent,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (cashflow.earned > 0 || cashflow.spent > 0) ...[
                  const SizedBox(height: 8),
                  VowlProgressBar(
                    progress: cashflow.earnedRatio,
                    height: 4,
                    activeColor: emeraldAccent,
                    trackColor: roseAccent.withValues(alpha: 0.35),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          Divider(height: 1, thickness: 1, color: tokens.divider),
          const SizedBox(height: 8),
          if (stackCols) ...[
            _InventoryFooterLink(
              icon: Icons.lightbulb_outline_rounded,
              label: user.isPremium
                  ? context.tr('economy.hints_unlimited', fallback: 'Unlimited Hints')
                  : context.tr('economy.hints_available', args: ['${user.hintCount}'], fallback: '${user.hintCount} Hints'),
              actionLabel: user.isPremium ? null : context.tr('economy.buy_short', fallback: 'Buy ›'),
              accent: indigoAccent,
              onTap: user.isPremium ? null : () { onHaptic(); onOpenHintPacks(); },
            ),
            const SizedBox(height: 6),
            _InventoryFooterLink(
              icon: Icons.vpn_key_rounded,
              label: user.isPremium
                  ? context.tr('store.vip_all_unlocked', fallback: 'All Levels VIP')
                  : context.tr('profile.keys_owned', fallback: '${user.keys} Golden Keys'),
              actionLabel: user.isPremium ? null : context.tr('economy.keys_short', fallback: 'Keys ›'),
              accent: amberAccent,
              onTap: user.isPremium ? null : () { onHaptic(); KeyShopBottomSheet.show(context: context); },
            ),
          ] else
            IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _InventoryFooterLink(
                      icon: Icons.lightbulb_outline_rounded,
                      label: user.isPremium
                          ? context.tr('economy.hints_unlimited', fallback: 'Unlimited Hints')
                          : '${user.hintCount} Hints',
                      actionLabel: user.isPremium ? null : context.tr('economy.buy_short', fallback: 'Buy ›'),
                      accent: indigoAccent,
                      onTap: user.isPremium ? null : () { onHaptic(); onOpenHintPacks(); },
                    ),
                  ),
                  VerticalDivider(width: 14, thickness: 1, color: tokens.divider),
                  Expanded(
                    child: _InventoryFooterLink(
                      icon: Icons.vpn_key_rounded,
                      label: user.isPremium
                          ? context.tr('store.vip_all_unlocked', fallback: 'All Levels VIP')
                          : '${user.keys} Keys',
                      actionLabel: user.isPremium ? null : context.tr('economy.keys_short', fallback: 'Keys ›'),
                      accent: amberAccent,
                      onTap: user.isPremium ? null : () { onHaptic(); KeyShopBottomSheet.show(context: context); },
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

class _CashflowCell extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _CashflowCell({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, softWrap: true, style: textTheme.labelSmall?.copyWith(color: tokens.textSecondary, fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(
          value,
          softWrap: true,
          style: textTheme.labelLarge?.copyWith(color: color, fontWeight: FontWeight.w900, fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ],
    );
  }
}

class _InventoryFooterLink extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? actionLabel;
  final Color accent;
  final VoidCallback? onTap;

  const _InventoryFooterLink({
    required this.icon,
    required this.label,
    required this.actionLabel,
    required this.accent,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 34),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: Row(
            children: [
              Icon(icon, size: 15, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  softWrap: true,
                  style: textTheme.labelSmall?.copyWith(color: tokens.textPrimary, fontWeight: FontWeight.w800, fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ),
              if (actionLabel != null)
                Text(actionLabel!, style: textTheme.labelSmall?.copyWith(color: accent, fontWeight: FontWeight.w900)),
            ],
          ),
        ),
      ),
    );
  }
}
