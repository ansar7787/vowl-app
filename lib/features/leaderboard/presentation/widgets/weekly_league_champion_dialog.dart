import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/game_confetti.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/leaderboard/domain/utils/weekly_league_reward_helper.dart';
import 'package:vowl/features/social_share/domain/entities/share_card_data.dart';
import 'package:vowl/features/social_share/presentation/widgets/share_card_preview_modal.dart';

/// Clean Swiss Bento Weekly League Champion celebration dialog (`<= 240` lines).
///
/// Replaces the 610-line gradient 3D trophy canvas with crisp solid rank
/// badges, tabular coin/VIP cells, and Reduce-Motion-aware confetti.
class WeeklyLeagueChampionDialog extends StatelessWidget {
  final UserEntity user;
  final int rank;
  final int vipDays;
  final int coins;
  final String weekKey;
  final Future<void> Function()? onClaim;
  final bool isAlreadyClaimed;

  const WeeklyLeagueChampionDialog({
    super.key,
    required this.user,
    required this.rank,
    required this.vipDays,
    required this.coins,
    required this.weekKey,
    this.onClaim,
    this.isAlreadyClaimed = false,
  });

  static Future<void> show({
    required BuildContext context,
    required UserEntity user,
    required int rank,
    required int vipDays,
    required int coins,
    required String weekKey,
    Future<void> Function()? onClaim,
    bool isAlreadyClaimed = false,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => WeeklyLeagueChampionDialog(
        user: user,
        rank: rank,
        vipDays: vipDays,
        coins: coins,
        weekKey: weekKey,
        onClaim: onClaim,
        isAlreadyClaimed: isAlreadyClaimed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final amberAccent = isDark ? AppColors.amber400 : AppColors.amber600;
    final indigoAccent = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);

    final Color badgeBg = rank == 1
        ? amberAccent
        : (rank == 2
              ? (isDark ? AppColors.slate400 : AppColors.slate600)
              : (rank == 3 ? const Color(0xFFB45309) : indigoAccent));

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            insetPadding: const EdgeInsets.symmetric(horizontal: 20),
            child: VowlBentoCard(
              borderRadius: 20,
              padding: const EdgeInsets.all(20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.emoji_events_rounded,
                              size: 26,
                              color: Colors.white,
                            ),
                            Text(
                              '#$rank',
                              style: textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      WeeklyLeagueRewardHelper.getRankTitle(rank),
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${WeeklyLeagueRewardHelper.getRankSubtitle(rank)} · ${WeeklyLeagueRewardHelper.formatWeekDateRange(weekKey)}',
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: textTheme.labelMedium?.copyWith(
                        color: tokens.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 16),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (vipDays > 0) ...[
                            Expanded(
                              child: VowlBentoCard(
                                borderRadius: 14,
                                backgroundColor: tokens.bentoCompartment,
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.workspace_premium_rounded,
                                      size: 20,
                                      color: indigoAccent,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${vipDays}d VIP',
                                      style: textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w900,
                                        color: indigoAccent,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: VowlBentoCard(
                              borderRadius: 14,
                              backgroundColor: tokens.bentoCompartment,
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const VowlCoinIcon(size: 20),
                                  const SizedBox(height: 4),
                                  Text(
                                    '+$coins Coins',
                                    style: textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      color: tokens.textPrimary,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    VowlBentoButton(
                      label: isAlreadyClaimed
                          ? context.tr('store.got_it', fallback: 'GOT IT')
                          : context.tr(
                              'store.claim_reward',
                              fallback: 'CLAIM PRIZE',
                            ),
                      backgroundColor: indigoAccent,
                      onTap: () async {
                        if (!isAlreadyClaimed && onClaim != null) {
                          await onClaim!();
                        }
                        if (context.mounted) Navigator.of(context).pop();
                      },
                    ),
                    const SizedBox(height: 8),
                    VowlBentoButton(
                      label: context.tr(
                        'leaderboard.share_win',
                        fallback: 'Share Win',
                      ),
                      backgroundColor: tokens.bentoCompartment,
                      foregroundColor: tokens.textPrimary,
                      borderColor: tokens.border,
                      onTap: () {
                        ShareCardPreviewModal.show(
                          context: context,
                          data: ShareCardData.fromRank(
                            userName: user.safeDisplayName,
                            userPhotoUrl: user.photoUrl,
                            rank: rank,
                            totalXp: user.previousWeeklyExp > 0
                                ? user.previousWeeklyExp
                                : user.currentWeeklyExp,
                            streak: user.currentStreak,
                            referralCode: user.referralCode,
                            isWeekly: true,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (!reduceMotion)
            const Positioned.fill(
              child: IgnorePointer(child: GameConfetti()),
            ),
        ],
      ),
    );
  }
}
