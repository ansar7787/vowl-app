import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/home/presentation/widgets/home_daily_goal_xp_section.dart';

export 'home_daily_goal_weekly_strip.dart';

/// Top Swiss Bento header compartment for `HomeDailyGoalCard`.
class DailyGoalHeaderBar extends StatelessWidget {
  final int todayXp;
  final int targetXp;
  final bool goalReached;
  final int? claimedBonusCoins;
  final bool isBonusReceiptOpen;
  final VoidCallback? onToggleBonusReceipt;
  final Color statusColor;
  final Color xpInkColor;
  final Color emeraldInk;

  const DailyGoalHeaderBar({
    super.key,
    required this.todayXp,
    required this.targetXp,
    required this.goalReached,
    this.claimedBonusCoins,
    this.isBonusReceiptOpen = false,
    this.onToggleBonusReceipt,
    required this.statusColor,
    required this.xpInkColor,
    required this.emeraldInk,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final hasCoinAmount = claimedBonusCoins != null && claimedBonusCoins! > 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6.5),
      decoration: BoxDecoration(
        color: tokens.bentoCompartment,
        border: Border(bottom: BorderSide(color: tokens.border, width: 1.0)),
      ),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: 8,
          runSpacing: 4,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    context.tr(
                      'home.todays_goal_title',
                      fallback: "Today's Goal",
                    ),
                    softWrap: true,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (hasCoinAmount && onToggleBonusReceipt != null)
                  DailyGoalClaimedCoinChip(
                    coins: claimedBonusCoins!,
                    isOpen: isBonusReceiptOpen,
                    emeraldInk: emeraldInk,
                    onTap: onToggleBonusReceipt!,
                  ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$todayXp/$targetXp XP',
                      style: textTheme.labelMedium?.copyWith(
                        color: xpInkColor,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (goalReached) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.check_circle_rounded,
                        size: 14,
                        color: emeraldInk,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Edge-to-edge Daily Vault claim compartment inside `HomeDailyGoalCard`.
class DailyGoalVaultBar extends StatelessWidget {
  final bool isVaultClaimed;
  final bool isUnlocked;
  final bool isClaiming;
  final int? awardedCoins;
  final Color freshEmerald;
  final VoidCallback onClaimTap;

  const DailyGoalVaultBar({
    super.key,
    required this.isVaultClaimed,
    required this.isUnlocked,
    required this.isClaiming,
    required this.awardedCoins,
    required this.freshEmerald,
    required this.onClaimTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final unlockedBg = isDark ? AppColors.indigo500 : AppColors.indigo600;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6.5),
      decoration: BoxDecoration(
        color: tokens.bentoCompartment,
        border: Border(top: BorderSide(color: tokens.border, width: 1.0)),
      ),
      child: isVaultClaimed
          ? ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 34),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: freshEmerald,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      awardedCoins != null
                          ? context.tr(
                              'home.vault_claimed_coins',
                              args: [awardedCoins.toString()],
                              fallback: '+$awardedCoins Coins Claimed Today',
                            )
                          : context.tr(
                              'home.vault_claimed_today',
                              fallback: 'Daily Bonus Claimed',
                            ),
                      softWrap: true,
                      style: textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: freshEmerald,
                      ),
                    ),
                  ),
                ],
              ),
            )
          : VowlBentoButton(
              label: isClaiming
                  ? context.tr('home.claiming_vault', fallback: 'Claiming...')
                  : (isUnlocked
                        ? context.tr(
                            'home.claim_daily_vault_cta',
                            fallback: 'Claim Daily Bonus',
                          )
                        : context.tr(
                            'home.vault_locked_cta',
                            fallback: '1 lesson or word to unlock',
                          )),
              leadingIcon: isUnlocked
                  ? Icons.card_giftcard_rounded
                  : Icons.lock_outline_rounded,
              backgroundColor: isUnlocked ? unlockedBg : tokens.surface,
              foregroundColor: isUnlocked ? Colors.white : tokens.textSecondary,
              borderColor: isUnlocked ? null : tokens.border,
              onTap: onClaimTap,
            ),
    );
  }
}

/// Edge-to-edge warning strip shown when the learner has a streak >= 2 and 0 Shields.
class DailyGoalShieldBar extends StatelessWidget {
  final Color freshAmberInk;

  const DailyGoalShieldBar({super.key, required this.freshAmberInk});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: () {
        if (di.sl.isRegistered<HapticService>()) {
          di.sl<HapticService>().selection();
        }
        context.push(AppRouter.streakRoute);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: tokens.bentoCompartment,
          border: Border(top: BorderSide(color: tokens.border, width: 1.0)),
        ),
        child: Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: freshAmberInk,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                context.tr(
                  'home.shield_vulnerable_nudge',
                  fallback: '0 Shields — Protect streak ›',
                ),
                softWrap: true,
                style: textTheme.labelSmall?.copyWith(
                  color: freshAmberInk,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
