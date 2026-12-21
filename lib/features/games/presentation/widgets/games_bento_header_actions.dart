import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/home/presentation/widgets/home_trio_hud.dart';

/// Square 36×36 Swiss Bento icon button used inside [GamesBentoHeader].
class GamesHeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String semanticsLabel;
  final VoidCallback onTap;
  final bool isActive;

  const GamesHeaderIconButton({
    super.key,
    required this.icon,
    required this.semanticsLabel,
    required this.onTap,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = context.isDark;
    final activeBg = isDark ? AppColors.indigo500 : AppColors.indigo600;
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: Material(
        color: isActive ? activeBg : tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isActive ? activeBg : tokens.border,
                width: 1.0,
              ),
            ),
            child: Icon(
              icon,
              size: 18,
              color: isActive ? Colors.white : tokens.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact `100` catalog toggle pill in [GamesBentoHeader].
class GamesCatalogTogglePill extends StatelessWidget {
  final bool isCatalogMode;
  final VoidCallback onTap;

  const GamesCatalogTogglePill({
    super.key,
    required this.isCatalogMode,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final activeBg = isDark ? AppColors.indigo500 : AppColors.indigo600;
    return Semantics(
      button: true,
      selected: isCatalogMode,
      label: context.tr('games.all_100_toggle', fallback: 'All 100 games'),
      child: Material(
        color: isCatalogMode ? activeBg : tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isCatalogMode ? activeBg : tokens.border,
                width: 1.0,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              '100',
              style: textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w900,
                color: isCatalogMode ? Colors.white : tokens.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact Coins HUD pill in [GamesBentoHeader].
class GamesCoinHudPill extends StatelessWidget {
  final int coins;
  final VoidCallback onTap;

  const GamesCoinHudPill({
    super.key,
    required this.coins,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: context.tr(
        'home.coins_label',
        fallback: 'Available Coins: {0}',
        args: [coins.toString()],
      ),
      child: Material(
        color: tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: tokens.border, width: 1.0),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const VowlCoinIcon(size: 14),
                const SizedBox(width: 4),
                Text(
                  HomeTrioHudCapsule.formatCompactCount(coins),
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: tokens.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
