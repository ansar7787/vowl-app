import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/profile/presentation/bloc/trophy_room_cubit.dart';

/// Compact Vault Summary Bento Card combining overall progress and unclaimed bounty trigger (`<= 125` lines).
class TrophyVaultSummaryCard extends StatelessWidget {
  final TrophyRoomState state;
  final VoidCallback onClaimFirst;

  const TrophyVaultSummaryCard({
    super.key,
    required this.state,
    required this.onClaimFirst,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    final earned = state.allEarnedBadges.length;
    final total = state.totalPossibleBadges;
    final pct = total > 0 ? ((earned / total) * 100).round() : 0;
    final ratio = total > 0 ? (earned / total).clamp(0.0, 1.0) : 0.0;
    final claimableCount = state.claimableBadgeIds.length;
    final legendaryEarned = state.allEarnedBadges.where(TrophyRoomCubit.isLegendary).length;

    return VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                context.tr('profile.total_earned', fallback: 'Collection Progress'),
                softWrap: true,
                style: textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: tokens.textSecondary,
                ),
              ),
              Text(
                '$pct% · $legendaryEarned Legendary',
                style: textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: indigoAccent,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          VowlProgressBar(
            progress: ratio,
            height: 6,
            activeColor: indigoAccent,
            trackColor: tokens.divider,
          ),
          if (claimableCount > 0) ...[
            const SizedBox(height: 10),
            VowlBentoCard(
              borderRadius: 10,
              backgroundColor: tokens.brandTint,
              borderColor: amberAccent,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              onTap: onClaimFirst,
              child: Row(
                children: [
                  Icon(Icons.card_giftcard_rounded, size: 16, color: amberAccent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      claimableCount == 1
                          ? context.tr('profile.one_bounty_ready', fallback: '1 Trophy Bounty Ready')
                          : context.tr(
                              'profile.bounties_ready',
                              args: ['$claimableCount'],
                              fallback: '$claimableCount Trophy Bounties Ready',
                            ),
                      softWrap: true,
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    context.tr('profile.claim_cta', fallback: 'Claim ›'),
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: amberAccent,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
