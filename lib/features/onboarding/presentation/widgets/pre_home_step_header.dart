import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Clean-White Swiss Bento 3-step progress rail shared across the pre-home
/// setup flow: Setup (1) -> Level Check (2) -> Meet Buddy (3).
class PreHomeStepHeader extends StatelessWidget {
  final int currentStep;
  final Widget? trailing;

  const PreHomeStepHeader({
    super.key,
    required this.currentStep,
    this.trailing,
  });

  String _stepLabel(BuildContext context, int step) {
    return switch (step) {
      1 => context.tr('pre_home_steps.step1', fallback: 'Setup'),
      2 => context.tr('pre_home_steps.step2', fallback: 'Level Check'),
      _ => context.tr('pre_home_steps.step3', fallback: 'Meet Buddy'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final safeStep = currentStep.clamp(1, 3);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final inactive = tokens.surfaceVariant;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final label = _stepLabel(context, safeStep);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: indigo.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$safeStep/3',
                      style: textTheme.labelSmall?.copyWith(
                        color: indigo,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  Text(
                    label,
                    softWrap: true,
                    style: textTheme.labelLarge?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ],
          ],
        ),
        const SizedBox(height: 8),
        Semantics(
          label: context.tr(
            'pre_home_steps.semantics',
            fallback: 'Step $safeStep of 3: $label',
            args: ['$safeStep', '3', label],
          ),
          child: Row(
            children: List.generate(3, (index) {
              final stepNumber = index + 1;
              final active = stepNumber <= safeStep;
              return Expanded(
                child: Padding(
                  padding: EdgeInsetsDirectional.only(end: index < 2 ? 6 : 0),
                  child: AnimatedContainer(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    height: 4,
                    decoration: BoxDecoration(
                      color: active ? indigo : inactive,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}
