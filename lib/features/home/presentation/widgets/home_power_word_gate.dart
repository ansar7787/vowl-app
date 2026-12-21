import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_button_spinner.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_color_tokens.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/home/presentation/widgets/home_power_word_logic.dart';

/// Compact Clean Swiss Bento reward pills (`+5 XP` & `+10 Coins ✓`) matching
/// `DailyGoalClaimedCoinChip` visually across Light, Dark, and Midnight modes.
class PowerWordRewardPills extends StatelessWidget {
  final Color indigoInk;
  final Color emeraldInk;
  final int xpReward;
  final int coinReward;

  const PowerWordRewardPills({
    super.key,
    required this.indigoInk,
    required this.emeraldInk,
    this.xpReward = 5,
    this.coinReward = 10,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _RewardChipBox(
          tokens: tokens,
          children: [
            Icon(Icons.bolt_rounded, size: 12, color: indigoInk),
            const SizedBox(width: 3),
            Text(
              '+$xpReward XP',
              style: textTheme.labelSmall?.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: tokens.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        _RewardChipBox(
          tokens: tokens,
          children: [
            const VowlCoinIcon(size: 12),
            const SizedBox(width: 4),
            Text(
              '+$coinReward',
              style: textTheme.labelSmall?.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: tokens.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.check_circle_rounded, size: 12, color: emeraldInk),
          ],
        ),
      ],
    );
  }
}

class _RewardChipBox extends StatelessWidget {
  final AppColorTokens tokens;
  final List<Widget> children;

  const _RewardChipBox({required this.tokens, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: tokens.border, width: 1.0),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

/// Clean Swiss Bento progressive monetization gate rendered inside
/// `HomePowerWordCard` when a free learner completes words 5, 7, or 9.
class PowerWordAdGateCard extends StatelessWidget {
  final int doneCount;
  final int totalCount;
  final int unlockedCap;
  final bool isUnlockingAd;
  final Color indigoInk;
  final Color amberInk;
  final VoidCallback onWatchAd;
  final VoidCallback onGoPremium;

  const PowerWordAdGateCard({
    super.key,
    required this.doneCount,
    required this.totalCount,
    required this.unlockedCap,
    required this.isUnlockingAd,
    required this.indigoInk,
    required this.amberInk,
    required this.onWatchAd,
    required this.onGoPremium,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final ratio = totalCount > 0 ? (doneCount / totalCount).clamp(0.0, 1.0) : 0.0;
    final copy = HomePowerWordLogic.gateCopy(unlockedCap);
    final adBg = isDark ? AppColors.indigo500 : AppColors.indigo600;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);

    Widget buildGateAction({
      required String label,
      required IconData icon,
      required Color backgroundColor,
      required Color borderColor,
      required Color iconColor,
      required Color foregroundColor,
      Widget? loadingChild,
      VoidCallback? onTap,
    }) {
      return Semantics(
        button: true,
        enabled: onTap != null,
        label: label,
        child: Material(
          color: backgroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: borderColor, width: 1.0),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            splashFactory: reduceMotion ? NoSplash.splashFactory : null,
            child: Container(
              constraints: const BoxConstraints(minHeight: 40),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
              alignment: Alignment.center,
              child:
                  loadingChild ??
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, size: 15, color: iconColor),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          softWrap: true,
                          style: textTheme.labelLarge?.copyWith(
                            fontSize: 12.5,
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                            color: foregroundColor,
                            letterSpacing: -0.1,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
            ),
          ),
        ),
      );
    }

    final watchAdBtn = buildGateAction(
      label: context.tr(copy.watchKey, fallback: copy.watchFallback),
      icon: Icons.play_circle_filled_rounded,
      backgroundColor: adBg,
      borderColor: adBg,
      iconColor: Colors.white,
      foregroundColor: Colors.white,
      loadingChild: isUnlockingAd
          ? const VowlButtonSpinner(color: Colors.white, size: 16)
          : null,
      onTap: isUnlockingAd ? null : onWatchAd,
    );

    final premiumBtn = buildGateAction(
      label: context.tr('home.power_word_go_premium', fallback: 'Go Premium'),
      icon: Icons.workspace_premium_rounded,
      backgroundColor: tokens.bentoCompartment,
      borderColor: tokens.border,
      iconColor: amberInk,
      foregroundColor: tokens.textPrimary,
      onTap: onGoPremium,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final sideBySide = constraints.maxWidth >= 285 && scale < 1.35;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            VowlProgressBar(
              progress: ratio,
              height: 4,
              activeColor: amberInk,
              trackColor: tokens.divider,
            ),
            const SizedBox(height: 7),
            Row(
              children: [
                Icon(Icons.lock_outline_rounded, size: 15, color: amberInk),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    context.tr(copy.titleKey, fallback: copy.titleFallback),
                    softWrap: true,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: tokens.textPrimary,
                      letterSpacing: -0.2,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              context.tr(
                'home.power_word_gate_desc',
                fallback: 'Watch 1 ad to unlock next words (+5 XP, +10 Coins at 10/10), or go Pro.',
              ),
              softWrap: true,
              style: textTheme.bodySmall?.copyWith(
                color: tokens.textSecondary,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 9),
            if (sideBySide)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: watchAdBtn),
                    const SizedBox(width: 8),
                    Expanded(child: premiumBtn),
                  ],
                ),
              )
            else ...[
              watchAdBtn,
              const SizedBox(height: 8),
              premiumBtn,
            ],
          ],
        );
      },
    );
  }
}
