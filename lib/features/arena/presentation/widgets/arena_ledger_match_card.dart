import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/arena/presentation/utils/arena_ledger_history_helper.dart';

export 'package:vowl/features/arena/presentation/utils/arena_ledger_history_helper.dart';

/// Clean Swiss Bento card representing one coin-ledger Arena match entry.
class ArenaLedgerMatchCard extends StatefulWidget {
  final ArenaLedgerMatchEntry entry;
  final bool isDark;
  final bool isMidnight;
  final VoidCallback? onTap;
  final bool expandable;
  final bool initiallyExpanded;

  const ArenaLedgerMatchCard({
    super.key,
    required this.entry,
    required this.isDark,
    this.isMidnight = false,
    this.onTap,
    this.expandable = false,
    this.initiallyExpanded = false,
  });

  @override
  State<ArenaLedgerMatchCard> createState() => _ArenaLedgerMatchCardState();
}

class _ArenaLedgerMatchCardState extends State<ArenaLedgerMatchCard> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final entry = widget.entry;
    final goldAccent = context.isDark
        ? AppColors.amber400
        : AppColors.amber600;
    final brandAccent = context.isDark
        ? AppColors.indigo400
        : AppColors.indigo600;

    final String label;
    final String subtitle;
    final String amountText;
    final Color statusColor;
    final IconData statusIcon;

    switch (entry.outcome) {
      case ArenaLedgerMatchOutcome.win:
        label = entry.isPerfect
            ? 'Perfect Win'
            : context.tr('arena.victory', fallback: 'Victory');
        subtitle = '+${entry.amount} Coins · +5 XP';
        amountText = '+${entry.amount}';
        statusColor = tokens.success;
        statusIcon = entry.isPerfect ? LucideIcons.medal : LucideIcons.trophy;
      case ArenaLedgerMatchOutcome.loss:
        label = context.tr('arena.defeat', fallback: 'Defeat');
        subtitle = '+${entry.amount} Coins consolation';
        amountText = '+${entry.amount}';
        statusColor = tokens.error;
        statusIcon = LucideIcons.shieldAlert;
      case ArenaLedgerMatchOutcome.draw:
        label = context.tr('arena.draw', fallback: 'Draw');
        subtitle = '+${entry.amount} Coins refunded';
        amountText = '+${entry.amount}';
        statusColor = goldAccent;
        statusIcon = LucideIcons.equal;
      case ArenaLedgerMatchOutcome.stake:
        label = 'Match Entry';
        subtitle = '${entry.amount.abs()} Coins staked';
        amountText = '-${entry.amount.abs()}';
        statusColor = tokens.error;
        statusIcon = LucideIcons.arrowDownRight;
    }

    final timeAgo = ArenaLedgerHistoryHelper.formatRelativeTime(
      context,
      entry.timestamp,
    );
    final fullDateTime = ArenaLedgerHistoryHelper.formatDateTime(
      entry.timestamp,
    );
    final net = entry.netCoins;
    final netLabel = net >= 0 ? '+$net net' : '$net net';

    final VoidCallback? effectiveTap = widget.onTap ??
        (widget.expandable
            ? () => setState(() => _expanded = !_expanded)
            : null);

    return VowlBentoCard(
      onTap: effectiveTap,
      borderRadius: 14,
      borderColor: _expanded
          ? brandAccent.withValues(alpha: 0.45)
          : tokens.border,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(statusIcon, size: 16, color: statusColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      softWrap: true,
                      style: textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: statusColor,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      softWrap: true,
                      style: textTheme.labelSmall?.copyWith(
                        color: tokens.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const VowlCoinIcon(size: 12),
                      const SizedBox(width: 3),
                      Text(
                        amountText,
                        style: textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: statusColor,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  if (timeAgo.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      timeAgo,
                      style: textTheme.labelSmall?.copyWith(
                        fontSize: 10.5,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
              if (effectiveTap != null) ...[
                const SizedBox(width: 6),
                Icon(
                  widget.expandable
                      ? (_expanded
                            ? LucideIcons.chevronUp
                            : LucideIcons.chevronDown)
                      : LucideIcons.chevronRight,
                  size: 14,
                  color: tokens.textTertiary,
                ),
              ],
            ],
          ),
          if (widget.expandable && _expanded) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: tokens.bentoCompartment,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: tokens.borderSubtle),
              ),
              child: Row(
                children: [
                  const VowlCoinIcon(size: 13),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      entry.outcome == ArenaLedgerMatchOutcome.stake
                          ? '30 coins staked'
                          : 'Entry 30 · Payout +${entry.amount} ($netLabel)',
                      softWrap: true,
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: tokens.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  if (fullDateTime.isNotEmpty)
                    Text(
                      fullDateTime,
                      style: textTheme.labelSmall?.copyWith(
                        color: tokens.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
