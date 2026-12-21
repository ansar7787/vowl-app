import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/constants/badge_constants.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/progression_bloc.dart';

/// Pinned flat Swiss Bento header bar for `/level-details`.
class AdventureLevelHeaderBar extends StatelessWidget {
  final bool isRtl;
  final UserEntity? user;
  final VoidCallback onBack;

  const AdventureLevelHeaderBar({
    super.key,
    required this.isRtl,
    required this.user,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final goldAccent = context.isDark ? AppColors.amber400 : AppColors.amber600;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: context.tr('common.back', fallback: 'Back'),
            child: Material(
              color: tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: onBack,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: tokens.border),
                  ),
                  child: Icon(
                    isRtl
                        ? Icons.arrow_forward_ios_rounded
                        : Icons.arrow_back_ios_new_rounded,
                    size: 16,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              context.tr('adventure.level_title', fallback: 'Adventure Level'),
              softWrap: true,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: tokens.textPrimary,
              ),
            ),
          ),
          if (user != null)
            Material(
              color: tokens.rewardContainer,
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () =>
                    GoRouter.maybeOf(context)?.push(AppRouter.questCoinsRoute),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: goldAccent.withValues(alpha: 0.35)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const VowlCoinIcon(size: 14),
                      const SizedBox(width: 5),
                      Text(
                        NumberFormat.decimalPattern().format(user!.coins),
                        style: textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Top Priority Claimable Bounty Bento banner shown when reached badges await claim.
class AdventurePriorityBountyBanner extends StatelessWidget {
  final List<BadgeData> readyBadges;
  final bool isClaiming;

  const AdventurePriorityBountyBanner({
    super.key,
    required this.readyBadges,
    required this.isClaiming,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final topBadge = readyBadges.first;
    final totalCoins = readyBadges.fold<int>(0, (sum, b) => sum + b.coinReward);
    final totalFormatted = NumberFormat.decimalPattern().format(totalCoins);
    final topFormatted = NumberFormat.decimalPattern().format(topBadge.coinReward);

    return VowlBentoCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 16,
      backgroundColor: indigoAccent.withValues(alpha: isDark ? 0.12 : 0.05),
      borderColor: indigoAccent.withValues(alpha: 0.40),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: indigoAccent.withValues(alpha: isDark ? 0.20 : 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(LucideIcons.gift, size: 19, color: indigoAccent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${readyBadges.length} Ready · +$totalFormatted Coins',
                  softWrap: true,
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: tokens.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  context.tr(topBadge.nameKey, fallback: topBadge.fallbackTitle),
                  softWrap: true,
                  style: textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: goldAccent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          VowlBentoButton(
            label: 'Claim +$topFormatted',
            expandWidth: false,
            minHeight: 38,
            borderRadius: 10,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            backgroundColor: indigoAccent,
            onTap: isClaiming
                ? null
                : () {
                    if (di.sl.isRegistered<HapticService>()) {
                      di.sl<HapticService>().selection();
                    }
                    context.read<ProgressionBloc>().add(
                      ProgressionClaimLevelMilestoneRequested(
                        topBadge.minLevel ?? 0,
                        topBadge.coinReward,
                      ),
                    );
                  },
          ),
        ],
      ),
    );
  }
}
