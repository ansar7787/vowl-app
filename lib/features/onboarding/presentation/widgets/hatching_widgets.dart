import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/progressive_egg_widget.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/onboarding/presentation/widgets/onboarding_swiss_cta.dart';

/// Pre-hatch Clean-White Swiss Bento 2-compartment egg showcase shown on `/hatching`.
class HatchingLockedEggCard extends StatelessWidget {
  final VoidCallback onTapEgg;
  final bool isHatching;

  const HatchingLockedEggCard({
    super.key,
    required this.onTapEgg,
    this.isHatching = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emerald = context.isDark
        ? AppColors.emerald400
        : AppColors.emerald600;

    return VowlBentoCard(
      borderRadius: 16,
      padding: EdgeInsets.zero,
      onTap: onTapEgg,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.brandTint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    context.tr(
                      'hatching.mystery_egg_badge',
                      fallback: 'Starter Buddy Inside',
                    ),
                    style: textTheme.labelMedium?.copyWith(
                      color: indigo,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                ProgressiveEggWidget(
                  crackStage: 3,
                  width: 144,
                  isShaking: isHatching,
                  dramaticHatch: true,
                  semanticsLabel: context.tr(
                    'hatching.tap_egg_semantics',
                    fallback: 'Tap egg to meet your buddy',
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  context.tr(
                    'hatching.hatch_ready_title',
                    fallback: 'Ready to hatch!',
                  ),
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: textTheme.titleLarge?.copyWith(
                    fontSize: 20,
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: tokens.border),
          Container(
            color: tokens.bentoCompartment,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle_rounded, size: 17, color: emerald),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    context.tr(
                      'hatching.checks_complete_note',
                      fallback: '3 of 3 checks complete',
                    ),
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: textTheme.labelMedium?.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Vertically balanced Clean-White Swiss Bento body docking hero stage above
/// the primary [HatchingActionDock] CTA.
class HatchingBalancedStage extends StatelessWidget {
  final bool reduceMotion;
  final bool hatched;
  final Widget heroChild;
  final String buttonLabel;
  final String? footerNote;
  final VoidCallback onAction;

  const HatchingBalancedStage({
    super.key,
    required this.reduceMotion,
    required this.hatched,
    required this.heroChild,
    required this.buttonLabel,
    this.footerNote,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: (constraints.maxHeight - 36).clamp(0.0, double.infinity)),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 4),
                    AnimatedSwitcher(
                      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 240),
                      child: KeyedSubtree(
                        key: ValueKey<String>(hatched ? 'hatched_view' : 'locked_egg'),
                        child: heroChild,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: HatchingActionDock(
                        buttonLabel: buttonLabel,
                        footerNote: footerNote,
                        onContinue: onAction,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Bottom-docked primary CTA on `/hatching` (both locked egg and revealed stages).
class HatchingActionDock extends StatelessWidget {
  final String buttonLabel;
  final String? footerNote;
  final VoidCallback onContinue;

  const HatchingActionDock({
    super.key,
    required this.buttonLabel,
    this.footerNote,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OnboardingSwissButton(label: buttonLabel, onTap: onContinue),
        if (footerNote != null) ...[
          const SizedBox(height: 10),
          Text(
            footerNote!,
            textAlign: TextAlign.center,
            softWrap: true,
            style: textTheme.bodySmall?.copyWith(color: tokens.textTertiary),
          ),
        ],
      ],
    );
  }
}
