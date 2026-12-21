import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Edge-to-edge Swiss Bento header compartment inside `HomePowerWordCard`
/// combining badge, live progress (`0/10`), and explicit `Full Deck ›` affordance.
class PowerWordHeaderRow extends StatelessWidget {
  final String badgeLabel;
  final String countLabel;
  final String deckLabel;
  final bool allDone;
  final bool isLocked;
  final Color indigoInk;
  final Color emeraldInk;
  final Color amberInk;
  final VoidCallback onOpenDailyWords;

  const PowerWordHeaderRow({
    super.key,
    required this.badgeLabel,
    required this.countLabel,
    required this.deckLabel,
    this.allDone = false,
    this.isLocked = false,
    required this.indigoInk,
    required this.emeraldInk,
    required this.amberInk,
    required this.onOpenDailyWords,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final statusAccent = allDone
        ? emeraldInk
        : (isLocked ? amberInk : indigoInk);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5.5),
      decoration: BoxDecoration(
        color: tokens.bentoCompartment,
        border: Border(bottom: BorderSide(color: tokens.border, width: 1.0)),
      ),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: 8,
          runSpacing: 4,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: statusAccent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    badgeLabel,
                    softWrap: true,
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: tokens.textPrimary,
                      letterSpacing: 0.45,
                    ),
                  ),
                ),
              ],
            ),
            InkWell(
              onTap: onOpenDailyWords,
              borderRadius: BorderRadius.circular(7),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: tokens.border, width: 1.0),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      countLabel,
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: statusAccent,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (allDone) ...[
                      const SizedBox(width: 3),
                      Icon(Icons.check_circle_rounded, size: 12, color: emeraldInk),
                    ],
                    Container(
                      width: 1,
                      height: 10,
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      color: tokens.divider,
                    ),
                    Text(
                      deckLabel,
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: indigoInk,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 3-choice inline bar inside `HomePowerWordCard`.
class PowerWordChoiceBar extends StatelessWidget {
  final List<String> options;
  final Set<String> wrongOptions;
  final bool wideRow;
  final bool isDark;
  final ValueChanged<String> onChoiceTap;

  const PowerWordChoiceBar({
    super.key,
    required this.options,
    required this.wrongOptions,
    required this.wideRow,
    required this.isDark,
    required this.onChoiceTap,
  });

  @override
  Widget build(BuildContext context) {
    if (!wideRow) {
      return Wrap(
        spacing: 6,
        runSpacing: 6,
        children: options
            .map(
              (opt) => PowerWordChoicePill(
                label: opt,
                isWrong: wrongOptions.contains(opt),
                isDark: isDark,
                onTap: () => onChoiceTap(opt),
              ),
            )
            .toList(),
      );
    }
    return Row(
      children: [
        for (int i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: PowerWordChoicePill(
              label: options[i],
              isWrong: wrongOptions.contains(options[i]),
              isDark: isDark,
              center: true,
              onTap: () => onChoiceTap(options[i]),
            ),
          ),
        ],
      ],
    );
  }
}

/// Tappable choice pill inside `HomePowerWordCard`.
class PowerWordChoicePill extends StatelessWidget {
  final String label;
  final bool isWrong;
  final bool isDark;
  final bool center;
  final Color? foregroundColor;
  final VoidCallback onTap;

  const PowerWordChoicePill({
    super.key,
    required this.label,
    required this.isWrong,
    required this.isDark,
    this.center = false,
    this.foregroundColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final bg = isWrong ? tokens.errorContainer : tokens.bentoCompartment;
    final border = isWrong ? tokens.error : tokens.border;
    final fg = isWrong
        ? (isDark ? Colors.white : AppColors.rose700)
        : (foregroundColor ?? tokens.textPrimary);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        constraints: const BoxConstraints(minHeight: 34),
        alignment: center ? Alignment.center : AlignmentDirectional.centerStart,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: border),
        ),
        child: Text(
          label,
          textAlign: center ? TextAlign.center : TextAlign.start,
          softWrap: true,
          style: textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: fg,
          ),
        ),
      ),
    );
  }
}

/// Compact TTS audio / translate chip inside `HomePowerWordCard` matched in
/// height (`34dp`), radius (`9`), and border rhythm to [PowerWordChoicePill].
class PowerWordAudioChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const PowerWordAudioChip({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        constraints: const BoxConstraints(minHeight: 34),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: tokens.bentoCompartment,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: tokens.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
