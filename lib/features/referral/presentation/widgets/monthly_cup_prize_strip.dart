import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/presentation/widgets/vowl_micro_loader.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Responsive 4-tier prize grid (`#1`, `#2`, `#3`, `#4–10`) for Monthly Cup.
class MonthlyCupPrizeStrip extends StatelessWidget {
  final bool useTwoByTwo;

  const MonthlyCupPrizeStrip({super.key, required this.useTwoByTwo});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final brandAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    final pods = [
      _PrizePod(rank: '#1', reward: '1 Mo VIP', accent: goldAccent),
      _PrizePod(
        rank: '#2',
        reward: '1 Wk VIP',
        accent: isDark ? AppColors.slate400 : AppColors.slate600,
      ),
      _PrizePod(
        rank: '#3',
        reward: '3d VIP',
        coinAmount: 500,
        accent: isDark ? AppColors.amber500 : AppColors.bronze,
      ),
      _PrizePod(
        rank: '#4–10',
        reward: 'Top 10',
        coinAmount: 200,
        accent: brandAccent,
      ),
    ];

    if (useTwoByTwo) {
      return Column(
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: pods[0]),
                const SizedBox(width: 8),
                Expanded(child: pods[1]),
              ],
            ),
          ),
          const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: pods[2]),
                const SizedBox(width: 8),
                Expanded(child: pods[3]),
              ],
            ),
          ),
        ],
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < pods.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: pods[i]),
          ],
        ],
      ),
    );
  }
}

/// Conditional past-month prize banner when the user earned a previous Cup prize.
class MonthlyCupPastClaimBanner extends StatelessWidget {
  final bool isClaiming;
  final bool stackAction;
  final VoidCallback onClaim;

  const MonthlyCupPastClaimBanner({
    super.key,
    required this.isClaiming,
    required this.stackAction,
    required this.onClaim,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final goldAccent = context.isDark
        ? AppColors.amber400
        : AppColors.amber600;

    final button = VowlBentoButton(
      label: 'Claim Prize',
      minHeight: 40,
      expandWidth: stackAction,
      backgroundColor: tokens.warning,
      foregroundColor: tokens.onWarning,
      loadingChild: isClaiming
          ? VowlMicroLoader(size: 14, color: tokens.onWarning)
          : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      onTap: isClaiming ? null : onClaim,
    );

    return VowlBentoCard(
      borderRadius: 16,
      backgroundColor: tokens.rewardContainer,
      borderColor: goldAccent.withValues(alpha: 0.45),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.gift, size: 18, color: goldAccent),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Last Month\'s Prize Ready',
                      softWrap: true,
                      style: textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: tokens.textPrimary,
                      ),
                    ),
                    Text(
                      'You placed in the Top 10 Ambassadors.',
                      softWrap: true,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (!stackAction) ...[const SizedBox(width: 10), button],
            ],
          ),
          if (stackAction) ...[const SizedBox(height: 10), button],
        ],
      ),
    );
  }
}

class _PrizePod extends StatelessWidget {
  final String rank;
  final String reward;
  final int? coinAmount;
  final Color accent;

  const _PrizePod({
    required this.rank,
    required this.reward,
    this.coinAmount,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      decoration: BoxDecoration(
        color: tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.30)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            rank,
            textAlign: TextAlign.center,
            style: textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: accent,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            reward,
            textAlign: TextAlign.center,
            softWrap: true,
            style: textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: tokens.textPrimary,
              height: 1.15,
            ),
          ),
          if (coinAmount != null) ...[
            const SizedBox(height: 3),
            Wrap(
              spacing: 3,
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const VowlCoinIcon(size: 12),
                Text(
                  '+$coinAmount',
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: context.isDark
                        ? AppColors.amber400
                        : AppColors.amber600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
