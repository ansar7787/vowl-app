import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:vowl/core/constants/badge_constants.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Compact status pill inside [AdventureLevelHeroSection].
class AdventureHeroPill extends StatelessWidget {
  final String label;
  final Color ink;
  final Color bg;

  const AdventureHeroPill({
    super.key,
    required this.label,
    required this.ink,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(
        label,
        softWrap: true,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w800,
          color: ink,
          letterSpacing: 0.4,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// 2-column hairline-divided telemetry footer inside [AdventureLevelHeroSection].
class AdventureLevelTelemetryStrip extends StatelessWidget {
  final int nextLevel;
  final int xpNeeded;
  final BadgeData? nextBounty;
  final Color goldAccent;

  const AdventureLevelTelemetryStrip({
    super.key,
    required this.nextLevel,
    required this.xpNeeded,
    required this.nextBounty,
    required this.goldAccent,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final bounty = nextBounty;

    return Container(
      color: tokens.bentoCompartment,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _TelemetryCell(
                eyebrow: context.tr('adventure.next_level_eyebrow', fallback: 'NEXT LEVEL'),
                title: 'Level $nextLevel',
                subtitle: '$xpNeeded XP to go',
              ),
            ),
            VerticalDivider(width: 1, thickness: 1, color: tokens.border),
            Expanded(
              child: bounty == null
                  ? _TelemetryCell(
                      eyebrow: context.tr('adventure.next_bounty_eyebrow', fallback: 'MILESTONE CAP'),
                      title: context.tr('adventure.all_tiers_unlocked', fallback: 'All Tiers Reached'),
                    )
                  : _TelemetryCell(
                      eyebrow: context.tr('adventure.next_bounty_eyebrow', fallback: 'NEXT BOUNTY'),
                      title: 'Level ${bounty.minLevel}',
                      subtitle: '+${NumberFormat.decimalPattern().format(bounty.coinReward)}',
                      subtitleColor: goldAccent,
                      subtitleLeading: const VowlCoinIcon(size: 13),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TelemetryCell extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String? subtitle;
  final Color? subtitleColor;
  final Widget? subtitleLeading;

  const _TelemetryCell({
    required this.eyebrow,
    required this.title,
    this.subtitle,
    this.subtitleColor,
    this.subtitleLeading,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eyebrow,
            softWrap: true,
            style: textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: tokens.textSecondary,
              letterSpacing: 0.9,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            softWrap: true,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: tokens.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (subtitle != null)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (subtitleLeading != null) ...[subtitleLeading!, const SizedBox(width: 4)],
                Flexible(
                  child: Text(
                    subtitle!,
                    softWrap: true,
                    style: textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: subtitleColor ?? tokens.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
