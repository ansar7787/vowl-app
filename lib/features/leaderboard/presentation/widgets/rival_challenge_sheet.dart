import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/leaderboard/domain/utils/leaderboard_ranking_helper.dart';
import 'package:vowl/features/leaderboard/presentation/widgets/rival_compare_widgets.dart';

/// Clean Swiss Bento Head-to-Head Rival comparison modal sheet (`<= 175` lines).
class RivalChallengeSheet extends StatelessWidget {
  final UserEntity rival;
  final int rivalRank;
  final UserEntity currentUser;
  final int? currentUserRank;
  final bool isWeekly;
  final VoidCallback onStartDuel;
  final VoidCallback onShareChallenge;

  const RivalChallengeSheet({
    super.key,
    required this.rival,
    required this.rivalRank,
    required this.currentUser,
    this.currentUserRank,
    this.isWeekly = true,
    required this.onStartDuel,
    VoidCallback? onShareChallenge,
    VoidCallback? onShareRoomCode,
  }) : onShareChallenge = onShareChallenge ?? onShareRoomCode ?? _defaultNoop;

  static void _defaultNoop() {}

  static Future<void> show({
    required BuildContext context,
    required UserEntity rival,
    required int rivalRank,
    required UserEntity currentUser,
    int? currentUserRank,
    bool isWeekly = true,
    required VoidCallback onStartDuel,
    VoidCallback? onShareChallenge,
    VoidCallback? onShareRoomCode,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RivalChallengeSheet(
        rival: rival,
        rivalRank: rivalRank,
        currentUser: currentUser,
        currentUserRank: currentUserRank,
        isWeekly: isWeekly,
        onStartDuel: onStartDuel,
        onShareChallenge: onShareChallenge,
        onShareRoomCode: onShareRoomCode,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;

    final myXp = isWeekly ? currentUser.currentWeeklyExp : currentUser.totalExp;
    final rivalXp = isWeekly ? rival.currentWeeklyExp : rival.totalExp;
    final isAhead = myXp > rivalXp;
    final gap = LeaderboardRankingHelper.computeXpToPass(
      rivalScore: rivalXp,
      myScore: myXp,
    );
    final gapLabel = isAhead
        ? context.tr(
            'leaderboard.you_lead_by',
            args: ['${myXp - rivalXp}'],
            fallback: 'You lead by +${myXp - rivalXp} XP',
          )
        : context.tr(
            'leaderboard.xp_needed_to_pass',
            args: ['$gap', '$rivalRank'],
            fallback: '+$gap XP needed to pass #$rivalRank',
          );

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
          const SizedBox(height: 14),
          Text(
            context.tr('leaderboard.rival_matchup', fallback: 'Rival Matchup'),
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            gapLabel,
            softWrap: true,
            style: textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: isAhead ? emeraldAccent : indigoAccent,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 14),
          RivalCompareHeader(
            currentUser: currentUser,
            rival: rival,
            currentUserRank: currentUserRank,
            rivalRank: rivalRank,
            myXp: myXp,
            rivalXp: rivalXp,
          ),
          const SizedBox(height: 16),
          VowlBentoButton(
            label: context.tr(
              'leaderboard.challenge_duel',
              fallback: 'Challenge in 1v1 Arena',
            ),
            backgroundColor: indigoAccent,
            leadingIcon: Icons.bolt_rounded,
            onTap: () {
              Navigator.pop(context);
              onStartDuel();
            },
          ),
          const SizedBox(height: 8),
          VowlBentoButton(
            label: context.tr('leaderboard.share_rank', fallback: 'Share Standing'),
            backgroundColor: tokens.bentoCompartment,
            foregroundColor: tokens.textPrimary,
            borderColor: tokens.border,
            onTap: () {
              Navigator.pop(context);
              onShareChallenge();
            },
          ),
        ],
      ),
    );
  }
}
