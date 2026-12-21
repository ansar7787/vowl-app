import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/user_avatar.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';

/// Clean Swiss Bento personal standing modal sheet on `LeaderboardScreen`.
class PrestigeTrophySheet extends StatelessWidget {
  final UserEntity user;
  final int rank;
  final bool isWeekly;
  final VoidCallback onShareRank;

  const PrestigeTrophySheet({
    super.key,
    required this.user,
    required this.rank,
    this.isWeekly = true,
    required this.onShareRank,
  });

  static Future<void> show({
    required BuildContext context,
    required UserEntity user,
    required int rank,
    bool isWeekly = true,
    required VoidCallback onShareRank,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PrestigeTrophySheet(
        user: user,
        rank: rank,
        isWeekly: isWeekly,
        onShareRank: onShareRank,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final xp = isWeekly ? user.currentWeeklyExp : user.totalExp;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(top: BorderSide(color: tokens.border, width: 1.0)),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.paddingOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: tokens.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              UserAvatar(photoUrl: user.photoUrl, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.getSafeDisplayName(fallback: 'Learner'),
                      softWrap: true,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: tokens.textPrimary,
                      ),
                    ),
                    Text(
                      isWeekly
                          ? context.tr(
                              'leaderboard.weekly_league_tab',
                              fallback: 'Weekly League',
                            )
                          : context.tr(
                              'leaderboard.all_time_tab',
                              fallback: 'All-Time',
                            ),
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: rank <= 3 ? amberAccent : indigoAccent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '#$rank',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _StatCell(label: 'XP', value: '$xp'),
                const SizedBox(width: 8),
                _StatCell(label: 'Streak', value: '${user.currentStreak}d'),
                const SizedBox(width: 8),
                _StatCell(label: 'Level', value: 'Lv.${user.level}'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          VowlBentoButton(
            label: context.tr('leaderboard.share_rank', fallback: 'Share Rank'),
            backgroundColor: indigoAccent,
            leadingIcon: Icons.ios_share_rounded,
            onTap: () {
              Navigator.pop(context);
              onShareRank();
            },
          ),
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final String label;
  final String value;

  const _StatCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: VowlBentoCard(
        borderRadius: 12,
        backgroundColor: tokens.bentoCompartment,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Column(
          children: [
            Text(
              value,
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w900,
                color: tokens.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: tokens.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
