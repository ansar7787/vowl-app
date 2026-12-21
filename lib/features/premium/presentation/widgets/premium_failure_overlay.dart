import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Shared Clean Swiss Bento failure / calming payment-verifying overlay (`<= 140` lines).
class PremiumFailureOverlay extends StatelessWidget {
  final String? errorMessage;
  final VoidCallback onRetry;
  final VoidCallback onCancel;
  final bool isVerifyingNotice;
  final String? transactionId;

  const PremiumFailureOverlay({
    super.key,
    required this.errorMessage,
    required this.onRetry,
    required this.onCancel,
    this.isVerifyingNotice = false,
    this.transactionId,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = isVerifyingNotice
        ? (context.isDark ? AppColors.amber400 : AppColors.amber600)
        : (context.isDark ? const Color(0xFFFB7185) : const Color(0xFFDC2626));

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
                borderColor: accent,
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
                          color: accent,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          isVerifyingNotice ? LucideIcons.clock : LucideIcons.alertCircle,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      isVerifyingNotice
                          ? context.tr('premium.verifying_title', fallback: 'Payment Received')
                          : context.tr('premium.failure_title', fallback: 'Checkout Interrupted'),
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      errorMessage ??
                          context.tr(
                            'premium.error_generic',
                            fallback: 'Payment could not be completed. Please try again.',
                          ),
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (transactionId != null && transactionId!.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: tokens.bentoCompartment,
                          borderRadius: BorderRadius.circular(9),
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
                    if (!isVerifyingNotice) ...[
                      VowlBentoButton(
                        label: context.tr('common.retry', fallback: 'Try Again'),
                        backgroundColor: context.isDark ? AppColors.indigo400 : AppColors.indigo600,
                        onTap: onRetry,
                      ),
                      const SizedBox(height: 8),
                    ],
                    VowlBentoButton(
                      label: isVerifyingNotice
                          ? context.tr('common.got_it', fallback: 'Got It')
                          : context.tr('common.cancel', fallback: 'Close'),
                      backgroundColor: tokens.bentoCompartment,
                      foregroundColor: tokens.textPrimary,
                      borderColor: tokens.border,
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
