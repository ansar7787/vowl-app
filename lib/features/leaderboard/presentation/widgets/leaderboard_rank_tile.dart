import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_reward_helper.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/leaderboard_rank_delta_chip.dart';

/// Clean Swiss Bento contender row (`rank >= 4`) in [LeaderboardContentView].
class LeaderboardRankTile extends StatelessWidget {
  final UserEntity user;
  final int rank;
  final bool isMe;
  final bool isWeekly;
  final VoidCallback? onTap;

  const LeaderboardRankTile({
    super.key,
    required this.user,
    required this.rank,
    required this.isMe,
    this.isWeekly = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final score = isWeekly ? user.currentWeeklyExp : user.totalExp;
    final displayName = user.getSafeDisplayName(
      fallback: context.tr('leaderboard.player', fallback: 'Player'),
    );

    final now = DateTime.now();
    final curWeekKey = WeeklyLeagueRewardHelper.getCurrentWeekKey(now);
    final prevWeekKey = WeeklyLeagueRewardHelper.getPreviousWeekKey(now);
    final isRecentPrev =
        user.previousRankWeekKey == null ||
        user.previousRankWeekKey == curWeekKey ||
        user.previousRankWeekKey == prevWeekKey;
    final effectivePrevRank =
        isRecentPrev && user.previousRank != null ? user.previousRank : null;

    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackMeta = MediaQuery.sizeOf(context).width < 360 || textScale >= 1.5;

    final scoreWidget = Text(
      '$score XP',
      style: textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w900,
        color: isMe ? indigoAccent : tokens.textPrimary,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: VowlBentoCard(
        borderRadius: 14,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        backgroundColor: isMe ? tokens.brandTint : tokens.surface,
        borderColor: isMe ? indigoAccent : tokens.border,
        borderWidth: isMe ? 1.5 : 1.0,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 26),
                  child: Text(
                    '$rank',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: isMe ? indigoAccent : tokens.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                LeaderboardRankDeltaChip(
                  currentRank: rank,
                  previousRank: effectivePrevRank,
                ),
                const SizedBox(width: 10),
                UserAvatar(photoUrl: user.photoUrl, size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        displayName,
                        softWrap: true,
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                          height: 1.15,
                        ),
                      ),
                      Text(
                        'Lv.${user.level} · ${user.currentStreak}d',
                        softWrap: true,
                        style: textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: tokens.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                if (!stackMeta) ...[const SizedBox(width: 8), scoreWidget],
              ],
            ),
            if (stackMeta) ...[
              const SizedBox(height: 6),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: scoreWidget,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
