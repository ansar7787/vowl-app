import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/email_launcher.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/presentation/bloc/forgot_password_cubit.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_bento_primitives.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_email_field.dart';

/// Framed Clean-White Swiss icon badge for `/forgot-password` Option 3 header.
class ForgotPasswordHeaderBadge extends StatelessWidget {
  const ForgotPasswordHeaderBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: tokens.bentoCompartment,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tokens.border),
      ),
      child: Icon(Icons.lock_reset_rounded, size: 20, color: indigo),
    );
  }
}

/// Email input field for `/forgot-password`.
class ForgotPasswordEmailInput extends StatelessWidget {
  final GlobalKey<FormFieldState>? fieldKey;
  final FocusNode? focusNode;
  final Color contrastColor;
  final VoidCallback? onSubmitted;

  const ForgotPasswordEmailInput({
    super.key,
    this.fieldKey,
    this.focusNode,
    required this.contrastColor,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return AuthEmailField(
      fieldKey: fieldKey,
      focusNode: focusNode,
      onChanged: (email) => context.read<ForgotPasswordCubit>().emailChanged(email),
      onSubmitted: onSubmitted,
      textInputAction: TextInputAction.done,
      semanticHint: context.tr('auth.email_field_hint_forgot_password', fallback: 'Enter your email address'),
      hintText: context.tr('auth.email_hint_full', fallback: 'Enter your email address'),
      textColor: contrastColor,
    );
  }
}

/// Primary button dispatching the password recovery link.
class SendResetLinkButton extends StatelessWidget {
  final bool isSubmitting;
  final VoidCallback onPressed;

  const SendResetLinkButton({super.key, required this.isSubmitting, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final label = context.tr('auth.send_reset_link', fallback: 'Send Reset Link');
    return Semantics(
      button: true,
      label: label,
      child: AuthPrimaryButton(label: label, isLoading: isSubmitting, onPressed: onPressed),
    );
  }
}

/// Reassuring Swiss Bento confirmation view after dispatching a reset link.
class ForgotPasswordSuccessCard extends StatelessWidget {
  final String email;
  final VoidCallback onBackToLogin;

  const ForgotPasswordSuccessCard({
    super.key,
    required this.email,
    required this.onBackToLogin,
  });

  Future<void> _openInbox(BuildContext context) async {
    final ok = await EmailLauncher.openInbox();
    if (!ok && context.mounted) {
      CustomSnackBar.show(
        context: context,
        message: context.tr(
          'auth.cannot_open_email_app',
          fallback: 'Could not open email app. Please check your inbox manually.',
        ),
        type: CustomSnackBarType.info,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
          child: Column(
            children: [
              Center(
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: tokens.successContainer,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: tokens.success.withValues(alpha: 0.35)),
                  ),
                  child: Icon(Icons.mark_email_read_outlined, size: 26, color: tokens.success),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                context.tr('auth.reset_link_sent_title', fallback: 'Check your email'),
                softWrap: true,
                textAlign: TextAlign.center,
                style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
              ),
              const SizedBox(height: 6),
              Text(
                context.tr(
                  'auth.reset_link_sent_desc',
                  fallback: 'We have sent a password reset link to your email address.',
                ),
                softWrap: true,
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary, height: 1.45),
              ),
              if (email.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: tokens.bentoCompartment,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: tokens.border),
                  ),
                  child: Text(
                    email.trim(),
                    softWrap: true,
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700, color: tokens.textPrimary),
                  ),
                ),
              ],
            ],
          ),
        ),
        Divider(height: 1, thickness: 1, color: tokens.border),
        Container(
          color: tokens.bentoCompartment,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthPrimaryButton(
                label: context.tr('auth.open_email_app', fallback: 'Open Email App'),
                onPressed: () => _openInbox(context),
              ),
              const SizedBox(height: 10),
              AuthHairlineActionButton(
                label: context.tr('auth.back_to_login', fallback: 'Back to Log In'),
                onPressed: onBackToLogin,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Calm bottom link back to `/login`.
class RememberPasswordFooter extends StatelessWidget {
  const RememberPasswordFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        Text(
          context.tr('auth.remember_password_prompt', fallback: 'Remembered your password?'),
          softWrap: true,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        TextButton(
          onPressed: () {
            FocusManager.instance.primaryFocus?.unfocus();
            final router = GoRouter.maybeOf(context);
            if (router != null) {
              context.canPop() ? context.pop() : context.go(AppRouter.loginRoute);
            } else {
              Navigator.of(context).maybePop();
            }
          },
          child: Text(
            context.tr('auth.login', fallback: 'Log In'),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(color: indigo, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}
