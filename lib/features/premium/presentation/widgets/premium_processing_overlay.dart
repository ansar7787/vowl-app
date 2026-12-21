import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_button_spinner.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Shared Clean Swiss Bento checkout processing modal overlay (`<= 75` lines).
class PremiumProcessingOverlay extends StatelessWidget {
  final VoidCallback onCancel;
  final String? subtitle;

  const PremiumProcessingOverlay({
    super.key,
    required this.onCancel,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigoAccent = context.isDark ? AppColors.indigo400 : AppColors.indigo600;

    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.62),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: VowlBentoCard(
                borderRadius: 16,
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    VowlButtonSpinner(color: indigoAccent, size: 32),
                    const SizedBox(height: 16),
                    Text(
                      context.tr(
                        'premium.processing_title',
                        fallback: 'Securing Checkout...',
                      ),
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle ??
                          context.tr(
                            'premium.processing_subtitle',
                            fallback: 'Verifying with payment provider. Do not close this screen.',
                          ),
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    VowlBentoButton(
                      label: context.tr('common.cancel', fallback: 'Cancel'),
                      backgroundColor: tokens.bentoCompartment,
                      foregroundColor: tokens.textSecondary,
                      borderColor: tokens.border,
                      minHeight: 44,
                      onTap: onCancel,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
