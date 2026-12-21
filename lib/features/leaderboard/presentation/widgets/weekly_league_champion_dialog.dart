import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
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

/// Clean 2027 Swiss Bento Weekly League Prize confirmation dialog styled like
/// [PremiumSuccessOverlay]: crisp Emerald confirmation frame & pill when
/// [isAlreadyClaimed] is true, eliminating redundant snackbar clutter.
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
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);

    final Color badgeBg = isAlreadyClaimed
        ? emeraldAccent
        : rank == 1
        ? amberAccent
        : rank == 2
        ? (isDark ? AppColors.slate400 : AppColors.slate600)
        : (rank == 3 ? AppColors.amber600 : indigoAccent);

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            insetPadding: const EdgeInsets.symmetric(horizontal: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: VowlBentoCard(
                borderRadius: 18,
                borderColor: isAlreadyClaimed ? emeraldAccent : tokens.border,
                padding: EdgeInsets.zero,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                        child: Column(
                          children: [
                            Center(
                              child: Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  color: badgeBg,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: isAlreadyClaimed
                                    ? const Icon(LucideIcons.checkCircle2, color: Colors.white, size: 30)
                                    : Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          const Icon(Icons.emoji_events_rounded, size: 24, color: Colors.white),
                                          Text(
                                            '#$rank',
                                            style: textTheme.labelMedium?.copyWith(
                                              fontWeight: FontWeight.w900,
                                              color: Colors.white,
                                              fontFeatures: const [FontFeature.tabularFigures()],
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                            if (isAlreadyClaimed) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: tokens.successContainer,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: emeraldAccent.withValues(alpha: 0.4)),
                                ),
                                child: Text(
                                  context.tr('home.reward_claimed_badge', fallback: 'REWARD CLAIMED'),
                                  style: textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.6,
                                    color: emeraldAccent,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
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
                            Row(
                              children: [
                                if (vipDays > 0) ...[
                                  Expanded(
                                    child: _RewardTile(
                                      icon: Icon(
                                        Icons.workspace_premium_rounded,
                                        size: 20,
                                        color: indigoAccent,
                                      ),
                                      label: '${vipDays}d VIP',
                                      labelColor: indigoAccent,
                                      backgroundColor: tokens.bentoCompartment,
                                      textTheme: textTheme,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                ],
                                Expanded(
                                  child: _RewardTile(
                                    icon: const VowlCoinIcon(size: 20),
                                    label: '+$coins Coins',
                                    labelColor: tokens.textPrimary,
                                    backgroundColor: tokens.bentoCompartment,
                                    textTheme: textTheme,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Divider(height: 1, thickness: 1, color: tokens.border),
                      Container(
                        color: tokens.bentoCompartment,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            VowlBentoButton(
                              label: isAlreadyClaimed
                                  ? context.tr('store.got_it', fallback: 'GOT IT')
                                  : context.tr('store.claim_reward', fallback: 'CLAIM PRIZE'),
                              backgroundColor: isAlreadyClaimed ? emeraldAccent : indigoAccent,
                              onTap: () async {
                                if (!isAlreadyClaimed && onClaim != null) await onClaim!();
                                if (context.mounted) Navigator.of(context).pop();
                              },
                            ),
                            const SizedBox(height: 8),
                            VowlBentoButton(
                              label: context.tr('leaderboard.share_win', fallback: 'Share Win'),
                              backgroundColor: tokens.surface,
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
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (!reduceMotion) const Positioned.fill(child: IgnorePointer(child: GameConfetti())),
        ],
      ),
    );
  }
}

class _RewardTile extends StatelessWidget {
  final Widget icon;
  final String label;
  final Color labelColor;
  final Color backgroundColor;
  final TextTheme textTheme;

  const _RewardTile({
    required this.icon,
    required this.label,
    required this.labelColor,
    required this.backgroundColor,
    required this.textTheme,
  });

  @override
  Widget build(BuildContext context) {
    return VowlBentoCard(
      borderRadius: 14,
      backgroundColor: backgroundColor,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          icon,
          const SizedBox(height: 5),
          Text(
            label,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: labelColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
