import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/presentation/widgets/vowl_micro_loader.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/category_games_logic.dart';

/// Shared compact 1-row Clean Swiss Bento reward claim banner used by both
/// [WeeklyLeagueRewardHomeCard] and the VIP Member Bonus card in [HomePriorityBanner].
class HomeCompactRewardBanner extends StatelessWidget {
  final IconData badgeIcon;
  final Color badgeColor;
  final String heading;
  final Color headingColor;
  final int coins;
  final IconData? secondaryIcon;
  final String? secondaryLabel;
  final Color? secondaryColor;
  final String ctaLabel;
  final GlobalKey? claimButtonKey;
  final bool isClaiming;
  final VoidCallback onClaim;

  const HomeCompactRewardBanner({
    super.key,
    required this.badgeIcon,
    required this.badgeColor,
    required this.heading,
    required this.headingColor,
    required this.coins,
    this.secondaryIcon,
    this.secondaryLabel,
    this.secondaryColor,
    required this.ctaLabel,
    this.claimButtonKey,
    this.isClaiming = false,
    required this.onClaim,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final buttonBg = isDark ? AppColors.indigo500 : AppColors.indigo600;
    final indigoInk = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final resolvedSecondaryColor = secondaryColor ?? indigoInk;

    final badgeWidget = Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tokens.border, width: 1.0),
      ),
      child: Center(child: Icon(badgeIcon, size: 18, color: badgeColor)),
    );

    final formattedCoins = CategoryGamesLogic.formatNumber(coins);
    final hasSecondary = secondaryLabel != null && secondaryLabel!.trim().isNotEmpty;
    final infoColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          heading,
          softWrap: true,
          style: textTheme.labelSmall?.copyWith(
            fontSize: 10.5,
            height: 1.15,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
            color: headingColor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 3),
        Wrap(
          spacing: 8,
          runSpacing: 3,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const VowlCoinIcon(size: 14),
                const SizedBox(width: 4),
                Text(
                  formattedCoins,
                  style: textTheme.titleSmall?.copyWith(
                    fontSize: 14,
                    height: 1.15,
                    fontWeight: FontWeight.w900,
                    color: tokens.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            if (hasSecondary) ...[
              Container(width: 1, height: 12, color: tokens.divider),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (secondaryIcon != null) ...[
                    Icon(secondaryIcon, size: 13.5, color: resolvedSecondaryColor),
                    const SizedBox(width: 3),
                  ],
                  Text(
                    secondaryLabel!,
                    style: textTheme.labelMedium?.copyWith(
                      fontSize: 12,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      color: resolvedSecondaryColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ],
    );

    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return RepaintBoundary(
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: VowlBentoCard(
            backgroundColor: tokens.surface,
            borderColor: tokens.border,
            borderRadius: 16,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final stackClaim = constraints.maxWidth < 260 || textScale >= 1.5;
                final claimButton = VowlBentoButton(
                  key: claimButtonKey,
                  label: ctaLabel,
                  expandWidth: stackClaim,
                  minHeight: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  borderRadius: 9,
                  backgroundColor: buttonBg,
                  foregroundColor: Colors.white,
                  loadingChild: isClaiming
                      ? const VowlMicroLoader(size: 15, color: Colors.white)
                      : null,
                  onTap: isClaiming ? null : onClaim,
                );
                if (stackClaim) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          badgeWidget,
                          const SizedBox(width: 10),
                          Expanded(child: infoColumn),
                        ],
                      ),
                      const SizedBox(height: 8),
                      claimButton,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    badgeWidget,
                    const SizedBox(width: 10),
                    Expanded(child: infoColumn),
                    const SizedBox(width: 8),
                    claimButton,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
