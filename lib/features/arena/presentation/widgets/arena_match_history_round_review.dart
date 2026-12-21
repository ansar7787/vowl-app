import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_color_tokens.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/arena/domain/entities/arena_challenge.dart';

/// Interactive 7-round chip strip rendered inside [ArenaMatchHistoryTile].
class ArenaMatchHistoryRoundChips extends StatelessWidget {
  final List<ArenaRoundResult> rounds;
  final int? selectedIndex;
  final ValueChanged<int> onToggleRound;

  const ArenaMatchHistoryRoundChips({
    super.key,
    required this.rounds,
    required this.selectedIndex,
    required this.onToggleRound,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 4.0;
        final slots = rounds.length <= 7 ? 7 : rounds.length;
        final chipWidth = ((constraints.maxWidth - gap * (slots - 1)) / slots)
            .floorToDouble()
            .clamp(24.0, 56.0);
        final compact = chipWidth < 50;

        if (rounds.length <= 7) {
          return Row(
            children: [
              for (int idx = 0; idx < rounds.length; idx++) ...[
                if (idx > 0) const SizedBox(width: gap),
                Expanded(
                  child: _RoundChip(
                    idx: idx,
                    round: rounds[idx],
                    width: null,
                    compact: compact,
                    isSelected: selectedIndex == idx,
                    tokens: tokens,
                    textTheme: textTheme,
                    onTap: () => onToggleRound(idx),
                  ),
                ),
              ],
            ],
          );
        }

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (int idx = 0; idx < rounds.length; idx++)
              _RoundChip(
                idx: idx,
                round: rounds[idx],
                width: chipWidth,
                compact: compact,
                isSelected: selectedIndex == idx,
                tokens: tokens,
                textTheme: textTheme,
                onTap: () => onToggleRound(idx),
              ),
          ],
        );
      },
    );
  }
}

class _RoundChip extends StatelessWidget {
  final int idx;
  final ArenaRoundResult round;
  final double? width;
  final bool compact;
  final bool isSelected;
  final AppColorTokens tokens;
  final TextTheme textTheme;
  final VoidCallback onTap;

  const _RoundChip({
    required this.idx,
    required this.round,
    required this.width,
    required this.compact,
    required this.isSelected,
    required this.tokens,
    required this.textTheme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final chipColor = round.isCorrect ? tokens.success : tokens.error;
    return GestureDetector(
      key: ValueKey('arena_history_round_chip_$idx'),
      onTap: onTap,
      child: Container(
        width: width,
        height: 28,
        padding: EdgeInsets.symmetric(horizontal: compact ? 2.0 : 4.0, vertical: 2.0),
        decoration: BoxDecoration(
          color: chipColor.withValues(alpha: isSelected ? 0.22 : 0.10),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: chipColor.withValues(alpha: isSelected ? 0.90 : 0.30),
            width: isSelected ? 1.3 : 1.0,
          ),
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(round.mechanic.iconData, size: compact ? 10 : 11, color: chipColor),
              SizedBox(width: compact ? 1.5 : 2.5),
              if (round.rapidCorrectItems != null)
                Flexible(
                  child: Text(
                    compact ? '${round.rapidCorrectItems}' : '${round.rapidCorrectItems}/${round.rapidTotalItems ?? 6}',
                    maxLines: 1,
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: chipColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                )
              else
                Icon(round.isCorrect ? LucideIcons.check : LucideIcons.x, size: compact ? 10 : 11, color: chipColor),
            ],
          ),
        ),
      ),
    );
  }
}

/// Inline expandable Swiss Bento review drawer for a tapped round chip.
class ArenaRoundReviewBox extends StatelessWidget {
  final ArenaRoundResult round;
  final bool isDark;
  final bool isMidnight;
  final Color borderColor;
  final Color textPrimary;
  final Color textSecondary;

  const ArenaRoundReviewBox({
    super.key,
    required this.round,
    required this.isDark,
    required this.isMidnight,
    required this.borderColor,
    required this.textPrimary,
    required this.textSecondary,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final statusColor = round.isCorrect ? tokens.success : tokens.error;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(round.mechanic.iconData, size: 13, color: statusColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  round.mechanic.displayName,
                  softWrap: true,
                  style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w800, color: statusColor),
                ),
              ),
            ],
          ),
          if (round.prompt?.isNotEmpty ?? false) ...[
            const SizedBox(height: 4),
            Text(round.prompt!, softWrap: true, style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600, color: tokens.textPrimary)),
          ],
          if (round.correctAnswer?.isNotEmpty ?? false) ...[
            const SizedBox(height: 3),
            Text('Answer: ${round.correctAnswer!}', softWrap: true, style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w800, color: tokens.success)),
          ],
          if (round.explanation?.isNotEmpty ?? false) ...[
            const SizedBox(height: 3),
            Text(round.explanation!, softWrap: true, style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary)),
          ],
        ],
      ),
    );
  }
}
