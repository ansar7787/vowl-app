import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/pre_auth_onboarding_cache.dart';
import 'package:vowl/features/auth/domain/constants/auth_validators.dart';
import 'package:vowl/features/auth/presentation/bloc/signup_cubit.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_bento_primitives.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_decoration.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_email_field.dart';

/// Full name, email, password, and strength meter widgets for `/signup`.
class SignUpNameInput extends StatelessWidget {
  final GlobalKey<FormFieldState>? fieldKey;
  final FocusNode? focusNode;
  final VoidCallback? onSubmitted;

  const SignUpNameInput({super.key, this.fieldKey, this.focusNode, this.onSubmitted});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('auth.name_field_label', fallback: 'Name'),
          style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700, color: tokens.textSecondary),
        ),
        const SizedBox(height: 6),
        Semantics(
          label: context.tr('auth.name_field_label', fallback: 'Name'),
          hint: context.tr('auth.name_field_hint', fallback: 'Enter your full name'),
          textField: true,
          child: TextFormField(
            key: fieldKey,
            initialValue: PreAuthOnboardingCache.userNicknameCached?.trim(),
            focusNode: focusNode,
            autocorrect: false,
            maxLength: 20,
            maxLengthEnforcement: MaxLengthEnforcement.enforced,
            buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
            onChanged: (name) => context.read<SignUpCubit>().nameChanged(name),
            validator: (value) {
              final trimmed = value?.trim() ?? '';
              if (trimmed.isEmpty) {
                return context.tr('auth.validation_name_required', fallback: 'Name is required');
              }
              if (trimmed.length < AuthValidators.minNameLength) {
                return context.tr('auth.validation_name_too_short', fallback: 'Name is too short');
              }
              return null;
            },
            onFieldSubmitted: (_) => onSubmitted != null ? onSubmitted!() : FocusScope.of(context).nextFocus(),
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            keyboardType: TextInputType.name,
            scrollPadding: const EdgeInsets.only(bottom: 24),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r"[\p{L}\s\-']", unicode: true))],
            autofillHints: const [AutofillHints.name],
            style: textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
            decoration: buildAuthDecoration(
              context: context,
              contrastColor: tokens.textPrimary,
              hint: context.tr('auth.name_hint_text', fallback: 'Enter your full name'),
              prefixIcon: Icons.person_outline,
              suffixIcon: BlocBuilder<SignUpCubit, SignUpState>(
                buildWhen: (p, c) => p.name != c.name,
                builder: (context, state) {
                  final count = state.name.characters.length;
                  final atCap = count >= 20;
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 12),
                    child: Center(
                      widthFactor: 1.0,
                      child: Text(
                        '$count/20',
                        style: textTheme.labelSmall?.copyWith(
                          color: atCap ? tokens.warning : tokens.textTertiary,
                          fontWeight: atCap ? FontWeight.w800 : FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Email input field for `/signup`.
class SignUpEmailInput extends StatelessWidget {
  final GlobalKey<FormFieldState>? fieldKey;
  final FocusNode? focusNode;
  final VoidCallback? onSubmitted;

  const SignUpEmailInput({super.key, this.fieldKey, this.focusNode, this.onSubmitted});

  @override
  Widget build(BuildContext context) {
    return AuthEmailField(
      fieldKey: fieldKey,
      focusNode: focusNode,
      onChanged: (email) => context.read<SignUpCubit>().emailChanged(email),
      onSubmitted: onSubmitted,
      semanticHint: context.tr('auth.email_field_hint_generic', fallback: 'Email Address'),
      hintText: context.tr('auth.email_hint_short', fallback: 'Enter your email address'),
    );
  }
}

/// Password field with eye toggle and 3-segment Swiss Bento strength meter.
class SignUpPasswordInput extends StatelessWidget {
  final GlobalKey<FormFieldState>? fieldKey;
  final FocusNode? focusNode;
  final VoidCallback? onSubmitted;

  const SignUpPasswordInput({super.key, this.fieldKey, this.focusNode, this.onSubmitted});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return BlocBuilder<SignUpCubit, SignUpState>(
      buildWhen: (p, c) => p.password != c.password || p.isPasswordVisible != c.isPasswordVisible,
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
              hint: context.tr('auth.password_field_hint_signup', fallback: 'Create a secure password'),
              textField: true,
              child: TextFormField(
                key: fieldKey,
                focusNode: focusNode,
                onChanged: (password) => context.read<SignUpCubit>().passwordChanged(password),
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
                textInputAction: TextInputAction.done,
                obscureText: !state.isPasswordVisible,
                keyboardType: TextInputType.visiblePassword,
                inputFormatters: [
                  FilteringTextInputFormatter.deny(RegExp(r'\s')),
                  FilteringTextInputFormatter.deny(AuthValidators.emojiRegex),
                ],
                autofillHints: const [AutofillHints.newPassword],
                autocorrect: false,
                enableSuggestions: false,
                maxLength: 128,
                scrollPadding: const EdgeInsets.only(bottom: 24),
                buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                style: textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
                decoration: buildAuthDecoration(
                  context: context,
                  contrastColor: tokens.textPrimary,
                  hint: context.tr('auth.password_create_hint_text', fallback: 'Create a password'),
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
                      onPressed: () => context.read<SignUpCubit>().togglePasswordVisibility(),
                    ),
                  ),
                ),
              ),
            ),
            if (state.password.isNotEmpty) ...[
              const SizedBox(height: 10),
              _PasswordStrengthMeter(password: state.password),
            ],
          ],
        );
      },
    );
  }
}

/// Primary submit CTA for `/signup`.
class SignUpButton extends StatelessWidget {
  final VoidCallback onPressed;

  const SignUpButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SignUpCubit, SignUpState>(
      buildWhen: (p, c) => p.isSubmitting != c.isSubmitting,
      builder: (context, state) {
        final label = context.tr('auth.create_account_cta', fallback: 'Create Account');
        return Semantics(
          button: true,
          label: label,
          child: AuthPrimaryButton(label: label, isLoading: state.isSubmitting, onPressed: onPressed),
        );
      },
    );
  }
}

class _PasswordStrengthMeter extends StatelessWidget {
  final String password;

  const _PasswordStrengthMeter({required this.password});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;

    int activeSegments = 1;
    Color activeColor = tokens.error;
    String label = context.tr('auth.strength_weak', fallback: 'Weak');

    if (password.length >= 10 && RegExp(r'[0-9]').hasMatch(password)) {
      activeSegments = 3;
      activeColor = tokens.success;
      label = context.tr('auth.strength_strong', fallback: 'Strong');
    } else if (password.length >= 8) {
      activeSegments = 2;
      activeColor = indigo;
      label = context.tr('auth.strength_fair', fallback: 'Fair');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr('auth.password_strength', fallback: 'Password Strength'),
                style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600, color: tokens.textSecondary),
              ),
            ),
            Text(label, style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800, color: activeColor)),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (int i = 0; i < 3; i++) ...[
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: i < activeSegments ? activeColor : tokens.borderSubtle,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              if (i < 2) const SizedBox(width: 4),
            ],
          ],
        ),
      ],
    );
  }
}
