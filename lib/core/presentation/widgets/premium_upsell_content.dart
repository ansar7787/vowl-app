import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Clean Swiss Bento upsell content presenting Pro upgrade vs rewarded-ad CTA (`<= 90` lines).
class PremiumUpsellContent extends StatelessWidget {
  final String titleKey;
  final String titleFallback;
  final String subtitleKey;
  final String subtitleFallback;
  final String adButtonTextKey;
  final String adButtonTextFallback;
  final VoidCallback onPremiumTap;
  final VoidCallback onAdTap;

  const PremiumUpsellContent({
    super.key,
    required this.titleKey,
    required this.titleFallback,
    required this.subtitleKey,
    required this.subtitleFallback,
    required this.adButtonTextKey,
    required this.adButtonTextFallback,
    required this.onPremiumTap,
    required this.onAdTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigoAccent = context.isDark ? AppColors.indigo400 : AppColors.indigo600;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: indigoAccent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.g_translate_rounded, color: Colors.white, size: 22),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          context.tr(titleKey, fallback: titleFallback),
          textAlign: TextAlign.center,
          softWrap: true,
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w900,
            color: tokens.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          context.tr(subtitleKey, fallback: subtitleFallback),
          textAlign: TextAlign.center,
          softWrap: true,
          style: textTheme.bodySmall?.copyWith(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        VowlBentoButton(
          label: context.tr('translation.get_premium_button', fallback: 'Get Vowl Premium'),
          leadingIcon: Icons.workspace_premium_rounded,
          backgroundColor: indigoAccent,
          onTap: onPremiumTap,
        ),
        const SizedBox(height: 8),
        VowlBentoButton(
          label: context.tr(adButtonTextKey, fallback: adButtonTextFallback),
          leadingIcon: Icons.play_circle_fill_rounded,
          backgroundColor: tokens.bentoCompartment,
          foregroundColor: tokens.textPrimary,
          borderColor: tokens.border,
          onTap: onAdTap,
        ),
      ],
    );
  }
}
