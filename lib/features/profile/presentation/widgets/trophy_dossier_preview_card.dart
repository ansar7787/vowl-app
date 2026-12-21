import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/profile/domain/models/trophy_metadata.dart';
import 'package:vowl/features/profile/presentation/widgets/trophy_medallion_artwork.dart';

/// Shareable RepaintBoundary Swiss Bento dossier preview card (`<= 145` lines).
class TrophyDossierPreviewCard extends StatelessWidget {
  final GlobalKey boundaryKey;
  final TrophyMetadata metadata;
  final bool isEarnedEffective;
  final double progressRatio;
  final String progressLabel;

  const TrophyDossierPreviewCard({
    super.key,
    required this.boundaryKey,
    required this.metadata,
    required this.isEarnedEffective,
    required this.progressRatio,
    required this.progressLabel,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    return RepaintBoundary(
      key: boundaryKey,
      child: VowlBentoCard(
        borderRadius: 16,
        backgroundColor: tokens.bentoCompartment,
        borderColor: isEarnedEffective ? emeraldAccent : tokens.border,
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isEarnedEffective ? LucideIcons.checkCircle : LucideIcons.lock,
                      size: 14,
                      color: isEarnedEffective ? emeraldAccent : tokens.textSecondary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isEarnedEffective ? 'UNLOCKED' : 'LOCKED',
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: isEarnedEffective ? emeraldAccent : tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
                Text(
                  metadata.isLegendary ? 'LEGENDARY' : metadata.tier.name.toUpperCase(),
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: metadata.isLegendary ? amberAccent : indigoAccent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Center(child: TrophyMedallionArtwork(metadata: metadata, isEarned: isEarnedEffective, size: 72)),
            const SizedBox(height: 12),
            Text(
              metadata.name,
              textAlign: TextAlign.center,
              softWrap: true,
              style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900, color: tokens.textPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              metadata.description,
              textAlign: TextAlign.center,
              softWrap: true,
              style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  progressLabel,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: isEarnedEffective ? emeraldAccent : indigoAccent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  '${(progressRatio.clamp(0.0, 1.0) * 100).round()}%',
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: tokens.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            VowlProgressBar(
              progress: progressRatio.clamp(0.0, 1.0),
              height: 5,
              activeColor: isEarnedEffective ? emeraldAccent : indigoAccent,
              trackColor: tokens.divider,
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 6,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.sparkles, size: 14, color: indigoAccent),
                    const SizedBox(width: 4),
                    Text('+${metadata.xpReward} XP', style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w900, color: indigoAccent)),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const VowlCoinIcon(size: 14),
                    const SizedBox(width: 4),
                    Text('+${metadata.coinReward} Coins', style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w900, color: amberAccent)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
