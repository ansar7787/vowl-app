import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/constants/badge_constants.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/progression_bloc.dart';

/// Single hairline-divided row inside [AdventureLevelMilestonesSection].
class AdventureLevelMilestoneRow extends StatelessWidget {
  final BadgeData badge;
  final UserEntity user;
  final bool isClaiming;

  const AdventureLevelMilestoneRow({
    super.key,
    required this.badge,
    required this.user,
    required this.isClaiming,
  });

  void _claim(BuildContext context, int level, int reward) {
    if (isClaiming) return;
    if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().selection();
    context.read<ProgressionBloc>().add(ProgressionClaimLevelMilestoneRequested(level, reward));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final level = badge.minLevel ?? 0;
    final isReached = user.level >= level;
    final isClaimed = user.claimedLevelMilestones.contains(level);
    final canClaim = isReached && !isClaimed;
    final reward = badge.coinReward;
    final rewardFormatted = NumberFormat.decimalPattern().format(reward);
    final badgeInk = badge.accessibleInk(isDark: isDark);
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;

    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isReached ? badgeInk.withValues(alpha: isDark ? 0.16 : 0.10) : tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: isReached ? badgeInk.withValues(alpha: 0.28) : tokens.border),
            ),
            child: Icon(badge.icon, size: 19, color: isReached ? badgeInk : tokens.textTertiary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr(badge.nameKey, fallback: badge.fallbackTitle),
                  softWrap: true,
                  style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 6,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      context.tr('adventure.reach_level', fallback: 'Reach Level $level', args: ['$level']),
                      softWrap: true,
                      style: textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: tokens.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const VowlCoinIcon(size: 12),
                        const SizedBox(width: 3),
                        Text(
                          '+$rewardFormatted',
                          style: textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: goldAccent,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (canClaim)
            VowlBentoButton(
              label: context.tr('adventure.milestone_claim_cta', fallback: 'Claim'),
              expandWidth: false,
              minHeight: 36,
              borderRadius: 10,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              backgroundColor: indigoAccent,
              onTap: isClaiming ? null : () => _claim(context, level, reward),
            )
          else if (isClaimed)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: emeraldAccent.withValues(alpha: isDark ? 0.16 : 0.10),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: emeraldAccent.withValues(alpha: 0.28)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.check, size: 12, color: emeraldAccent),
                  const SizedBox(width: 4),
                  Text(
                    context.tr('adventure.claimed_short', fallback: 'Claimed'),
                    style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800, color: emeraldAccent),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: tokens.bentoCompartment,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: tokens.border),
              ),
              child: Text(
                'Lvl $level',
                style: textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: tokens.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
        ],
      ),
    );

    if (!canClaim) return row;
    return Material(
      color: indigoAccent.withValues(alpha: isDark ? 0.06 : 0.03),
      child: InkWell(onTap: isClaiming ? null : () => _claim(context, level, reward), child: row),
    );
  }
}
