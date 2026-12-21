import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Stacked Clean-White Swiss Bento CTA buttons for [OfflineQuotaExhaustedPage].
class OfflineQuotaActions extends StatelessWidget {
  final bool isChecking;
  final bool isLoadingAd;
  final bool hasAdReady;
  final VoidCallback onRetry;
  final VoidCallback onWatchAd;
  final VoidCallback onGoPremium;

  const OfflineQuotaActions({
    super.key,
    required this.isChecking,
    required this.isLoadingAd,
    required this.hasAdReady,
    required this.onRetry,
    required this.onWatchAd,
    required this.onGoPremium,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final emerald = context.isDark
        ? AppColors.emerald500
        : AppColors.emerald600;
    final amber = context.isDark ? AppColors.amber400 : AppColors.amber600;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VowlBentoButton(
          label: isChecking
              ? context.tr('connectivity.checking', fallback: 'Checking...')
              : context.tr('connectivity.reconnect', fallback: 'Reconnect'),
          leadingIcon: isChecking ? null : Icons.wifi_rounded,
          loadingChild: isChecking
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                  ),
                )
              : null,
          borderRadius: 14,
          minHeight: 52,
          onTap: isChecking ? null : onRetry,
        ),
        if (hasAdReady) ...[
          const SizedBox(height: 10),
          VowlBentoButton(
            label: isLoadingAd
                ? context.tr('store.loading_ad', fallback: 'Loading Ad...')
                : context.tr(
                    'connectivity.watch_ad_continue',
                    fallback: 'Watch Ad for +3 Levels',
                  ),
            leadingIcon: isLoadingAd ? null : Icons.play_circle_fill_rounded,
            backgroundColor: emerald,
            borderRadius: 14,
            minHeight: 50,
            onTap: isLoadingAd ? null : onWatchAd,
          ),
        ],
        const SizedBox(height: 10),
        VowlBentoButton(
          label: context.tr(
            'connectivity.unlock_unlimited_offline',
            fallback: 'Unlock Unlimited Offline',
          ),
          leadingIcon: Icons.workspace_premium_rounded,
          backgroundColor: tokens.surface,
          foregroundColor: amber,
          borderColor: tokens.border,
          borderRadius: 14,
          minHeight: 50,
          onTap: onGoPremium,
        ),
      ],
    );
  }
}
