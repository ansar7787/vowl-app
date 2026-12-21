import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/social_share/domain/entities/share_card_data.dart';

/// Metric spotlight block shared by [MilestoneShareCardWidget].
class MilestoneShareMetricBox extends StatelessWidget {
  final ShareCardData data;
  final Color accentColor;

  const MilestoneShareMetricBox({
    super.key,
    required this.data,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amber = context.isDark ? AppColors.amber400 : AppColors.amber600;
    final violet = AppColors.violet500;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: tokens.surfaceVariant,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.border),
      ),
      child: switch (data.type) {
        ShareCardType.arenaInvite => Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(LucideIcons.swords, size: 15, color: indigo),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    '1v1 DUEL CHALLENGE',
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: textTheme.labelSmall?.copyWith(
                      color: indigo,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: indigo.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: indigo.withValues(alpha: 0.30)),
              ),
              child: Text(
                data.roomCode ?? 'VOWL-DUEL',
                style: textTheme.titleLarge?.copyWith(
                  color: indigo,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.8,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Stake 30 Coins · Winner Takes 50 Coins + 5 XP',
              textAlign: TextAlign.center,
              softWrap: true,
              style: textTheme.labelSmall?.copyWith(
                color: amber,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        ShareCardType.arenaVictory ||
        ShareCardType.arenaDefeat ||
        ShareCardType.arenaDraw => Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  data.type == ShareCardType.arenaVictory
                      ? LucideIcons.trophy
                      : LucideIcons.swords,
                  size: 14,
                  color: accentColor,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    data.type == ShareCardType.arenaVictory
                        ? 'DUEL VICTORY'
                        : (data.type == ShareCardType.arenaDraw
                              ? 'DUEL DRAW'
                              : 'DUEL RECAP'),
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: textTheme.labelSmall?.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${data.myScore ?? 0} PTS',
              style: textTheme.headlineMedium?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w900,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'vs ${data.rivalName ?? 'Rival'} (${data.rivalScore ?? 0} pts)',
              textAlign: TextAlign.center,
              softWrap: true,
              style: textTheme.bodySmall?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        ShareCardType.referral => Column(
          children: [
            Icon(LucideIcons.gift, size: 24, color: violet),
            const SizedBox(height: 6),
            Text(
              '+100 COINS & VIP ACCESS',
              textAlign: TextAlign.center,
              softWrap: true,
              style: textTheme.titleMedium?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
            if (data.referralCode != null && data.referralCode!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Code: ${data.referralCode}',
                style: textTheme.labelLarge?.copyWith(
                  color: violet,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ],
        ),
        ShareCardType.rank || ShareCardType.streak => Column(
          children: [
            Text(
              data.type == ShareCardType.rank
                  ? '#${data.rank ?? 1}'
                  : '${data.streak ?? 0} DAYS',
              style: textTheme.headlineMedium?.copyWith(
                color: accentColor,
                fontWeight: FontWeight.w900,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              data.subtitle,
              textAlign: TextAlign.center,
              softWrap: true,
              style: textTheme.bodySmall?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      },
    );
  }
}
