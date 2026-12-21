import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Top header + `Last Week Winners | Prize Tiers` segmented switcher for
/// [LastWeekWinnersBottomSheet].
class LastWeekWinnersHeader extends StatelessWidget {
  final String dateRange;
  final int tabIndex;
  final Color activeBg;
  final VoidCallback onClose;
  final ValueChanged<int> onTabChanged;

  const LastWeekWinnersHeader({
    super.key,
    required this.dateRange,
    required this.tabIndex,
    required this.activeBg,
    required this.onClose,
    required this.onTabChanged,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: tokens.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr(
                      'leaderboard.weekly_league_sheet_title',
                      fallback: 'Weekly League',
                    ),
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: tokens.textPrimary,
                    ),
                  ),
                  Text(
                    dateRange,
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onClose,
              icon: Icon(Icons.close_rounded, color: tokens.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: tokens.bentoCompartment,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: tokens.border, width: 1.0),
          ),
          child: Row(
            children: [
              _TabItem(
                label: context.tr(
                  'leaderboard.last_week_winners',
                  fallback: 'Last Week Winners',
                ),
                selected: tabIndex == 0,
                activeBg: activeBg,
                onTap: () => onTabChanged(0),
              ),
              _TabItem(
                label: context.tr(
                  'leaderboard.prize_tiers',
                  fallback: 'Prize Tiers',
                ),
                selected: tabIndex == 1,
                activeBg: activeBg,
                onTap: () => onTabChanged(1),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TabItem extends StatelessWidget {
  final String label;
  final bool selected;
  final Color activeBg;
  final VoidCallback onTap;

  const _TabItem({
    required this.label,
    required this.selected,
    required this.activeBg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: Material(
        color: selected ? activeBg : Colors.transparent,
        borderRadius: BorderRadius.circular(7),
        child: InkWell(
          borderRadius: BorderRadius.circular(7),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            child: Text(
              label,
              textAlign: TextAlign.center,
              softWrap: true,
              style: textTheme.labelMedium?.copyWith(
                fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                color: selected ? Colors.white : tokens.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
