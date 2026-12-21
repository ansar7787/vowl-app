import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/presentation/widgets/vowl_micro_loader.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/category_games_logic.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Shared compact 1-row Clean Swiss Bento reward claim banner used by both
/// [WeeklyLeagueRewardBanner] (Home & Leaderboard) and VIP Bonus (Royal Violet).
class VowlCompactRewardBanner extends StatelessWidget {
  final IconData badgeIcon;
  final Color badgeColor;
  final Color? badgeBackgroundColor;
  final Color? badgeBorderColor;
  final Color? cardBackgroundColor;
  final Color? cardBorderColor;
  final Color? ctaBackgroundColor;
  final Color? ctaForegroundColor;
  final EdgeInsetsGeometry padding;
  final String heading;
  final Color headingColor;
  final int coins;
  final IconData? secondaryIcon;
  final String? secondaryLabel;
  final Color? secondaryColor;
  final String ctaLabel;
  final String? claimedLabel;
  final GlobalKey? claimButtonKey;
  final bool isClaiming;
  final bool isClaimed;
  final VoidCallback onClaim;
  final VoidCallback? onClaimedTap;

  const VowlCompactRewardBanner({
    super.key,
    required this.badgeIcon,
    required this.badgeColor,
    this.badgeBackgroundColor,
    this.badgeBorderColor,
    this.cardBackgroundColor,
    this.cardBorderColor,
    this.ctaBackgroundColor,
    this.ctaForegroundColor,
    this.padding = const EdgeInsets.fromLTRB(16, 10, 16, 0),
    required this.heading,
    required this.headingColor,
    required this.coins,
    this.secondaryIcon,
    this.secondaryLabel,
    this.secondaryColor,
    required this.ctaLabel,
    this.claimedLabel,
    this.claimButtonKey,
    this.isClaiming = false,
    this.isClaimed = false,
    required this.onClaim,
    this.onClaimedTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final freshEmerald = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final buttonBg = ctaBackgroundColor ?? (isDark ? AppColors.indigo500 : AppColors.indigo600);
    final buttonFg = ctaForegroundColor ?? Colors.white;
    final indigoInk = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final resolvedSecondaryColor = isClaimed ? freshEmerald : (secondaryColor ?? indigoInk);

    final resolvedCardBg = isClaimed
        ? Color.alphaBlend(
            freshEmerald.withValues(alpha: isDark ? 0.09 : 0.06),
            tokens.surface,
          )
        : (cardBackgroundColor ?? tokens.surface);
    final resolvedCardBorder = isClaimed
        ? freshEmerald.withValues(alpha: isDark ? 0.42 : 0.38)
        : (cardBorderColor ?? tokens.border);

    final badgeWidget = Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: isClaimed
            ? freshEmerald.withValues(alpha: isDark ? 0.16 : 0.12)
            : (badgeBackgroundColor ?? tokens.bentoCompartment),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isClaimed
              ? freshEmerald.withValues(alpha: isDark ? 0.42 : 0.38)
              : (badgeBorderColor ?? tokens.border),
          width: 1.0,
        ),
      ),
      child: Center(
        child: Icon(
          isClaimed ? Icons.check_circle_rounded : badgeIcon,
          size: isClaimed ? 20 : 18,
          color: isClaimed ? freshEmerald : badgeColor,
        ),
      ),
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
            color: isClaimed ? freshEmerald : headingColor,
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
    final resolvedClaimedText =
        claimedLabel ?? context.tr('home.claimed_badge', fallback: 'Claimed');

    return RepaintBoundary(
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        child: Padding(
          padding: padding,
          child: VowlBentoCard(
            onTap: isClaimed ? onClaimedTap : null,
            backgroundColor: resolvedCardBg,
            borderColor: resolvedCardBorder,
            borderRadius: 16,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final stackClaim = constraints.maxWidth < 260 || textScale >= 1.5;
                final trailingAction = isClaimed
                    ? Container(
                        constraints: const BoxConstraints(minHeight: 36),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: freshEmerald,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.check_circle_rounded, size: 16, color: Colors.white),
                            const SizedBox(width: 5),
                            Text(
                              resolvedClaimedText,
                              style: textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      )
                    : VowlBentoButton(
                        key: claimButtonKey,
                        label: ctaLabel,
                        expandWidth: stackClaim,
                        minHeight: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        borderRadius: 9,
                        backgroundColor: buttonBg,
                        foregroundColor: buttonFg,
                        loadingChild: isClaiming
                            ? VowlMicroLoader(size: 15, color: buttonFg)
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
                      trailingAction,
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
                    trailingAction,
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
