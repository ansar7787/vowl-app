import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Shared 2-column Clean Swiss Bento tile used across Home's Skill Practice
/// 2x2 grid with equalized `tokens.bentoCompartment` header strip, title, 3.5px
/// progress bar, and real level/star telemetry.
class HomeQuickBentoTile extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String footer;
  final double progress;
  final Color accent;
  final Color? footerColor;
  final bool tabularFooter;
  final bool expandBody;
  final VoidCallback onTap;

  const HomeQuickBentoTile({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.footer,
    this.progress = 0.0,
    required this.accent,
    required this.onTap,
    this.footerColor,
    this.tabularFooter = false,
    this.expandBody = true,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    final body = Padding(
      padding: const EdgeInsets.fromLTRB(10, 5, 10, 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: expandBody
            ? MainAxisAlignment.spaceBetween
            : MainAxisAlignment.start,
        mainAxisSize: expandBody ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Text(
            title,
            softWrap: true,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: tokens.textPrimary,
              height: 1.15,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 5),
              VowlProgressBar(
                progress: progress,
                height: 3.5,
                activeColor: accent,
                trackColor: tokens.divider,
              ),
              const SizedBox(height: 3.5),
              Text(
                footer,
                softWrap: true,
                style: textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: footerColor ?? tokens.textSecondary,
                  fontFeatures: tabularFooter
                      ? const [FontFeature.tabularFigures()]
                      : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return VowlBentoCard(
      borderRadius: 16,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: expandBody
            ? MainAxisAlignment.spaceBetween
            : MainAxisAlignment.start,
        mainAxisSize: expandBody ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
            decoration: BoxDecoration(
              color: tokens.bentoCompartment,
              border: Border(
                bottom: BorderSide(color: tokens.border, width: 1.0),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    eyebrow,
                    softWrap: true,
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: accent,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (expandBody) Expanded(child: body) else body,
        ],
      ),
    );
  }
}

/// Clean Swiss Bento 4-row action card shared identically by `1v1 Word Duel`
/// and `Word Bank` so both pair cards match 1:1 in structure, padding,
/// icon/pill alignment, and bottom hairline dock geometry.
class HomeBentoToolCard extends StatelessWidget {
  final IconData icon;
  final Widget? leadingSlot;
  final Color accentColor;
  final String badgeText;
  final String title;
  final String subtitle;
  final Widget? subtitleWidget;
  final Color? subtitleColor;
  final VoidCallback onCardTap;
  final String footerLinkText;
  final Widget? footerSlot;
  final VoidCallback onFooterTap;

  const HomeBentoToolCard({
    super.key,
    required this.icon,
    this.leadingSlot,
    required this.accentColor,
    required this.badgeText,
    required this.title,
    required this.subtitle,
    this.subtitleWidget,
    this.subtitleColor,
    required this.onCardTap,
    required this.footerLinkText,
    this.footerSlot,
    required this.onFooterTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return VowlBentoCard(
      borderRadius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          InkWell(
            onTap: onCardTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(11, 9, 11, 7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      leadingSlot ??
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: tokens.bentoCompartment,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: tokens.border,
                                width: 1.0,
                              ),
                            ),
                            child: Icon(icon, size: 15, color: accentColor),
                          ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.bentoCompartment,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: tokens.border,
                              width: 1.0,
                            ),
                          ),
                          child: Text(
                            badgeText,
                            maxLines: 1,
                            softWrap: false,
                            style: textTheme.labelSmall?.copyWith(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: accentColor,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    softWrap: true,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  subtitleWidget ??
                      Text(
                        subtitle,
                        maxLines: 1,
                        softWrap: false,
                        style: textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: subtitleColor ?? tokens.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                ],
              ),
            ),
          ),
          InkWell(
            onTap: onFooterTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 29),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              alignment: AlignmentDirectional.centerStart,
              decoration: BoxDecoration(
                color: tokens.bentoCompartment,
                border: Border(
                  top: BorderSide(color: tokens.border, width: 1.0),
                ),
              ),
              child:
                  footerSlot ??
                  Text(
                    footerLinkText,
                    maxLines: 1,
                    softWrap: false,
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 11.0,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                      letterSpacing: -0.2,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
