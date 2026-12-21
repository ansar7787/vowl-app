import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Clean Swiss Bento action/recovery card rendered by
/// [ArenaDeepLinkResolverScreen] when coins, auth, or network attention is needed.
class ArenaDeepLinkBodyCard extends StatelessWidget {
  final String roomCode;
  final int userCoins;
  final bool isPremium;
  final bool isCoinRefuelNeeded;
  final bool isAuthNeeded;
  final String? errorMessage;
  final VoidCallback onWatchAd;
  final VoidCallback onGoHome;
  final VoidCallback onSignIn;
  final VoidCallback onRetry;

  const ArenaDeepLinkBodyCard({
    super.key,
    required this.roomCode,
    required this.userCoins,
    required this.isPremium,
    required this.isCoinRefuelNeeded,
    required this.isAuthNeeded,
    required this.errorMessage,
    required this.onWatchAd,
    required this.onGoHome,
    required this.onSignIn,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final brandAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    return VowlBentoCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: isCoinRefuelNeeded
                    ? tokens.rewardContainer
                    : (errorMessage != null ? tokens.errorContainer : tokens.brandTint),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: isCoinRefuelNeeded
                    ? const VowlCoinIcon.stack(size: 28)
                    : Icon(
                        errorMessage != null ? LucideIcons.alertCircle : LucideIcons.swords,
                        size: 26,
                        color: errorMessage != null ? tokens.error : brandAccent,
                      ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            isCoinRefuelNeeded
                ? 'Not Enough Coins'
                : (errorMessage != null ? 'Match Unavailable' : 'Match Ready'),
            textAlign: TextAlign.center,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
          ),
          const SizedBox(height: 8),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: tokens.brandTint,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: brandAccent.withValues(alpha: 0.25)),
              ),
              child: Text(
                'Room code: ${roomCode.toUpperCase()}',
                style: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: brandAccent,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (isCoinRefuelNeeded) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: tokens.bentoCompartment,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: tokens.borderSubtle),
              ),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    _BalanceCol(label: 'Your Balance', value: '$userCoins coins', color: goldAccent),
                    VerticalDivider(width: 1, color: tokens.divider),
                    _BalanceCol(label: 'Match Entry', value: '30 coins', color: tokens.textPrimary),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            VowlBentoButton(
              label: isPremium ? 'Instant Refill (+30)' : 'Watch Ad (+30 coins)',
              leadingIcon: isPremium ? LucideIcons.zap : Icons.play_circle_filled_rounded,
              minHeight: 46,
              backgroundColor: AppColors.indigo600,
              foregroundColor: Colors.white,
              onTap: onWatchAd,
            ),
            const SizedBox(height: 8),
            VowlBentoButton(
              label: 'Go Home',
              minHeight: 42,
              backgroundColor: tokens.bentoCompartment,
              foregroundColor: tokens.textSecondary,
              borderColor: tokens.border,
              onTap: onGoHome,
            ),
          ] else if (errorMessage != null) ...[
            Text(
              errorMessage!,
              textAlign: TextAlign.center,
              softWrap: true,
              style: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary, height: 1.4),
            ),
            const SizedBox(height: 18),
            if (isAuthNeeded) ...[
              VowlBentoButton(
                label: 'Sign In to Join Duel',
                minHeight: 46,
                backgroundColor: AppColors.indigo600,
                foregroundColor: Colors.white,
                onTap: onSignIn,
              ),
              const SizedBox(height: 8),
            ],
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: VowlBentoButton(
                      label: 'Go Home',
                      minHeight: 44,
                      backgroundColor: tokens.bentoCompartment,
                      foregroundColor: tokens.textPrimary,
                      borderColor: tokens.border,
                      onTap: onGoHome,
                    ),
                  ),
                  if (!isAuthNeeded) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: VowlBentoButton(
                        label: 'Retry',
                        minHeight: 44,
                        backgroundColor: AppColors.indigo600,
                        foregroundColor: Colors.white,
                        onTap: onRetry,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BalanceCol extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _BalanceCol({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          Text(label, style: textTheme.labelSmall?.copyWith(color: tokens.textSecondary)),
          const SizedBox(height: 2),
          Text(
            value,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
