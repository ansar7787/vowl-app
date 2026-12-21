import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Baseline-aligned KPI headline row with a right-side tabular stat.
class KpiHeadlineRow extends StatelessWidget {
  final String primary;
  final String? trailing;
  final TextStyle? primaryStyle;
  final Color trailingColor;
  final TextTheme textTheme;

  const KpiHeadlineRow({
    super.key,
    required this.primary,
    this.trailing,
    required this.primaryStyle,
    required this.trailingColor,
    required this.textTheme,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: 6,
        runSpacing: 2,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(primary, softWrap: true, style: primaryStyle),
          if (trailing != null)
            Text(
              trailing!,
              softWrap: true,
              style: textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: trailingColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
        ],
      ),
    );
  }
}

/// Equal-height 3-compartment Clean Swiss Bento KPI cell:
/// 1) Top header strip (`[■] LABEL` + `›`),
/// 2) Body telemetry (`headline`, `4px` `VowlProgressBar`, `statusLine`),
/// 3) Bottom link strip (`bottomLabel` `›`) with its own tap target.
class KpiCellCard extends StatelessWidget {
  final Color backgroundColor;
  final Color dotColor;
  final String eyebrowLabel;
  final Color chevronColor;
  final Widget headline;
  final double progress;
  final Color progressColor;
  final String statusLine;
  final Color statusColor;
  final String bottomLabel;
  final Color bottomColor;
  final VoidCallback onBottomTap;
  final bool expandBody;
  final VoidCallback onTap;

  const KpiCellCard({
    super.key,
    required this.backgroundColor,
    required this.dotColor,
    required this.eyebrowLabel,
    required this.chevronColor,
    required this.headline,
    required this.progress,
    required this.progressColor,
    required this.statusLine,
    required this.statusColor,
    required this.bottomLabel,
    required this.bottomColor,
    required this.onBottomTap,
    this.expandBody = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    final body = Padding(
      padding: const EdgeInsets.fromLTRB(12, 7, 12, 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: expandBody
            ? MainAxisAlignment.spaceBetween
            : MainAxisAlignment.start,
        mainAxisSize: expandBody ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              headline,
              const SizedBox(height: 5),
              VowlProgressBar(
                progress: progress,
                height: 4,
                activeColor: progressColor,
                trackColor: tokens.divider,
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            statusLine,
            softWrap: true,
            style: textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: statusColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );

    return VowlBentoCard(
      backgroundColor: backgroundColor,
      borderRadius: 16,
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: expandBody ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: tokens.bentoCompartment,
              border: Border(
                bottom: BorderSide(color: tokens.border, width: 1.0),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: dotColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    eyebrowLabel,
                    softWrap: true,
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: tokens.textSecondary,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 15, color: chevronColor),
              ],
            ),
          ),
          if (expandBody) Expanded(child: body) else body,
          InkWell(
            onTap: onBottomTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: tokens.bentoCompartment,
                border: Border(
                  top: BorderSide(color: tokens.border, width: 1.0),
                ),
              ),
              child: Text(
                bottomLabel,
                softWrap: true,
                style: textTheme.labelSmall?.copyWith(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: bottomColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
