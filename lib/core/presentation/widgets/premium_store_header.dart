import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/constants/app_urls.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/premium/presentation/utils/premium_checkout_helper.dart';

/// Header & footer compartments for [PremiumStoreBottomSheet] (`<= 125` lines).
class PremiumStoreHeader extends StatelessWidget {
  final int coins;
  final int keys;
  final bool isBusy;
  final VoidCallback onClose;

  const PremiumStoreHeader({
    super.key,
    required this.coins,
    required this.keys,
    required this.isBusy,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(child: Container(width: 36, height: 4, decoration: BoxDecoration(color: tokens.divider, borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 12),
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: tokens.bentoCompartment, borderRadius: BorderRadius.circular(10), border: Border.all(color: tokens.border)),
              child: const Center(child: VowlCoinIcon(size: 18)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('store.premium_store_label', fallback: 'COIN & KEY STORE'), style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: indigoAccent, letterSpacing: 0.6)),
                  Text(context.tr('store.stock_up', fallback: 'Top Up Supplies'), softWrap: true, style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900, color: tokens.textPrimary)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(color: tokens.bentoCompartment, borderRadius: BorderRadius.circular(9), border: Border.all(color: tokens.border)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const VowlCoinIcon(size: 12),
                  const SizedBox(width: 3),
                  Text(NumberFormat.compact().format(coins), style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: tokens.textPrimary, fontFeatures: const [FontFeature.tabularFigures()])),
                  const SizedBox(width: 6),
                  Icon(Icons.key_rounded, size: 12, color: amberAccent),
                  const SizedBox(width: 2),
                  Text('$keys', style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w900, color: amberAccent, fontFeatures: const [FontFeature.tabularFigures()])),
                ],
              ),
            ),
            const SizedBox(width: 4),
            IconButton(onPressed: isBusy ? null : onClose, icon: Icon(Icons.close_rounded, size: 20, color: tokens.textSecondary)),
          ],
        ),
      ],
    );
  }
}

class PremiumStoreProFooter extends StatelessWidget {
  final bool isPremium;
  final bool isBusy;
  final VoidCallback onGoPro;
  final VoidCallback onHaptic;
  final AppLogger? logger;

  const PremiumStoreProFooter({
    super.key,
    required this.isPremium,
    required this.isBusy,
    required this.onGoPro,
    required this.onHaptic,
    this.logger,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        VowlBentoCard(
          borderRadius: 12,
          backgroundColor: tokens.brandTint,
          borderColor: isPremium ? emeraldAccent : indigoAccent,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          onTap: (isPremium || isBusy) ? null : onGoPro,
          child: Row(
            children: [
              Icon(LucideIcons.shieldCheck, size: 16, color: isPremium ? emeraldAccent : indigoAccent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isPremium
                      ? context.tr('store.ad_free_unlimited', fallback: 'Vowl Pro Active · Unlimited Keys')
                      : context.tr('store.go_pro_banner', fallback: 'Save with Vowl Pro · Unlimited Keys & Ad-Free'),
                  softWrap: true,
                  style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
                ),
              ),
              if (!isPremium) Icon(Icons.chevron_right_rounded, size: 18, color: indigoAccent),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          children: [
            for (final link in [
              (label: context.tr('premium.terms', fallback: 'Terms'), url: AppUrls.termsOfService),
              (label: context.tr('premium.privacy', fallback: 'Privacy'), url: AppUrls.privacyPolicy),
              (label: context.tr('premium.refund_policy', fallback: 'Refund'), url: AppUrls.refundPolicy),
            ])
              InkWell(
                onTap: () { onHaptic(); PremiumCheckoutHelper.launchLegalUrl(link.url, logger: logger); },
                child: Text(link.label, style: textTheme.labelSmall?.copyWith(color: tokens.textSecondary, decoration: TextDecoration.underline)),
              ),
          ],
        ),
      ],
    );
  }
}
