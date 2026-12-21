import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_button_spinner.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Single hairline-divided XP multiplier boost row inside [AdventureStoreSection].
class AdventureXpBoostRow extends StatelessWidget {
  final String title;
  final String description;
  final int cost;
  final IconData icon;
  final Color accent;
  final bool isLocked;
  final bool isActive;
  final bool isProcessing;
  final String? statusLabel;
  final Color activeColor;
  final Color goldAccent;
  final VoidCallback? onTap;

  const AdventureXpBoostRow({
    super.key,
    required this.title,
    required this.description,
    required this.cost,
    required this.icon,
    required this.accent,
    required this.isLocked,
    required this.isActive,
    required this.isProcessing,
    required this.statusLabel,
    required this.activeColor,
    required this.goldAccent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final priceText = NumberFormat.decimalPattern().format(cost);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isLocked ? tokens.bentoCompartment : accent.withValues(alpha: isDark ? 0.16 : 0.10),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: isLocked ? tokens.border : accent.withValues(alpha: 0.28)),
                ),
                child: isProcessing
                    ? Center(child: VowlButtonSpinner(size: 18, color: accent))
                    : Icon(icon, size: 19, color: isLocked ? tokens.textTertiary : accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      softWrap: true,
                      style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      softWrap: true,
                      style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500, color: tokens.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              if (isActive)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: activeColor.withValues(alpha: isDark ? 0.16 : 0.10),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: activeColor.withValues(alpha: 0.28)),
                  ),
                  child: Text(
                    statusLabel ?? 'ACTIVE',
                    style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800, color: activeColor),
                  ),
                )
              else if (isLocked)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: tokens.bentoCompartment,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: tokens.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.lock, size: 11, color: tokens.textSecondary),
                      const SizedBox(width: 4),
                      Text(
                        statusLabel ?? 'Locked',
                        style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800, color: tokens.textSecondary),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: tokens.rewardContainer,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: goldAccent.withValues(alpha: 0.35)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const VowlCoinIcon(size: 13),
                      const SizedBox(width: 4),
                      Text(
                        priceText,
                        style: textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
