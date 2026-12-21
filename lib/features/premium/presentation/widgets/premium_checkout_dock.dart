import 'package:flutter/material.dart';
import 'package:vowl/core/constants/app_urls.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_logger.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/premium/presentation/utils/premium_checkout_helper.dart';

/// Pinned Swiss Bento bottom checkout bar with CTA and legal links (`<= 70` lines).
class PremiumCheckoutDock extends StatelessWidget {
  final String priceLabel;
  final bool isProcessing;
  final VoidCallback onContinue;
  final VoidCallback onHaptic;
  final AppLogger? logger;

  const PremiumCheckoutDock({
    super.key,
    required this.priceLabel,
    required this.isProcessing,
    required this.onContinue,
    required this.onHaptic,
    this.logger,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigoAccent = context.isDark ? AppColors.indigo400 : AppColors.indigo600;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(top: BorderSide(color: tokens.border)),
      ),
      padding: EdgeInsets.fromLTRB(16, 10, 16, 12 + MediaQuery.paddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VowlBentoButton(
            label: isProcessing
                ? context.tr('premium.cta_processing', fallback: 'PROCESSING...')
                : '${context.tr('premium.cta_continue', fallback: 'Continue')} · $priceLabel',
            backgroundColor: indigoAccent,
            onTap: isProcessing ? null : onContinue,
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 2,
            children: [
              Text(
                context.tr('premium.secure_transaction_tag', fallback: 'No auto-renewal'),
                style: textTheme.labelSmall?.copyWith(color: tokens.textSecondary, fontWeight: FontWeight.w700),
              ),
              for (final link in [
                (label: context.tr('premium.terms', fallback: 'Terms'), url: AppUrls.termsOfService),
                (label: context.tr('premium.privacy', fallback: 'Privacy'), url: AppUrls.privacyPolicy),
                (label: context.tr('premium.refund_policy', fallback: 'Refund'), url: AppUrls.refundPolicy),
              ])
                InkWell(
                  onTap: () {
                    onHaptic();
                    PremiumCheckoutHelper.launchLegalUrl(link.url, logger: logger);
                  },
                  child: Text(
                    link.label,
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline,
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
