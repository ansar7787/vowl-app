import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/leaderboard/domain/utils/leaderboard_ranking_helper.dart';
import 'package:vowl/features/leaderboard/domain/utils/leaderboard_standing_meta.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/leaderboard_rank_delta_chip.dart';

/// Symmetric `2-up` Clean Swiss Bento Standing & Next-Rival Chase Hero:
/// Left cell = `Your Rank` + Delta + XP; Right cell = actionable `Pass #N`
/// target rival + 1-tap `Earn XP` jump to practice.
class LeaderboardStandingHeroPair extends StatelessWidget {
  final List<UserEntity> users;
  final UserEntity? currentUser;
  final bool isWeekly;
  final VoidCallback onScrollToMe;
  final VoidCallback onEarnXp;

  const LeaderboardStandingHeroPair({
    super.key,
    required this.users,
    required this.currentUser,
    required this.isWeekly,
    required this.onScrollToMe,
    required this.onEarnXp,
  });

  @override
  Widget build(BuildContext context) {
    final user = currentUser;
    if (user == null) return const SizedBox.shrink();

    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    final meta = LeaderboardStandingMeta.compute(
      context,
      allUsers: users,
      currentUser: user,
      isWeekly: isWeekly,
    );
    final rankIndex = users.indexWhere((u) => u.id == user.id);
    final myScore = isWeekly ? user.currentWeeklyExp : user.totalExp;
    final rivalAbove = rankIndex > 0 ? users[rankIndex - 1] : null;
    final rivalXpGap = rivalAbove != null
        ? LeaderboardRankingHelper.computeXpToPass(
            rivalScore: isWeekly
                ? rivalAbove.currentWeeklyExp
                : rivalAbove.totalExp,
            myScore: myScore,
          )
        : null;

    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackCols = MediaQuery.sizeOf(context).width < 340 || scale >= 1.6;

    final standingCard = VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(12),
      borderColor: meta.isTop3 ? amberAccent : indigoAccent,
      onTap: meta.isRanked ? onScrollToMe : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr(
                    'leaderboard.my_rank_eyebrow',
                    fallback: 'MY RANK',
                  ),
                  softWrap: true,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: indigoAccent,
                  ),
                ),
              ),
              if (meta.isRanked)
                LeaderboardRankDeltaChip(
                  currentRank: meta.rank,
                  previousRank: meta.effectivePrevRank,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            meta.isRanked ? '#${meta.rank}' : '—',
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: tokens.textPrimary,
              height: 1.05,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            meta.primaryScoreText,
            softWrap: true,
            style: textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: tokens.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 6),
          VowlProgressBar(
            progress: meta.relativeProgress,
            height: 4,
            activeColor: meta.isTop3 ? amberAccent : indigoAccent,
            trackColor: tokens.divider,
          ),
        ],
      ),
    );

    final String rightEyebrow;
    final String rightHeadline;
    final String rightSub;
    if (rivalAbove != null && rivalXpGap != null) {
      rightEyebrow = context.tr('leaderboard.next_target', fallback: 'PASS NEXT');
      rightHeadline = '#$rankIndex ${rivalAbove.getSafeDisplayName(fallback: context.tr('leaderboard.player', fallback: 'Player'))}';
      rightSub = context.tr(
        'leaderboard.xp_needed_short',
        args: ['$rivalXpGap'],
        fallback: '+$rivalXpGap XP needed',
      );
    } else if (meta.rank == 1) {
      rightEyebrow = context.tr('leaderboard.leader_badge', fallback: 'LEADER');
      rightHeadline = context.tr('leaderboard.defend_top', fallback: 'Hold #1 Spot');
      rightSub = meta.statusZoneText;
    } else {
      rightEyebrow = context.tr('leaderboard.join_race', fallback: 'JOIN RACE');
      rightHeadline = context.tr('leaderboard.earn_xp_cta', fallback: 'Play Any Quest');
      rightSub = context.tr('leaderboard.start_climbing', fallback: 'Earn XP to rank');
    }

    final targetCard = VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(12),
      backgroundColor: tokens.bentoCompartment,
      onTap: onEarnXp,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  rightEyebrow,
                  softWrap: true,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: meta.rank == 1 ? amberAccent : tokens.textSecondary,
                  ),
                ),
              ),
              if (rivalAbove != null)
                UserAvatar(photoUrl: rivalAbove.photoUrl, size: 22),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            rightHeadline,
            softWrap: true,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: tokens.textPrimary,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            rightSub,
            softWrap: true,
            style: textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: indigoAccent,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            context.tr('leaderboard.earn_xp_btn', fallback: 'Earn XP ›'),
            softWrap: true,
            style: textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: tokens.textPrimary,
            ),
          ),
        ],
      ),
    );

    if (stackCols) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [standingCard, const SizedBox(height: 10), targetCard],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: standingCard),
            const SizedBox(width: 10),
            Expanded(child: targetCard),
          ],
        ),
      ),
    );
  }
}
