import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/features/referral/domain/entities/referral_info.dart';

/// Architectural `2 | 1 | 3` Clean Swiss Bento Top-3 Podium for the Monthly
/// Ambassador Cup, collapsing into vertical hairline-separated rows on compact
/// screens, large text scale, or fewer than 3 ambassadors.
class MonthlyCupPodiumCard extends StatelessWidget {
  final List<AmbassadorLeaderboardItem> top3;
  final String? currentUserId;
  final String? currentUserPhotoUrl;

  const MonthlyCupPodiumCard({
    super.key,
    required this.top3,
    this.currentUserId,
    this.currentUserPhotoUrl,
  });

  Color _rankAccent(int rank, bool isDark) {
    switch (rank) {
      case 1:
        return isDark ? AppColors.amber400 : AppColors.amber600;
      case 2:
        return isDark ? AppColors.slate400 : AppColors.slate600;
      default:
        return isDark ? AppColors.amber500 : AppColors.bronze;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (top3.isEmpty) return const SizedBox.shrink();
    final tokens = context.tokens;
    final isDark = context.isDark;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackVertical =
        MediaQuery.sizeOf(context).width < 360 ||
        textScale >= 1.45 ||
        top3.length < 3;

    if (stackVertical) {
      return VowlBentoCard(
        borderRadius: 16,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < top3.length; i++) ...[
              if (i > 0)
                Divider(height: 1, thickness: 1, color: tokens.divider),
              _PodiumSlot(
                item: top3[i],
                rank: top3[i].rank,
                isMe: currentUserId == top3[i].userId,
                currentUserPhotoUrl: currentUserPhotoUrl,
                accentColor: _rankAccent(top3[i].rank, isDark),
                isRowMode: true,
              ),
            ],
          ],
        ),
      );
    }

    final slots = <(int rank, AmbassadorLeaderboardItem item)>[
      (2, top3[1]),
      (1, top3[0]),
      (3, top3[2]),
    ];

    return VowlBentoCard(
      borderRadius: 16,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (int i = 0; i < slots.length; i++) ...[
              if (i > 0)
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: tokens.divider,
                ),
              Expanded(
                child: _PodiumSlot(
                  item: slots[i].$2,
                  rank: slots[i].$1,
                  isMe: currentUserId == slots[i].$2.userId,
                  currentUserPhotoUrl: currentUserPhotoUrl,
                  accentColor: _rankAccent(slots[i].$1, isDark),
                  isRowMode: false,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PodiumSlot extends StatelessWidget {
  final AmbassadorLeaderboardItem item;
  final int rank;
  final bool isMe;
  final String? currentUserPhotoUrl;
  final Color accentColor;
  final bool isRowMode;

  const _PodiumSlot({
    required this.item,
    required this.rank,
    required this.isMe,
    this.currentUserPhotoUrl,
    required this.accentColor,
    required this.isRowMode,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isFirst = rank == 1;
    final photo = isMe ? (currentUserPhotoUrl ?? item.photoUrl) : item.photoUrl;
    final brandAccent = context.isDark
        ? AppColors.indigo400
        : AppColors.indigo600;

    final rankBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: accentColor.withValues(alpha: 0.35)),
      ),
      child: Text(
        '#$rank',
        style: textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w900,
          color: accentColor,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );

    final youTag = Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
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
    );

    if (isRowMode) {
      return Container(
        color: isFirst ? tokens.bentoCompartment : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            rankBadge,
            const SizedBox(width: 10),
            UserAvatar(
              photoUrl: photo,
              size: 36,
              border: Border.all(color: accentColor, width: 1.5),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        item.displayName,
                        softWrap: true,
                        style: textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                        ),
                      ),
                      if (isMe) youTag,
                    ],
                  ),
                  Text(
                    '${item.referralCount} joined · ${item.rankRewardTier.prizeDescription}',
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
          ],
        ),
      );
    }

    return Container(
      color: isFirst ? tokens.bentoCompartment : Colors.transparent,
      padding: EdgeInsets.fromLTRB(
        8,
        isFirst ? 12 : 18,
        8,
        12,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          rankBadge,
          const SizedBox(height: 8),
          UserAvatar(
            photoUrl: photo,
            size: isFirst ? 48 : 40,
            border: Border.all(color: accentColor, width: 1.75),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                item.displayName,
                textAlign: TextAlign.center,
                softWrap: true,
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: tokens.textPrimary,
                ),
              ),
              if (isMe) youTag,
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '${item.referralCount} joined',
            textAlign: TextAlign.center,
            softWrap: true,
            style: textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: accentColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
