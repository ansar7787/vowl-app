import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/premium_upsell_content.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Clean Swiss Bento upsell card displayed when free quota is reached (`<= 32` lines).
class PremiumLockCard extends StatelessWidget {
  final VoidCallback onTap;
  final VoidCallback onPremiumTap;

  const PremiumLockCard({
    super.key,
    required this.onTap,
    required this.onPremiumTap,
  });

  @override
  Widget build(BuildContext context) {
    return VowlBentoCard(
      borderRadius: 16,
      backgroundColor: context.tokens.surface,
      padding: const EdgeInsets.all(16),
      child: PremiumUpsellContent(
        titleKey: 'translation.limit_reached',
        titleFallback: 'Translation Limit Reached',
        subtitleKey: 'translation.translate_cta',
        subtitleFallback:
            'Watch a quick ad to get 3 more translations, or get Premium for unlimited access.',
        adButtonTextKey: 'translation.watch_ad_button',
        adButtonTextFallback: 'Watch Ad (3 Translations)',
        onPremiumTap: onPremiumTap,
        onAdTap: onTap,
      ),
    );
  }
}
