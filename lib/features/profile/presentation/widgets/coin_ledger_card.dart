import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/coin_ledger_helper.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/profile/domain/utils/coin_ledger_localizer.dart';

/// Filterable Clean Swiss Bento transaction ledger (`All | Earned | Spent`) (`<= 230` lines).
class CoinLedgerCard extends StatefulWidget {
  final UserEntity user;
  final VoidCallback onHaptic;

  const CoinLedgerCard({super.key, required this.user, required this.onHaptic});

  @override
  State<CoinLedgerCard> createState() => _CoinLedgerCardState();
}

class _CoinLedgerCardState extends State<CoinLedgerCard> {
  CoinLedgerFilter _filter = CoinLedgerFilter.all;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final roseAccent = isDark ? const Color(0xFFFB7185) : const Color(0xFFDC2626);

    final items = CoinLedgerLocalizer.filterHistory(widget.user.coinHistory, _filter);
    final fmt = NumberFormat.decimalPattern();
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final wrapHeader = MediaQuery.sizeOf(context).width < 360 || scale >= 1.5;

    final titleText = Text(
      context.tr('economy.coin_ledger', fallback: 'Activity Ledger'),
      softWrap: true,
      style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900, color: tokens.textPrimary),
    );

    final filterRail = Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: tokens.border, width: 1.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _FilterPill(
            label: context.tr('games.filter_all', fallback: 'All'),
            selected: _filter == CoinLedgerFilter.all,
            activeColor: indigoAccent,
            onTap: () { widget.onHaptic(); setState(() => _filter = CoinLedgerFilter.all); },
          ),
          _FilterPill(
            label: context.tr('economy.earned_tab', fallback: 'Earned'),
            selected: _filter == CoinLedgerFilter.earned,
            activeColor: indigoAccent,
            onTap: () { widget.onHaptic(); setState(() => _filter = CoinLedgerFilter.earned); },
          ),
          _FilterPill(
            label: context.tr('economy.spent_tab', fallback: 'Spent'),
            selected: _filter == CoinLedgerFilter.spent,
            activeColor: indigoAccent,
            onTap: () { widget.onHaptic(); setState(() => _filter = CoinLedgerFilter.spent); },
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (wrapHeader) ...[
          titleText,
          const SizedBox(height: 8),
          Align(alignment: AlignmentDirectional.centerStart, child: filterRail),
        ] else
          Row(
            children: [
              Expanded(child: titleText),
              const SizedBox(width: 8),
              filterRail,
            ],
          ),
        const SizedBox(height: 8),
        VowlBentoCard(
          borderRadius: 16,
          child: items.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.receipt_long_rounded, size: 28, color: tokens.textDisabled),
                      const SizedBox(height: 8),
                      Text(
                        _filter == CoinLedgerFilter.all
                            ? context.tr('economy.no_transactions', fallback: 'No transactions yet')
                            : context.tr('economy.no_filtered_txns', fallback: 'No matching transactions yet'),
                        textAlign: TextAlign.center,
                        softWrap: true,
                        style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.tr('economy.earn_first_coins', fallback: 'Complete a quest to earn your first coins!'),
                        textAlign: TextAlign.center,
                        softWrap: true,
                        style: textTheme.labelSmall?.copyWith(color: tokens.textSecondary, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int i = 0; i < items.length; i++) ...[
                      if (i > 0) Divider(height: 1, thickness: 1, color: tokens.divider),
                      _LedgerRow(
                        txn: items[i],
                        fmt: fmt,
                        emeraldAccent: emeraldAccent,
                        roseAccent: roseAccent,
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: selected ? activeColor : Colors.transparent,
      borderRadius: BorderRadius.circular(7),
      child: InkWell(
        borderRadius: BorderRadius.circular(7),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
              color: selected ? Colors.white : tokens.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _LedgerRow extends StatelessWidget {
  final Map<String, dynamic> txn;
  final NumberFormat fmt;
  final Color emeraldAccent;
  final Color roseAccent;

  const _LedgerRow({
    required this.txn,
    required this.fmt,
    required this.emeraldAccent,
    required this.roseAccent,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final amount = (txn['amount'] as num?)?.toInt() ?? 0;
    final isEarned = CoinLedgerLocalizer.isEarnedTxn(txn);
    final rawKey = (txn['titleKey'] as String?) ?? (txn['title'] as String?) ?? 'Transaction';
    final title = CoinLedgerLocalizer.localizeTransactionKey(context, rawKey, txn);
    final dt = CoinLedgerHelper.parseTransactionDate(txn);
    final relTime = dt != null ? CoinLedgerLocalizer.relativeTime(context, dt) : '';
    final color = isEarned ? emeraldAccent : roseAccent;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: tokens.border, width: 1.0),
            ),
            child: Icon(isEarned ? Icons.add_rounded : Icons.remove_rounded, size: 15, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, softWrap: true, style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary)),
                if (relTime.isNotEmpty)
                  Text(relTime, softWrap: true, style: textTheme.labelSmall?.copyWith(color: tokens.textSecondary, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const VowlCoinIcon(size: 13),
              const SizedBox(width: 4),
              Text(
                '${isEarned ? '+' : '-'}${fmt.format(amount.abs())}',
                style: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: color,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
