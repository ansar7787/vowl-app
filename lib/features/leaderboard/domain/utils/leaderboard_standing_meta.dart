import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/leaderboard/domain/utils/leaderboard_ranking_helper.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_reward_helper.dart';

/// Immutable presentation metadata for [LeaderboardRankCard] computed cleanly
/// from the sorted leaderboard and current user.
class LeaderboardStandingMeta {
  final int rank;
  final int? effectivePrevRank;
  final String primaryScoreText;
  final String statusZoneText;
  final IconData statusZoneIcon;
  final Color statusZoneIconColor;
  final double relativeProgress;

  bool get isRanked => rank > 0;
  bool get isTop3 => isRanked && rank <= 3;

  const LeaderboardStandingMeta({
    required this.rank,
    required this.effectivePrevRank,
    required this.primaryScoreText,
    required this.statusZoneText,
    required this.statusZoneIcon,
    required this.statusZoneIconColor,
    required this.relativeProgress,
  });

  static LeaderboardStandingMeta compute(
    BuildContext context, {
    required List<UserEntity> allUsers,
    required UserEntity currentUser,
    required bool isWeekly,
  }) {
    final tokens = context.tokens;
    final isDark = context.isDark;
    final goldInk = isDark ? AppColors.goldLight : AppColors.goldInk;
    final indigoInk = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final warmOrangeInk = isDark
        ? const Color(0xFFFB923C)
        : const Color(0xFFEA580C);

    final rankIndex = allUsers.indexWhere((u) => u.id == currentUser.id);
    final rank = rankIndex != -1 ? rankIndex + 1 : 0;
    final isRanked = rank > 0;

    final now = DateTime.now();
    final curWeekKey = WeeklyLeagueRewardHelper.getCurrentWeekKey(now);
    final prevWeekKey = WeeklyLeagueRewardHelper.getPreviousWeekKey(now);
    final rawPrev =
        currentUser.previousRank ??
        (rankIndex != -1 ? allUsers[rankIndex].previousRank : null);
    final rawWeekKey =
        currentUser.previousRankWeekKey ??
        (rankIndex != -1 ? allUsers[rankIndex].previousRankWeekKey : null);
    final isRecentPrev =
        rawWeekKey == null ||
        rawWeekKey == curWeekKey ||
        rawWeekKey == prevWeekKey;

    final myScore = isWeekly
        ? currentUser.currentWeeklyExp
        : currentUser.totalExp;
    final topScore = allUsers.isNotEmpty
        ? (isWeekly ? allUsers.first.currentWeeklyExp : allUsers.first.totalExp)
        : 0;
    final relativeProgress = (topScore > 0 && myScore > 0)
        ? (myScore / topScore).clamp(0.04, 1.0)
        : 0.0;

    final targetGap = (isRanked && rank > 1)
        ? LeaderboardRankingHelper.computeXpToPass(
            rivalScore: isWeekly
                ? allUsers[rankIndex - 1].currentWeeklyExp
                : allUsers[rankIndex - 1].totalExp,
            myScore: myScore,
          )
        : null;
    final leadGap = (isRanked && rank == 1 && allUsers.length > 1)
        ? math.max(
            0,
            myScore -
                (isWeekly
                    ? allUsers[1].currentWeeklyExp
                    : allUsers[1].totalExp),
          )
        : null;

    if (!isWeekly) {
      final scoreText = context.tr(
        'leaderboard.lifetime_xp_score',
        args: ['${currentUser.totalExp}'],
        fallback: '${currentUser.totalExp} Lifetime XP',
      );
      final String zoneText;
      if (rank == 1 && leadGap != null) {
        zoneText = leadGap > 0
            ? 'Leading #2 by +$leadGap XP'
            : 'Tied for #1 Overall';
      } else if (isRanked && targetGap != null) {
        zoneText =
            '+$targetGap XP to #${rank - 1} · ${currentUser.currentStreak}d';
      } else {
        zoneText = context.tr(
          'leaderboard.quests_streak_summary',
          args: [
            '${currentUser.totalLevelsCompleted}',
            '${currentUser.currentStreak}',
          ],
          fallback:
              '${currentUser.totalLevelsCompleted} Quests · ${currentUser.currentStreak}d Streak',
        );
      }
      return LeaderboardStandingMeta(
        rank: rank,
        effectivePrevRank: isRecentPrev ? rawPrev : null,
        primaryScoreText: scoreText,
        statusZoneText: zoneText,
        statusZoneIcon: LucideIcons.flame,
        statusZoneIconColor: warmOrangeInk,
        relativeProgress: relativeProgress,
      );
    }

    final scoreText = context.tr(
      'leaderboard.weekly_xp_score',
      args: ['${currentUser.currentWeeklyExp}'],
      fallback: '${currentUser.currentWeeklyExp} Weekly XP',
    );
    final String zoneText;
    final IconData zoneIcon;
    final Color zoneColor;
    if (rank == 1) {
      zoneText = leadGap == null
          ? context.tr(
              'leaderboard.podium_reward_tag',
              fallback: 'Podium · VIP + Coins',
            )
          : (leadGap > 0
                ? 'Leading #2 by +$leadGap XP · VIP'
                : 'Tied for 1st · VIP + Coins');
      zoneIcon = LucideIcons.trophy;
      zoneColor = goldInk;
    } else if (rank >= 2 && rank <= 3) {
      zoneText = targetGap != null
          ? 'Podium · +$targetGap XP to #${rank - 1}'
          : context.tr(
              'leaderboard.podium_reward_tag',
              fallback: 'Podium · VIP + Coins',
            );
      zoneIcon = LucideIcons.trophy;
      zoneColor = goldInk;
    } else if (rank >= 4 && rank <= 10) {
      zoneText = targetGap != null
          ? 'Top 10 · +$targetGap XP to #${rank - 1}'
          : context.tr(
              'leaderboard.top10_reward_tag',
              fallback: 'Top 10 · 100 Coins',
            );
      zoneIcon = LucideIcons.zap;
      zoneColor = indigoInk;
    } else if (isRanked) {
      zoneText = targetGap != null
          ? 'Contender · +$targetGap XP to #${rank - 1}'
          : context.tr(
              'leaderboard.contender_push_tag',
              fallback: 'Contender · Push for Top 10',
            );
      zoneIcon = Icons.directions_run_rounded;
      zoneColor = tokens.textSecondary;
    } else {
      zoneText = context.tr(
        'leaderboard.unranked_race_hint',
        fallback: 'Play quests to join the race!',
      );
      zoneIcon = Icons.flag_rounded;
      zoneColor = tokens.textSecondary;
    }

    return LeaderboardStandingMeta(
      rank: rank,
      effectivePrevRank: isRecentPrev ? rawPrev : null,
      primaryScoreText: scoreText,
      statusZoneText: zoneText,
      statusZoneIcon: zoneIcon,
      statusZoneIconColor: zoneColor,
      relativeProgress: relativeProgress,
    );
  }
}
