import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:vowl/core/presentation/widgets/buddy_avatar.dart';
import 'package:vowl/core/presentation/widgets/progressive_egg_widget.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_coin_icon.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/onboarding/domain/placement_engine.dart';
import 'package:vowl/features/onboarding/presentation/widgets/hatching_reveal_parts.dart';

/// 2027 Clean-White Swiss Bento Buddy Reveal Card:
/// - Tier 1: Ownership badge + Buddy pedestal + `[Name] [Edit]` + role line
/// - Tier 2: Aligned Voice Intro compartment (`VOICE INTRO` + `Listen` pill + quote)
/// - Tier 3: Symmetric 50/50 KPI bar (`Starting Level • Adjust` | `Starter Bonus`)
class HatchingRevealCard extends StatelessWidget {
  final SkillTier skillTier;
  final String mascotId;
  final String buddyName;
  final int starterCoins;
  final String introMessage;
  final bool isSpeaking;
  final VoidCallback onAdjustLevel;
  final VoidCallback onRenameBuddy;
  final VoidCallback onReplayVoice;

  const HatchingRevealCard({
    super.key,
    required this.skillTier,
    required this.mascotId,
    required this.buddyName,
    required this.starterCoins,
    required this.introMessage,
    required this.isSpeaking,
    required this.onAdjustLevel,
    required this.onRenameBuddy,
    required this.onReplayVoice,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final indigoFill = context.isDark ? AppColors.indigo500 : AppColors.indigo600;
    final amber = context.isDark ? AppColors.amber400 : AppColors.amber600;
    final tierLabel = context.tr('tiers.${skillTier.id}', fallback: skillTier.displayLabel);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final reduceMotion = VowlMotion.shouldReduceMotion(context);

    return VowlBentoCard(
      borderRadius: 16,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                  decoration: BoxDecoration(
                    color: tokens.brandTint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    context.tr('hatching.unlocked_badge', fallback: 'Unlocked for You'),
                    style: textTheme.labelSmall?.copyWith(color: indigo, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 12),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    const SizedBox(width: 156, height: 116, child: Center(child: EggShellBurstOverlay(size: 164))),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: reduceMotion ? 1.0 : 0.72, end: 1.0),
                      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 420),
                      curve: Curves.easeOutBack,
                      builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
                      child: RepaintBoundary(
                        child: reduceMotion
                            ? BuddyAvatar(buddyKey: mascotId, emotion: 'happy', size: 106)
                            : BuddyAvatar(buddyKey: mascotId, emotion: 'happy', size: 106)
                                .animate(onPlay: (c) => c.repeat(reverse: true))
                                .moveY(begin: -2.5, end: 2.5, duration: 2200.ms, curve: Curves.easeInOut),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      buddyName,
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: textTheme.headlineMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    HatchingBrandEditPill(
                      label: context.tr('hatching.edit_short', fallback: 'Edit'),
                      fill: indigoFill,
                      onTap: onRenameBuddy,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr('hatching.companion_subtitle', fallback: 'Your Vowl learning partner'),
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: tokens.border),
          Container(
            color: tokens.bentoCompartment,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      context.tr('hatching.voice_intro_label', fallback: 'VOICE INTRO'),
                      style: textTheme.labelSmall?.copyWith(
                        color: tokens.textTertiary,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                    HatchingListenPill(
                      icon: isSpeaking ? Icons.graphic_eq_rounded : Icons.volume_up_rounded,
                      label: context.tr('hatching.listen', fallback: 'Listen'),
                      indigo: indigo,
                      activeFill: indigoFill,
                      filled: isSpeaking,
                      onTap: onReplayVoice,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 330),
                    child: Text(
                      introMessage,
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: textTheme.bodyMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w500,
                        height: 1.45,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: tokens.border),
          LayoutBuilder(
            builder: (context, constraints) {
              final stackPair = constraints.maxWidth < 290 || textScale >= 1.6;
              final levelCell = HatchingKpiCell(
                eyebrow: context.tr('hatching.day_one_focus_label', fallback: 'Day-1 Focus'),
                actionText: context.tr('hatching.adjust', fallback: 'Adjust'),
                actionColor: indigo,
                onTap: onAdjustLevel,
                semanticsLabel: context.tr(
                  'hatching.adjust_focus_semantics',
                  fallback: 'Day-1 focus $tierLabel. Tap to adjust.',
                  args: [tierLabel],
                ),
                valueChild: Text(
                  tierLabel,
                  softWrap: true,
                  style: textTheme.titleMedium?.copyWith(color: tokens.textPrimary, fontWeight: FontWeight.w900),
                ),
              );
              final bonusCell = HatchingKpiCell(
                eyebrow: context.tr('hatching.starter_bonus_label', fallback: 'Starter Bonus'),
                valueChild: Row(
                  children: [
                    const VowlCoinIcon(size: 18),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '+$starterCoins',
                        softWrap: true,
                        style: textTheme.titleMedium?.copyWith(
                          color: amber,
                          fontWeight: FontWeight.w900,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              );

              if (stackPair) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [levelCell, Divider(height: 1, thickness: 1, color: tokens.border), bonusCell],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: levelCell),
                    VerticalDivider(width: 1, thickness: 1, color: tokens.border),
                    Expanded(child: bonusCell),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
