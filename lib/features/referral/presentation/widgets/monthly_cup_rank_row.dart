import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/referral/domain/entities/referral_info.dart';

/// Crisp Swiss Bento rank row (`#4–#50`) inside the Monthly Ambassador Cup.
class MonthlyCupRankRow extends StatelessWidget {
  final AmbassadorLeaderboardItem item;
  final bool isMe;
  final String? currentUserPhotoUrl;

  const MonthlyCupRankRow({
    super.key,
    required this.item,
    required this.isMe,
    this.currentUserPhotoUrl,
  });

  static String rankPrizeLabel(int rank) {
    if (rank <= 10) return '200 Coins';
    return 'Badge';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final brandAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final isTopTen = item.rank <= 10;
    final rankColor = isTopTen ? brandAccent : tokens.textSecondary;

    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackPrize =
        MediaQuery.sizeOf(context).width < 340 || textScale >= 1.35;

    final prizeChip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isTopTen ? tokens.brandTint : tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isTopTen
              ? brandAccent.withValues(alpha: 0.25)
              : tokens.borderSubtle,
        ),
      ),
      child: Text(
        rankPrizeLabel(item.rank),
        softWrap: true,
        style: textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w800,
          color: rankColor,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: VowlBentoCard(
        borderRadius: 14,
        borderColor: isMe
            ? brandAccent.withValues(alpha: 0.55)
            : tokens.border,
        backgroundColor: isMe ? tokens.brandTint : tokens.surface,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 30),
                  child: Text(
                    '#${item.rank}',
                    textAlign: TextAlign.center,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: rankColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                UserAvatar(
                  photoUrl: isMe
                      ? (currentUserPhotoUrl ?? item.photoUrl)
                      : item.photoUrl,
                  size: 34,
                  border: Border.all(
                    color: rankColor.withValues(alpha: 0.25),
                    width: 1.2,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            item.displayName,
                            softWrap: true,
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight:
                                  isMe ? FontWeight.w800 : FontWeight.w700,
                              color: tokens.textPrimary,
                            ),
                          ),
                          if (isMe)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.brandTint,
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                'YOU',
                                style: textTheme.labelSmall?.copyWith(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900,
                                  color: brandAccent,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.referralCount} Friends Joined',
                        softWrap: true,
                        style: textTheme.labelSmall?.copyWith(
                          color: tokens.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                if (!stackPrize) ...[
                  const SizedBox(width: 8),
                  prizeChip,
                ],
              ],
            ),
            if (stackPrize) ...[
              const SizedBox(height: 8),
              Align(alignment: AlignmentDirectional.centerEnd, child: prizeChip),
            ],
          ],
        ),
      ),
    );
  }
}
