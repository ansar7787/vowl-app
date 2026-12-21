import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';

/// Pure 2027 Clean-White Swiss Bento primary CTA button for pre-home onboarding,
/// welcome setup, hatching, and loss-aversion checkpoint screens.
///
/// Renders solid brand Indigo (`AppColors.indigo600` Light / `indigo500` Dark),
/// flat `14dp` radius, centered text-only typography (zero icons/arrows,
/// zero gradients, zero drop shadows, zero tactile bottom lip).
class OnboardingSwissButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const OnboardingSwissButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fill = context.isDark ? AppColors.indigo500 : AppColors.indigo600;
    final disabled = onTap == null;

    return Semantics(
      button: true,
      enabled: !disabled,
      label: label,
      child: Material(
        color: disabled ? fill.withValues(alpha: 0.45) : fill,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            alignment: Alignment.center,
            child: Text(
              label,
              textAlign: TextAlign.center,
              softWrap: true,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
