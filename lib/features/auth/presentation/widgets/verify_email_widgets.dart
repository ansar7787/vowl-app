import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_bento_primitives.dart';

/// Delivery lifecycle state for email verification feedback.
enum EmailDeliveryStatus { idle, sending, sent, failed }

/// Framed Clean-White Swiss Bento icon header for `/verify-email` Option 3 compartment.
class VerifyEmailIconHeader extends StatelessWidget {
  const VerifyEmailIconHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    return Semantics(
      image: true,
      label: context.tr('auth.verify_email_icon_label', fallback: 'Verify Email'),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: tokens.bentoCompartment,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: tokens.border),
        ),
        child: Icon(Icons.mark_email_unread_outlined, size: 20, color: indigo),
      ),
    );
  }
}

/// Clean Swiss recipient email compartment inside `/verify-email`.
class VerifyEmailRecipientHeader extends StatelessWidget {
  final String? email;

  const VerifyEmailRecipientHeader({super.key, this.email});

  @override
  Widget build(BuildContext context) {
    if (email == null || email!.isEmpty) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: indigo.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.email_outlined, size: 15, color: indigo),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              email!,
              softWrap: true,
              style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700, color: indigo),
            ),
          ),
        ],
      ),
    );
  }
}

/// Recessed `tokens.bentoCompartment` delivery status strip inside [VerifyEmailPage].
class VerifyEmailStatusStrip extends StatelessWidget {
  final EmailDeliveryStatus deliveryStatus;

  const VerifyEmailStatusStrip({super.key, required this.deliveryStatus});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;

    final (IconData icon, Color tint, String statusCopy) = switch (deliveryStatus) {
      EmailDeliveryStatus.sending => (
        Icons.schedule_send_outlined,
        indigo,
        context.tr('auth.sending_verification_link', fallback: 'Sending verification link...'),
      ),
      EmailDeliveryStatus.sent => (
        Icons.check_circle_outline_rounded,
        tokens.success,
        context.tr('auth.verification_link_sent_badge', fallback: 'Verification link sent! Check inbox or spam.'),
      ),
      EmailDeliveryStatus.failed => (
        Icons.error_outline_rounded,
        tokens.warning,
        context.tr('auth.verification_send_failed_badge', fallback: "Couldn't send automatically. Tap Resend below."),
      ),
      EmailDeliveryStatus.idle => (
        Icons.info_outline_rounded,
        tokens.textSecondary,
        context.tr('auth.check_spam_hint', fallback: "Didn't receive it? Check your spam folder."),
      ),
    };

    return Container(
      color: tokens.bentoCompartment,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 17, color: tint),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              statusCopy,
              softWrap: true,
              style: textTheme.bodySmall?.copyWith(color: tokens.textPrimary, fontWeight: FontWeight.w600, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

/// Primary CTA to open the learner's default inbox.
class OpenEmailAppButton extends StatelessWidget {
  final VoidCallback onPressed;

  const OpenEmailAppButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: context.tr('auth.open_email_app_semantic', fallback: 'Open default email application'),
      child: AuthPrimaryButton(
        label: context.tr('auth.open_email_app', fallback: 'Open Email App'),
        onPressed: onPressed,
      ),
    );
  }
}

/// Secondary hairline CTA triggering an immediate verification check.
class VerifyConfirmationButton extends StatelessWidget {
  final VoidCallback onPressed;

  const VerifyConfirmationButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: context.tr('auth.verified_confirmation_semantic', fallback: 'Check if email has been verified'),
      child: AuthHairlineActionButton(
        icon: Icons.verified_outlined,
        label: context.tr('auth.verified_confirmation', fallback: "I've Verified — Continue"),
        onPressed: onPressed,
      ),
    );
  }
}

/// Responsive 2-up hairline utility pair: `Resend (15s)` / `Resend Email` | `Sign Out`.
class VerifyEmailUtilityRow extends StatelessWidget {
  final bool canResendEmail;
  final int secondsRemaining;
  final VoidCallback onResend;
  final VoidCallback onSignOut;

  const VerifyEmailUtilityRow({
    super.key,
    required this.canResendEmail,
    required this.secondsRemaining,
    required this.onResend,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final resendLabel = canResendEmail
        ? context.tr('auth.resend_email', fallback: 'Resend Email')
        : context.tr(
            'auth.resend_in_short',
            fallback: 'Resend (${secondsRemaining}s)',
            args: ['$secondsRemaining'],
          );

    final resendBtn = Semantics(
      button: true,
      label: canResendEmail
          ? context.tr('auth.resend_verification_email_semantic', fallback: 'Resend verification email')
          : context.tr('auth.resend_cooldown_semantic', fallback: 'Resend available in {0} seconds', args: ['$secondsRemaining']),
      child: AuthHairlineActionButton(
        label: resendLabel,
        onPressed: canResendEmail ? onResend : null,
      ),
    );

    final signOutBtn = Semantics(
      button: true,
      label: context.tr('auth.cancel_and_logout_semantic', fallback: 'Sign Out'),
      child: Material(
        color: tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onSignOut,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            constraints: const BoxConstraints(minHeight: 50),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: tokens.border),
            ),
            alignment: Alignment.center,
            child: Text(
              context.tr('settings.logout', fallback: 'Sign Out'),
              softWrap: true,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 290 || textScale >= 1.6) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [resendBtn, const SizedBox(height: 8), signOutBtn],
          );
        }
        return Row(
          children: [
            Expanded(child: resendBtn),
            const SizedBox(width: 8),
            Expanded(child: signOutBtn),
          ],
        );
      },
    );
  }
}
