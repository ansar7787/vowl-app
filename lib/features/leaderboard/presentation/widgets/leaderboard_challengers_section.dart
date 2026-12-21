import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/leaderboard_rank_tile.dart';

/// Sliver list & empty/prizes header for ranks `4..N` on [LeaderboardContentView].
class LeaderboardChallengersHeaderSliver extends StatelessWidget {
  final bool isWeekly;
  final VoidCallback onOpenPrizes;

  const LeaderboardChallengersHeaderSliver({
    super.key,
    required this.isWeekly,
    required this.onOpenPrizes,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        child: Row(
          children: [
            Expanded(
              child: Text(
                context.tr('leaderboard.top_challengers', fallback: 'Challengers'),
                softWrap: true,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: tokens.textPrimary,
                ),
              ),
            ),
            if (isWeekly)
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: onOpenPrizes,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Text(
                    context.tr(
                      'leaderboard.prizes_link',
                      fallback: 'Top 10 Prizes ›',
                    ),
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: indigoAccent,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class LeaderboardChallengersListSliver extends StatelessWidget {
  final List<UserEntity> users;
  final String? currentUserId;
  final bool isWeekly;
  final Key? myRankKey;
  final void Function(UserEntity user, int rank, bool isMe) onUserTap;

  const LeaderboardChallengersListSliver({
    super.key,
    required this.users,
    required this.currentUserId,
    required this.isWeekly,
    this.myRankKey,
    required this.onUserTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    if (users.length <= 3) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: VowlBentoCard(
            borderRadius: 14,
            padding: const EdgeInsets.all(16),
            child: Text(
              context.tr(
                'leaderboard.more_challengers_hint',
                fallback: 'Complete quests to climb past the podium!',
              ),
              textAlign: TextAlign.center,
              softWrap: true,
              style: textTheme.bodySmall?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      );
    }

    return SliverList.builder(
      itemCount: users.length - 3,
      itemBuilder: (_, idx) {
        final user = users[idx + 3];
        final rank = idx + 4;
        final isMe = currentUserId == user.id;
        return LeaderboardRankTile(
          key: isMe ? myRankKey : null,
          user: user,
          rank: rank,
          isMe: isMe,
          isWeekly: isWeekly,
          onTap: () => onUserTap(user, rank, isMe),
        );
      },
    );
  }
}

/// Floating bottom-right Clean Swiss Bento `#Rank` scroll jump pill.
class LeaderboardFindMePill extends StatelessWidget {
  final int rank;
  final VoidCallback onTap;

  const LeaderboardFindMePill({
    super.key,
    required this.rank,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    return PositionedDirectional(
      bottom: MediaQuery.paddingOf(context).bottom + 16,
      end: 16,
      child: VowlBentoCard(
        borderRadius: 20,
        backgroundColor: indigoAccent,
        borderColor: indigoAccent,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        onTap: onTap,
        semanticsLabel: context.tr(
          'leaderboard.find_me_label',
          fallback: 'Scroll to my rank (#{0})',
          args: ['$rank'],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.my_location_rounded, size: 16, color: Colors.white),
            const SizedBox(width: 6),
            Text(
              '#$rank',
              style: textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w900,
                color: Colors.white,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
