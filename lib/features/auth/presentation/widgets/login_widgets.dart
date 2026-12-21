import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/constants/auth_validators.dart';
import 'package:vowl/features/auth/presentation/bloc/login_cubit.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_bento_primitives.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_decoration.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_email_field.dart';

/// Email input field for `/login`.
class LoginEmailInput extends StatelessWidget {
  final GlobalKey<FormFieldState>? fieldKey;
  final FocusNode? focusNode;
  final VoidCallback? onSubmitted;

  const LoginEmailInput({super.key, this.fieldKey, this.focusNode, this.onSubmitted});

  @override
  Widget build(BuildContext context) {
    return AuthEmailField(
      fieldKey: fieldKey,
      focusNode: focusNode,
      onChanged: (email) => context.read<LoginCubit>().emailChanged(email),
      onSubmitted: onSubmitted,
      semanticHint: context.tr('auth.email_field_hint_generic', fallback: 'Email Address'),
      hintText: context.tr('auth.email_hint_short', fallback: 'Enter your email address'),
    );
  }
}

/// Password input field with inline `Forgot?` link & eye toggle.
class LoginPasswordInput extends StatelessWidget {
  final GlobalKey<FormFieldState>? fieldKey;
  final FocusNode? focusNode;
  final VoidCallback? onSubmitted;
  final VoidCallback? onForgotTap;

  const LoginPasswordInput({
    super.key,
    this.fieldKey,
    this.focusNode,
    this.onSubmitted,
    this.onForgotTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;

    return BlocBuilder<LoginCubit, LoginState>(
      buildWhen: (p, c) => p.isPasswordVisible != c.isPasswordVisible,
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('auth.password_field_label', fallback: 'Password'),
              style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700, color: tokens.textSecondary),
            ),
            const SizedBox(height: 6),
            Semantics(
              label: context.tr('auth.password_field_label', fallback: 'Password'),
              hint: context.tr('auth.password_field_hint_generic', fallback: 'Enter your password'),
              textField: true,
              child: TextFormField(
                key: fieldKey,
                focusNode: focusNode,
                onChanged: (password) => context.read<LoginCubit>().passwordChanged(password),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return context.tr('auth.validation_password_required', fallback: 'Password is required');
                  }
                  if (value.length < AuthValidators.minPasswordLength) {
                    return context.tr(
                      'auth.validation_password_too_short',
                      fallback: 'Password must be at least 6 characters',
                    );
                  }
                  return null;
                },
                onFieldSubmitted: (_) => onSubmitted?.call(),
                obscureText: !state.isPasswordVisible,
                textInputAction: TextInputAction.done,
                keyboardType: TextInputType.visiblePassword,
                inputFormatters: [
                  FilteringTextInputFormatter.deny(RegExp(r'\s')),
                  FilteringTextInputFormatter.deny(AuthValidators.emojiRegex),
                ],
                autofillHints: const [AutofillHints.password],
                autocorrect: false,
                enableSuggestions: false,
                maxLength: 128,
                scrollPadding: const EdgeInsets.only(bottom: 24),
                buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                style: textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
                decoration: buildAuthDecoration(
                  context: context,
                  contrastColor: tokens.textPrimary,
                  hint: context.tr('auth.password_hint_text', fallback: 'Enter your password'),
                  prefixIcon: Icons.lock_outlined,
                  suffixIcon: Semantics(
                    label: state.isPasswordVisible
                        ? context.tr('auth.hide_password', fallback: 'Hide password')
                        : context.tr('auth.show_password', fallback: 'Show password'),
                    button: true,
                    child: IconButton(
                      icon: Icon(
                        state.isPasswordVisible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        color: tokens.textTertiary,
                      ),
                      onPressed: () => context.read<LoginCubit>().togglePasswordVisibility(),
                    ),
                  ),
                ),
              ),
            ),
            if (onForgotTap != null) ...[
              const SizedBox(height: 4),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: InkWell(
                  onTap: onForgotTap,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                    child: Text(
                      context.tr('auth.forgot_password_short', fallback: 'Forgot password?'),
                      style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700, color: indigo),
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Inline-spinner Indigo credential submit button for `/login`.
class LoginButton extends StatelessWidget {
  final VoidCallback onPressed;

  const LoginButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LoginCubit, LoginState>(
      buildWhen: (p, c) => p.isSubmitting != c.isSubmitting,
      builder: (context, state) {
        final label = context.tr('auth.login', fallback: 'Log In');
        return Semantics(
          button: true,
          label: label,
          child: AuthPrimaryButton(label: label, isLoading: state.isSubmitting, onPressed: onPressed),
        );
      },
    );
  }
}

/// 1-tap Google OAuth Bento action button shared by `/login` & `/signup`.
class GoogleLoginButton extends StatelessWidget {
  final bool Function()? onValidate;
  final VoidCallback? onValidationError;

  const GoogleLoginButton({super.key, this.onValidate, this.onValidationError});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LoginCubit, LoginState>(
      buildWhen: (p, c) => p.isSubmitting != c.isSubmitting,
      builder: (context, state) {
        final label = context.tr('auth.sign_in_with_google', fallback: 'Continue with Google');
        return Semantics(
          button: true,
          label: label,
          child: AuthHairlineActionButton(
            label: label,
            isGoogle: true,
            isLoading: state.isSubmitting,
            onPressed: () {
              FocusManager.instance.primaryFocus?.unfocus();
              if (onValidate != null && !onValidate!()) {
                onValidationError?.call();
                return;
              }
              context.read<LoginCubit>().logInWithGoogle();
            },
          ),
        );
      },
    );
  }
}
