import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/presentation/widgets/game_confetti.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Clean-White Swiss Bento modal shown when a level milestone bounty is claimed.
class AdventureMilestoneDialog extends StatelessWidget {
  final String rewardAmount;

  const AdventureMilestoneDialog({super.key, required this.rewardAmount});

  static Future<void> show(BuildContext context, {required String rewardAmount}) {
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => Stack(
        children: [
          Center(child: AdventureMilestoneDialog(rewardAmount: rewardAmount)),
          if (!reduceMotion)
            const Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(child: GameConfetti(shouldPop: false)),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final emeraldAccent = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final goldAccent = isDark ? AppColors.amber400 : AppColors.amber600;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: tokens.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: emeraldAccent.withValues(alpha: isDark ? 0.16 : 0.10),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: emeraldAccent.withValues(alpha: 0.28)),
                ),
                child: Icon(LucideIcons.award, color: emeraldAccent, size: 24),
              ),
              const SizedBox(height: 14),
              Text(
                context.tr('adventure.milestone_unlocked', fallback: 'Milestone Claimed'),
                textAlign: TextAlign.center,
                softWrap: true,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                context.tr(
                  'adventure.milestone_reward_desc',
                  args: [rewardAmount],
                  fallback: 'You claimed $rewardAmount Coins for your adventure!',
                ),
                textAlign: TextAlign.center,
                softWrap: true,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                  color: tokens.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: tokens.bentoCompartment,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: goldAccent.withValues(alpha: 0.30)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const VowlCoinIcon(size: 18),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '+$rewardAmount Coins',
                        softWrap: true,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: goldAccent,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              VowlBentoButton(
                label: context.tr('common.done', fallback: 'Done'),
                onTap: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
