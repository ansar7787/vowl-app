import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';

/// Clean Swiss Bento modal displayed when a player needs 30 coins for an Arena
/// match (strict zero gradients, zero shadows, instant dismiss/retry safety).
class ArenaRefuelDialog extends StatelessWidget {
  final int currentCoins;
  final int requiredCoins;
  final bool isPremium;
  final VoidCallback onWatchAd;
  final VoidCallback onCancel;
  final VoidCallback? onGoVip;

  const ArenaRefuelDialog({
    super.key,
    required this.currentCoins,
    this.requiredCoins = 30,
    this.isPremium = false,
    required this.onWatchAd,
    required this.onCancel,
    this.onGoVip,
  });

  static Future<bool?> show({
    required BuildContext context,
    required int currentCoins,
    int requiredCoins = 30,
    bool isPremium = false,
    required VoidCallback onWatchAd,
    VoidCallback? onGoVip,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => ArenaRefuelDialog(
        currentCoins: currentCoins,
        requiredCoins: requiredCoins,
        isPremium: isPremium,
        onWatchAd: () {
          Navigator.of(ctx).pop(true);
          onWatchAd();
        },
        onCancel: () => Navigator.of(ctx).pop(false),
        onGoVip: () {
          final router = GoRouter.maybeOf(ctx) ?? GoRouter.maybeOf(context);
          Navigator.of(ctx).pop(false);
          if (onGoVip != null) {
            onGoVip();
          } else {
            router?.push(AppRouter.premiumRoute);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final brandAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onCancel();
      },
      child: Dialog(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: tokens.border)),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: tokens.rewardContainer,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: goldAccent.withValues(alpha: 0.35),
                    ),
                  ),
                  child: const Center(child: VowlCoinIcon.stack(size: 20)),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Not Enough Coins',
                textAlign: TextAlign.center,
                softWrap: true,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isPremium
                    ? 'Add $requiredCoins coins right away to enter a 1v1 match.'
                    : 'Watch a short video ad to get $requiredCoins coins and play.',
                textAlign: TextAlign.center,
                softWrap: true,
                style: textTheme.bodySmall?.copyWith(
                  color: tokens.textSecondary,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: tokens.bentoCompartment,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: tokens.borderSubtle),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      _MetricCell(
                        label: 'Your Balance',
                        value: '$currentCoins coins',
                        valueColor: goldAccent,
                        textTheme: textTheme,
                        labelColor: tokens.textSecondary,
                      ),
                      VerticalDivider(width: 1, color: tokens.divider),
                      _MetricCell(
                        label: 'Match Entry',
                        value: '$requiredCoins coins',
                        valueColor: tokens.textPrimary,
                        textTheme: textTheme,
                        labelColor: tokens.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: onWatchAd,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 46),
                  elevation: 0,
                  backgroundColor: AppColors.indigo600,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isPremium
                          ? LucideIcons.zap
                          : Icons.play_circle_filled_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        isPremium ? 'Instant Coin Refill' : 'Watch Video Ad',
                        softWrap: true,
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '+$requiredCoins',
                        style: textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!isPremium) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () {
                    if (onGoVip != null) {
                      onGoVip!();
                    } else {
                      final router = GoRouter.maybeOf(context);
                      Navigator.of(context).pop(false);
                      router?.push(AppRouter.premiumRoute);
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 42),
                    backgroundColor: tokens.bentoCompartment,
                    foregroundColor: brandAccent,
                    side: BorderSide(color: tokens.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(LucideIcons.sparkles, size: 15, color: brandAccent),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text('Remove Ads with VIP', softWrap: true, textAlign: TextAlign.center, style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700, color: brandAccent)),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 6),
              TextButton(
                onPressed: onCancel,
                style: TextButton.styleFrom(
                  minimumSize: const Size(double.infinity, 38),
                ),
                child: Text(
                  'Not Now',
                  style: textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricCell extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final TextTheme textTheme;
  final Color labelColor;

  const _MetricCell({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.textTheme,
    required this.labelColor,
  });

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(label, textAlign: TextAlign.center, style: textTheme.labelSmall?.copyWith(color: labelColor)),
        const SizedBox(height: 3),
        Text(
          value,
          textAlign: TextAlign.center,
          style: textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: valueColor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    ),
  );
}
