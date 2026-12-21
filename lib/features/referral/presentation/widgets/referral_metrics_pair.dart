import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Symmetric 2-up Clean Swiss Bento KPI pair displaying real cumulative Coins +
/// VIP earned and live Monthly Cup count + rank shortcut.
class ReferralMetricsPair extends StatelessWidget {
  final int lifetimeCount;
  final int monthlyCount;
  final int? currentCupRank;
  final VoidCallback onOpenCup;

  const ReferralMetricsPair({
    super.key,
    required this.lifetimeCount,
    required this.monthlyCount,
    this.currentCupRank,
    required this.onOpenCup,
  });

  int _daysRemainingInMonth() {
    final nowUtc = DateTime.now().toUtc();
    final nextMonthUtc = DateTime.utc(nowUtc.year, nowUtc.month + 1, 1);
    return nextMonthUtc.difference(nowUtc).inDays.clamp(0, 31);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = context.isDark;
    final brandAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    final earnedCoins = lifetimeCount * 100;
    final earnedSubtitle = lifetimeCount > 0
        ? '+$earnedCoins Coins · +${lifetimeCount}d VIP'
        : 'Invite #1 earns +100 Coins';

    final cupSubtitle = currentCupRank != null
        ? 'Ranked #$currentCupRank · View Cup'
        : 'Ends in ${_daysRemainingInMonth()}d';

    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackVertical =
        MediaQuery.sizeOf(context).width < 320 || textScale >= 1.5;

    final leftPod = _MetricPod(
      icon: LucideIcons.users,
      iconColor: brandAccent,
      label: 'Friends Joined',
      value: '$lifetimeCount',
      subtitle: earnedSubtitle,
      subtitleColor: lifetimeCount > 0 ? tokens.success : tokens.textSecondary,
    );

    final rightPod = _MetricPod(
      icon: LucideIcons.trophy,
      iconColor: goldAccent,
      label: 'This Month',
      value: '$monthlyCount',
      subtitle: cupSubtitle,
      subtitleColor:
          currentCupRank != null ? brandAccent : tokens.textSecondary,
      trailingChevron: true,
      onTap: onOpenCup,
    );

    if (stackVertical) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          leftPod,
          const SizedBox(height: 10),
          rightPod,
        ],
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: leftPod),
          const SizedBox(width: 10),
          Expanded(child: rightPod),
        ],
      ),
    );
  }
}

class _MetricPod extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String subtitle;
  final Color subtitleColor;
  final bool trailingChevron;
  final VoidCallback? onTap;

  const _MetricPod({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.subtitleColor,
    this.trailingChevron = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return VowlBentoCard(
      onTap: onTap,
      borderRadius: 16,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: iconColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  softWrap: true,
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.textSecondary,
                  ),
                ),
              ),
              if (trailingChevron)
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 12,
                  color: tokens.textTertiary,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            softWrap: true,
            style: textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: tokens.textPrimary,
              letterSpacing: -0.6,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            softWrap: true,
            style: textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: subtitleColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
