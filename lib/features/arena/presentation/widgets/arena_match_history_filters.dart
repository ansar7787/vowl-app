import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

enum ArenaHistoryFilter { all, wins, losses, draws }

/// Clean Swiss Bento horizontal filter strip for [ArenaMatchHistoryScreen].
class ArenaHistoryFilterStrip extends StatelessWidget {
  final ArenaHistoryFilter selected;
  final ValueChanged<ArenaHistoryFilter> onChanged;

  const ArenaHistoryFilterStrip({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final labels = const {
      ArenaHistoryFilter.all: 'All',
      ArenaHistoryFilter.wins: 'Wins',
      ArenaHistoryFilter.losses: 'Losses',
      ArenaHistoryFilter.draws: 'Draws',
    };

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          for (int i = 0; i < ArenaHistoryFilter.values.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            _FilterPill(
              label: labels[ArenaHistoryFilter.values[i]]!,
              selected: selected == ArenaHistoryFilter.values[i],
              onTap: () => onChanged(ArenaHistoryFilter.values[i]),
            ),
          ],
        ],
      ),
    );
  }
}

/// Clean Swiss Bento empty / error state card for [ArenaMatchHistoryScreen].
class ArenaHistoryEmptyCard extends StatelessWidget {
  final bool loadError;
  final VoidCallback onRetry;

  const ArenaHistoryEmptyCard({
    super.key,
    required this.loadError,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final brandAccent = context.isDark ? AppColors.indigo400 : AppColors.indigo600;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: VowlBentoCard(
          borderRadius: 18,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(loadError ? LucideIcons.wifiOff : LucideIcons.swords, size: 30, color: brandAccent),
              const SizedBox(height: 10),
              Text(
                loadError
                    ? 'Could Not Load Match History'
                    : context.tr('arena.match_history_empty', fallback: 'No Match History Yet'),
                textAlign: TextAlign.center,
                style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
              ),
              const SizedBox(height: 4),
              Text(
                loadError
                    ? 'Check your connection and try again.'
                    : 'Complete a 7-round match to review round-by-round results here.',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
              ),
              if (loadError) ...[
                const SizedBox(height: 14),
                VowlBentoButton(label: 'Retry', minHeight: 42, expandWidth: false, onTap: onRetry),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final brandAccent = context.isDark ? AppColors.indigo400 : AppColors.indigo600;

    return Material(
      color: selected ? AppColors.indigo600 : tokens.bentoCompartment,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: selected ? brandAccent : tokens.borderSubtle),
          ),
          child: Text(
            label,
            style: textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : tokens.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
