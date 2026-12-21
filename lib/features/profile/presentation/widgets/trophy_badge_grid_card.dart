import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/profile/domain/models/trophy_metadata.dart';
import 'package:vowl/features/profile/presentation/bloc/trophy_room_cubit.dart';
import 'package:vowl/features/profile/presentation/widgets/trophy_dossier_sheet.dart';
import 'package:vowl/features/profile/presentation/widgets/trophy_medallion_artwork.dart';

/// Clean Swiss Bento achievement tile surfacing Claimable, Claimed, and Live Progress (`<= 125` lines).
class TrophyBadgeGridCard extends StatelessWidget {
  final String badgeId;
  final bool isEarned;
  final TrophyRoomState state;

  const TrophyBadgeGridCard({
    super.key,
    required this.badgeId,
    required this.isEarned,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final isLegendary = TrophyRoomCubit.isLegendary(badgeId);
    final meta = TrophyMetadata.forId(badgeId);
    final isClaimed = isEarned && state.isBadgeClaimed(badgeId);
    final isClaimable = isEarned && !isClaimed;

    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;

    final borderColor = isClaimable
        ? amberAccent
        : (isEarned ? (isLegendary ? amberAccent : indigoAccent) : tokens.border);

    final double progress = isEarned ? 1.0 : meta.calculateProgress(state.user, state.allEarnedBadges);
    final String subtitle = isEarned
        ? (isClaimed
              ? context.tr('profile.claimed_status', fallback: 'Claimed')
              : '+${meta.coinReward} Coins')
        : (progress > 0 ? meta.getProgressLabel(state.user, state.allEarnedBadges) : meta.tier.name.toUpperCase());

    return VowlBentoCard(
      borderRadius: 16,
      backgroundColor: isEarned ? tokens.surface : tokens.bentoCompartment,
      borderColor: borderColor,
      borderWidth: isClaimable ? 1.6 : 1.0,
      padding: const EdgeInsets.all(12),
      onTap: () => TrophyDossierSheet.show(
        context: context,
        metadata: meta,
        isEarned: isEarned,
        user: state.user,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (isClaimable)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: amberAccent, borderRadius: BorderRadius.circular(5)),
                  child: Text(
                    context.tr('profile.claim_tag', fallback: 'CLAIM'),
                    style: textTheme.labelSmall?.copyWith(fontSize: 9, fontWeight: FontWeight.w900, color: Colors.white),
                  ),
                )
              else if (isClaimed)
                Icon(Icons.check_circle_rounded, size: 15, color: emeraldAccent)
              else
                Icon(Icons.lock_outline_rounded, size: 14, color: tokens.textDisabled),
              if (!isEarned && progress > 0)
                Text(
                  '${(progress * 100).round()}%',
                  style: textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: indigoAccent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Center(child: TrophyMedallionArtwork(metadata: meta, isEarned: isEarned, size: 46)),
          const SizedBox(height: 10),
          Text(
            meta.name,
            textAlign: TextAlign.center,
            softWrap: true,
            style: textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w900,
              color: isEarned ? tokens.textPrimary : tokens.textSecondary,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            softWrap: true,
            style: textTheme.labelSmall?.copyWith(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: isClaimable ? amberAccent : (isClaimed ? emeraldAccent : tokens.textSecondary),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
