import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/arena/domain/entities/arena_rank.dart';
import 'package:vowl/features/arena/presentation/widgets/arena_rank_badge.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Unified Clean Swiss Bento Player Rank & Career Record Card replacing legacy
/// duplicate Hero, 2x2 Metrics, and Coin Summary cards with one clean module.
class ArenaRankRecordCard extends StatelessWidget {
  final UserEntity user;
  final int totalDuels;
  final int winRatePercent;
  final int dailyPlayed;

  const ArenaRankRecordCard({
    super.key,
    required this.user,
    required this.totalDuels,
    required this.winRatePercent,
    required this.dailyPlayed,
  });

  int _computeNetCoins() {
    final careerStaked = totalDuels * 30;
    final careerEarned = (user.duelWins * 50) + (user.duelLosses * 10);
    int historyEarned = 0;
    int historyStaked = 0;
    for (final entry in user.coinHistory) {
      final key = entry['titleKey'] as String? ?? '';
      final amt = (entry['amount'] as num?)?.toInt() ?? 0;
      if (key.contains('arena_duel_win') ||
          key.contains('arena_duel_perfect') ||
          key.contains('arena_duel_consolation') ||
          key.contains('arena_duel_refund') ||
          key.contains('arena_duel_draw')) {
        historyEarned += amt;
      } else if (key.contains('arena_duel_stake')) {
        historyStaked += amt.abs();
      }
    }
    return max(careerEarned, historyEarned) - max(careerStaked, historyStaked);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final brandAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;

    final rank = user.duelWins.arenaRank;
    final nextRank = rank.nextRank;
    final progress = rank.progressToNext(user.duelWins);
    final netCoins = _computeNetCoins();
    final fmt = NumberFormat.decimalPattern();
    final netLabel = netCoins >= 0
        ? '+${fmt.format(netCoins)}'
        : '-${fmt.format(netCoins.abs())}';

    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final twoByTwo = MediaQuery.sizeOf(context).width < 360 || textScale >= 1.35;

    final cells = [
      _RecordCell(
        key: const ValueKey('arena_metric_tile_wins'),
        label: context.tr('arena.wins_label', fallback: 'Wins'),
        value: fmt.format(user.duelWins),
        color: tokens.success,
      ),
      _RecordCell(
        key: const ValueKey('arena_metric_tile_losses'),
        label: context.tr('arena.losses_label', fallback: 'Losses'),
        value: fmt.format(user.duelLosses),
        color: tokens.error,
      ),
      _RecordCell(
        key: const ValueKey('arena_metric_tile_win_rate'),
        label: context.tr('arena.win_rate_label', fallback: 'Win Rate'),
        value: '$winRatePercent%',
        color: brandAccent,
      ),
      _RecordCell(
        key: const ValueKey('arena_metric_tile_net_coins'),
        label: context.tr('arena.net_coins_label', fallback: 'Net Coins'),
        value: netLabel,
        color: netCoins >= 0 ? tokens.success : tokens.error,
      ),
    ];

    return VowlBentoCard(
      borderRadius: 18,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              UserAvatar(
                photoUrl: user.photoUrl,
                size: 48,
                border: Border.all(
                  color: brandAccent.withValues(alpha: 0.35),
                  width: 1.5,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.safeDisplayName,
                      softWrap: true,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ArenaRankBadge(
                          rank: rank,
                          compact: false,
                          isDark: isDark,
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.bentoCompartment,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: tokens.borderSubtle),
                          ),
                          child: Text(
                            '$dailyPlayed today',
                            style: textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: tokens.textSecondary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  nextRank != null
                      ? '${context.tr('arena.next_rank_prefix', fallback: 'Next:')} ${nextRank.label}'
                      : context.tr(
                          'arena.max_rank_reached',
                          fallback: 'Max Arena Rank Reached',
                        ),
                  softWrap: true,
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                nextRank != null
                    ? '${user.duelWins}/${nextRank.minWins} wins'
                    : '${user.duelWins} wins',
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: tokens.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          VowlProgressBar(
            progress: progress,
            activeColor: rank == ArenaRank.champion
                ? (isDark ? AppColors.amber400 : AppColors.amber600)
                : brandAccent,
            height: 6,
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: twoByTwo
                ? Column(
                    children: [
                      IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(child: cells[0]),
                            VerticalDivider(width: 1, color: tokens.divider),
                            Expanded(child: cells[1]),
                          ],
                        ),
                      ),
                      Divider(height: 1, color: tokens.divider),
                      IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(child: cells[2]),
                            VerticalDivider(width: 1, color: tokens.divider),
                            Expanded(child: cells[3]),
                          ],
                        ),
                      ),
                    ],
                  )
                : IntrinsicHeight(
                    child: Row(
                      children: [
                        for (int i = 0; i < cells.length; i++) ...[
                          if (i > 0)
                            VerticalDivider(width: 1, color: tokens.divider),
                          Expanded(child: cells[i]),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _RecordCell extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _RecordCell({
    super.key,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            textAlign: TextAlign.center,
            softWrap: true,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            softWrap: true,
            style: textTheme.labelSmall?.copyWith(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: tokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
