import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Architectural `2 | 1 | 3` Clean Swiss Bento Podium card (collapsing smoothly
/// to vertical rows only on `< 340dp` or `>= 1.6x` text scale).
class LeaderboardBentoPodium extends StatelessWidget {
  final List<UserEntity> top3;
  final bool isWeekly;
  final String? currentUserId;
  final void Function(UserEntity user, int rank, bool isMe)? onUserTap;

  const LeaderboardBentoPodium({
    super.key,
    required this.top3,
    required this.isWeekly,
    this.currentUserId,
    this.onUserTap,
  });

  Color _rankBadgeColor(int rank, bool isDark) {
    switch (rank) {
      case 1:
        return isDark ? AppColors.amber500 : AppColors.amber600;
      case 2:
        return isDark ? AppColors.slate500 : AppColors.slate600;
      default:
        return const Color(0xFFB45309);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (top3.isEmpty) return const SizedBox.shrink();
    final tokens = context.tokens;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackVertical =
        MediaQuery.sizeOf(context).width < 360 || scale >= 1.5 || top3.length < 3;

    if (stackVertical) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: VowlBentoCard(
          borderRadius: 16,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < top3.length; i++) ...[
                if (i > 0)
                  Divider(height: 1, thickness: 1, color: tokens.divider),
                _PodiumCell(
                  user: top3[i],
                  rank: i + 1,
                  isWeekly: isWeekly,
                  isMe: currentUserId == top3[i].id,
                  badgeColor: _rankBadgeColor(i + 1, context.isDark),
                  isRowFallback: true,
                  onTap: () => onUserTap?.call(
                    top3[i],
                    i + 1,
                    currentUserId == top3[i].id,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    // Standard `2 | 1 | 3` architectural Swiss Bento layout.
    final slots = <(int rank, UserEntity user)>[
      (2, top3[1]),
      (1, top3[0]),
      (3, top3[2]),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: VowlBentoCard(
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
                  child: _PodiumCell(
                    user: slots[i].$2,
                    rank: slots[i].$1,
                    isWeekly: isWeekly,
                    isMe: currentUserId == slots[i].$2.id,
                    badgeColor: _rankBadgeColor(slots[i].$1, context.isDark),
                    isRowFallback: false,
                    onTap: () => onUserTap?.call(
                      slots[i].$2,
                      slots[i].$1,
                      currentUserId == slots[i].$2.id,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PodiumCell extends StatelessWidget {
  final UserEntity user;
  final int rank;
  final bool isWeekly;
  final bool isMe;
  final Color badgeColor;
  final bool isRowFallback;
  final VoidCallback onTap;

  const _PodiumCell({
    required this.user,
    required this.rank,
    required this.isWeekly,
    required this.isMe,
    required this.badgeColor,
    required this.isRowFallback,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isFirst = rank == 1;
    final score = isWeekly ? user.currentWeeklyExp : user.totalExp;
    final name = user.getSafeDisplayName(
      fallback: context.tr('leaderboard.player', fallback: 'Player'),
    );

    final cellBg = isFirst
        ? tokens.bentoCompartment
        : (isMe ? tokens.brandTint : Colors.transparent);

    if (isRowFallback) {
      return Material(
        color: cellBg,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                _RankPill(rank: rank, bg: badgeColor),
                const SizedBox(width: 10),
                UserAvatar(photoUrl: user.photoUrl, size: isFirst ? 36 : 32),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    name,
                    softWrap: true,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '$score XP',
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: badgeColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          ),
        ),
      );
    }

    return Material(
      color: cellBg,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              8,
              isFirst ? 10 : 16,
              8,
              12,
            ),
            child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              _RankPill(rank: rank, bg: badgeColor),
              const SizedBox(height: 8),
              UserAvatar(photoUrl: user.photoUrl, size: isFirst ? 44 : 36),
              const SizedBox(height: 8),
              Text(
                name,
                textAlign: TextAlign.center,
                softWrap: true,
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: tokens.textPrimary,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 4),
                Text(
                  '$score XP',
                  textAlign: TextAlign.center,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: badgeColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RankPill extends StatelessWidget {
  final int rank;
  final Color bg;

  const _RankPill({required this.rank, required this.bg});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '#$rank',
        style: textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w900,
          color: Colors.white,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
