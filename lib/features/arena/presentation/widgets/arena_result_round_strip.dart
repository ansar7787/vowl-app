import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/arena/domain/entities/arena_challenge.dart';

/// Interactive Clean Swiss Bento Round Breakdown panel for [ArenaResultDialog].
class ArenaResultRoundStrip extends StatefulWidget {
  final List<ArenaRoundResult> roundResults;

  const ArenaResultRoundStrip({super.key, required this.roundResults});

  @override
  State<ArenaResultRoundStrip> createState() => _ArenaResultRoundStripState();
}

class _ArenaResultRoundStripState extends State<ArenaResultRoundStrip> {
  int? _selectedIdx;

  @override
  Widget build(BuildContext context) {
    final rounds = widget.roundResults;
    if (rounds.isEmpty) return const SizedBox.shrink();

    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final selected = (_selectedIdx != null &&
            _selectedIdx! >= 0 &&
            _selectedIdx! < rounds.length)
        ? rounds[_selectedIdx!]
        : null;

    return VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'ROUND BREAKDOWN',
                  softWrap: true,
                  style: textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: tokens.textTertiary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Tap a round',
                style: textTheme.labelSmall?.copyWith(
                  fontSize: 10.5,
                  color: tokens.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 4.0;
              final slots = rounds.length <= 7 ? 7 : rounds.length;
              final chipWidth = ((constraints.maxWidth - gap * (slots - 1)) / slots)
                  .floorToDouble()
                  .clamp(24.0, 56.0);

              final chips = [
                for (int idx = 0; idx < rounds.length; idx++)
                  _RoundPill(
                    key: ValueKey('arena_result_round_chip_$idx'),
                    round: rounds[idx],
                    isSelected: _selectedIdx == idx,
                    width: chipWidth,
                    onTap: () => setState(
                      () => _selectedIdx = _selectedIdx == idx ? null : idx,
                    ),
                  ),
              ];

              if (rounds.length <= 7) {
                return Row(
                  children: [
                    for (int i = 0; i < chips.length; i++) ...[
                      if (i > 0) const SizedBox(width: gap),
                      Expanded(child: chips[i]),
                    ],
                  ],
                );
              }
              return Wrap(spacing: gap, runSpacing: gap, children: chips);
            },
          ),
          if (selected != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: tokens.bentoCompartment,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: tokens.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        selected.mechanic.iconData,
                        size: 13,
                        color: selected.isCorrect ? tokens.success : tokens.error,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${selected.mechanic.displayName} · +${selected.myPoints} pts',
                          style: textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: selected.isCorrect
                                ? tokens.success
                                : tokens.error,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (selected.prompt?.isNotEmpty ?? false) ...[
                    const SizedBox(height: 4),
                    Text(
                      selected.prompt!,
                      softWrap: true,
                      style: textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ],
                  if (selected.correctAnswer?.isNotEmpty ?? false) ...[
                    const SizedBox(height: 3),
                    Text(
                      'Answer: ${selected.correctAnswer!}',
                      softWrap: true,
                      style: textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: tokens.success,
                      ),
                    ),
                  ],
                  if (selected.explanation?.isNotEmpty ?? false) ...[
                    const SizedBox(height: 3),
                    Text(
                      selected.explanation!,
                      softWrap: true,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RoundPill extends StatelessWidget {
  final ArenaRoundResult round;
  final bool isSelected;
  final double width;
  final VoidCallback onTap;

  const _RoundPill({
    super.key,
    required this.round,
    required this.isSelected,
    required this.width,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final color = round.isCorrect ? tokens.success : tokens.error;
    final compact = width < 50;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 28,
        padding: EdgeInsets.symmetric(horizontal: compact ? 2 : 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isSelected ? 0.22 : 0.10),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: color.withValues(alpha: isSelected ? 0.90 : 0.30),
            width: isSelected ? 1.4 : 1.0,
          ),
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                round.mechanic.iconData,
                size: compact ? 10 : 11,
                color: color,
              ),
              SizedBox(width: compact ? 1.5 : 2.5),
              if (round.rapidCorrectItems != null)
                Text(
                  compact
                      ? '${round.rapidCorrectItems}'
                      : '${round.rapidCorrectItems}/${round.rapidTotalItems ?? 6}',
                  style: textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: color,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                )
              else
                Icon(
                  round.isCorrect ? LucideIcons.check : LucideIcons.x,
                  size: compact ? 10 : 11,
                  color: color,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
