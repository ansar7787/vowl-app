import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_button_spinner.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/coin_packs_service.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/premium/presentation/utils/premium_checkout_helper.dart';

/// Clean Swiss Bento purchasable Coin/Key pack row card (`<= 140` lines).
class PremiumStorePackCard extends StatelessWidget {
  final CoinPack pack;
  final String priceLabel;
  final bool isDisabled;
  final bool isThisProcessing;
  final VoidCallback onTap;

  const PremiumStorePackCard({
    super.key,
    required this.pack,
    required this.priceLabel,
    required this.isDisabled,
    required this.isThisProcessing,
    required this.onTap,
  });

  Color _parseHex(String hex) {
    var clean = hex.toUpperCase().replaceAll('#', '');
    if (clean.length == 6) clean = 'FF$clean';
    return Color(int.tryParse(clean, radix: 16) ?? 0xFFF59E0B);
  }

  IconData _packIcon(String name) {
    if (name.contains('explore')) return LucideIcons.compass;
    if (name.contains('diamond') || name.contains('gem')) return LucideIcons.gem;
    return LucideIcons.coins;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final rawAccent = _parseHex(pack.colorHex);
    final readable = PremiumCheckoutHelper.resolveReadableAccent(rawAccent, isDark: isDark);
    final pillBg = PremiumCheckoutHelper.resolvePillBackground(rawAccent);
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final title = context.tr(pack.titleKey, fallback: pack.titleFallback);
    final compact = MediaQuery.sizeOf(context).width < 340 || (MediaQuery.textScalerOf(context).scale(14) / 14) >= 1.5;

    final iconBox = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: tokens.bentoCompartment, borderRadius: BorderRadius.circular(10), border: Border.all(color: tokens.border)),
      child: Icon(_packIcon(pack.iconName), size: 20, color: readable),
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(title, softWrap: true, style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900, color: tokens.textPrimary)),
            if (pack.isBestValue)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: PremiumCheckoutHelper.resolvePillBackground(AppColors.amber600), borderRadius: BorderRadius.circular(5)),
                child: Text(context.tr('store.best_value', fallback: 'BEST VALUE'), style: textTheme.labelSmall?.copyWith(fontSize: 9.5, fontWeight: FontWeight.w900, color: Colors.white)),
              ),
          ],
        ),
        const SizedBox(height: 3),
        Wrap(
          spacing: 10,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const VowlCoinIcon(size: 13),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    NumberFormat.decimalPattern().format(pack.coins),
                    softWrap: true,
                    style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800, color: tokens.textSecondary, fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                ),
              ],
            ),
            if (pack.keys > 0)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.key_rounded, size: 13, color: amberAccent),
                  const SizedBox(width: 3),
                  Flexible(
                    child: Text(
                      '+${pack.keys}',
                      softWrap: true,
                      style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800, color: amberAccent, fontFeatures: const [FontFeature.tabularFigures()]),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
    final priceBtn = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: pillBg, borderRadius: BorderRadius.circular(10)),
      alignment: Alignment.center,
      child: isThisProcessing
          ? const VowlButtonSpinner(color: Colors.white, size: 16)
          : Text(priceLabel, style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w900, color: Colors.white, fontFeatures: const [FontFeature.tabularFigures()])),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Opacity(
        opacity: (isDisabled && !isThisProcessing) ? 0.55 : 1.0,
        child: VowlBentoCard(
          borderRadius: 16,
          borderColor: pack.isBestValue ? readable : tokens.border,
          borderWidth: pack.isBestValue ? 1.6 : 1.0,
          backgroundColor: pack.isBestValue ? tokens.brandTint : tokens.surface,
          padding: const EdgeInsets.all(12),
          onTap: isDisabled ? null : onTap,
          child: compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [iconBox, const SizedBox(width: 10), Expanded(child: details)]),
                    const SizedBox(height: 8),
                    priceBtn,
                  ],
                )
              : Row(
                  children: [iconBox, const SizedBox(width: 10), Expanded(child: details), const SizedBox(width: 8), priceBtn],
                ),
        ),
      ),
    );
  }
}
