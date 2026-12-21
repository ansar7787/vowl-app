import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/mastery_duel/domain/entities/mastery_duel_result.dart';

/// Unified Coins + Mastered Badge + Watch Ad Reward Strip for
/// [MasteryDuelResultDialog].
class MasteryDuelRewardBanner extends StatelessWidget {
  final MasteryDuelResult result;
  final bool showAdOption;
  final bool adLoading;
  final bool adClaimed;
  final int adBonusCoins;
  final VoidCallback onWatchAd;

  const MasteryDuelRewardBanner({
    super.key,
    required this.result,
    required this.showAdOption,
    required this.adLoading,
    required this.adClaimed,
    required this.adBonusCoins,
    required this.onWatchAd,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final goldAccent = context.isDark ? AppColors.amber400 : AppColors.amber600;
    final isDoubleWin =
        result.outcome == MasteryDuelOutcome.win && result.coinsAwarded > 0;

    final (String text, Color color, IconData icon, bool isCoinReward) =
        result.coinsAwarded > 0
            ? (
                context.tr(
                  'mastery_duel.coins_earned',
                  args: ['${result.coinsAwarded}'],
                  fallback: '+${result.coinsAwarded} Coins Earned',
                ),
                goldAccent,
                LucideIcons.sparkles,
                true,
              )
            : result.coinsQueued > 0
            ? (
                context.tr(
                  'mastery_duel.coins_queued',
                  args: ['${result.coinsQueued}'],
                  fallback: 'Win saved! +${result.coinsQueued} coins will sync online.',
                ),
                goldAccent,
                LucideIcons.sparkles,
                true,
              )
            : result.dailyCapReached
            ? (
                context.tr(
                  'mastery_duel.daily_cap_reached',
                  fallback: 'Daily 5-win coin limit reached. Best score saved.',
                ),
                tokens.success,
                LucideIcons.award,
                false,
              )
            : result.outcome == MasteryDuelOutcome.loss
            ? (
                context.tr(
                  'mastery_duel.loss_note',
                  fallback: 'No coins lost — try another round.',
                ),
                tokens.textSecondary,
                LucideIcons.shieldCheck,
                false,
              )
            : (
                context.tr(
                  'mastery_duel.draw_note',
                  fallback: 'Tie match — no coins lost. Win next round for +5 coins.',
                ),
                goldAccent,
                LucideIcons.swords,
                false,
              );

    return VowlBentoCard(
      borderRadius: 14,
      backgroundColor: tokens.bentoCompartment,
      borderColor: color.withValues(alpha: 0.30),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 4,
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              isCoinReward ? const VowlCoinIcon.stack(size: 16) : Icon(icon, size: 15, color: color),
              Text(
                text,
                textAlign: TextAlign.center,
                softWrap: true,
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: color,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (result.earnedCrown)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: goldAccent, borderRadius: BorderRadius.circular(6)),
                  child: Text(
                    context.tr('mastery_duel.badge_earned', fallback: 'MASTERED'),
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
          if (adClaimed) ...[
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle_rounded, size: 13, color: tokens.success),
                const SizedBox(width: 4),
                Text(
                  context.tr(
                    'mastery_duel.ad_bonus_added',
                    args: ['$adBonusCoins'],
                    fallback: '+$adBonusCoins Bonus Coins Added!',
                  ),
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: tokens.success,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ] else if (showAdOption) ...[
            const SizedBox(height: 8),
            VowlBentoButton(
              label: adLoading
                  ? context.tr('mastery_duel.loading_ad', fallback: 'Loading ad...')
                  : (isDoubleWin
                        ? context.tr(
                            'mastery_duel.ad_double_coins',
                            args: ['$adBonusCoins'],
                            fallback: '2x Bonus (+$adBonusCoins Coins)',
                          )
                        : context.tr(
                            'mastery_duel.ad_earn_coins',
                            args: ['$adBonusCoins'],
                            fallback: 'Watch Ad (+$adBonusCoins Coins)',
                          )),
              leadingIcon: Icons.play_circle_filled_rounded,
              minHeight: 38,
              backgroundColor: isDoubleWin ? goldAccent : tokens.surface,
              foregroundColor: isDoubleWin ? Colors.white : goldAccent,
              borderColor: isDoubleWin ? null : goldAccent.withValues(alpha: 0.45),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              onTap: adLoading ? null : onWatchAd,
            ),
          ],
        ],
      ),
    );
  }
}
