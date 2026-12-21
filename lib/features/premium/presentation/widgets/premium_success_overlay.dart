import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Shared Clean Swiss Bento purchase confirmation overlay (`<= 125` lines).
class PremiumSuccessOverlay extends StatelessWidget {
  final VoidCallback onBeginAdventure;
  final String? transactionId;
  final String? title;
  final String? subtitle;
  final String? buttonLabel;

  const PremiumSuccessOverlay({
    super.key,
    required this.onBeginAdventure,
    this.transactionId,
    this.title,
    this.subtitle,
    this.buttonLabel,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final emeraldAccent = context.isDark ? AppColors.emerald400 : AppColors.emerald600;

    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.65),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: VowlBentoCard(
                borderRadius: 16,
                borderColor: emeraldAccent,
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: emeraldAccent,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          LucideIcons.checkCircle2,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      title ??
                          context.tr(
                            'premium.success_title',
                            fallback: 'UPGRADE SUCCESSFUL',
                          ),
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle ??
                          context.tr(
                            'premium.success_subtitle',
                            fallback: 'Your upgrade is complete. All Pro features are now unlocked.',
                          ),
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (transactionId != null && transactionId!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: tokens.bentoCompartment,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: tokens.border),
                        ),
                        child: Text(
                          '${context.tr('premium.ref_id', fallback: 'Ref')}: $transactionId',
                          textAlign: TextAlign.center,
                          softWrap: true,
                          style: textTheme.labelSmall?.copyWith(
                            color: tokens.textSecondary,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    VowlBentoButton(
                      label:
                          buttonLabel ??
                          context.tr('premium.start_questing', fallback: 'Continue Learning'),
                      backgroundColor: emeraldAccent,
                      onTap: onBeginAdventure,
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
