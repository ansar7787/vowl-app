import 'package:vowl/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vowl/core/presentation/widgets/vowl_button_spinner.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:go_router/go_router.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/presentation/bloc/forgot_password_cubit.dart';
import 'package:vowl/features/auth/domain/constants/auth_validators.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_decoration.dart';

// ---------------------------------------------------------------------------
// Email Input
// ---------------------------------------------------------------------------

/// Email input field for the forgot-password flow.
///
/// Uses [ForgotPasswordCubit.emailChanged] to keep cubit state in sync,
/// so [ForgotPasswordCubit.sendPasswordResetEmail] always has the latest
/// value without requiring a [TextEditingController] on the parent.
class ForgotPasswordEmailInput extends StatelessWidget {
  /// Key assigned to the form field.
  final GlobalKey<FormFieldState>? fieldKey;

  /// Focus node managing focus for this input.
  final FocusNode? focusNode;

  /// Contrast color for text and icons.
  final Color contrastColor;

  /// Callback invoked upon keyboard submit action.
  final VoidCallback? onSubmitted;

  /// Creates a [ForgotPasswordEmailInput] widget.
  const ForgotPasswordEmailInput({
    super.key,
    this.fieldKey,
    this.focusNode,
    required this.contrastColor,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.tr('auth.email_field_label', fallback: 'Email'),
      hint: context.tr(
        'auth.email_field_hint_forgot_password',
        fallback: 'Enter your email address',
      ),
      textField: true,
      child: TextFormField(
        key: fieldKey,
        focusNode: focusNode,
        onChanged: (email) =>
            context.read<ForgotPasswordCubit>().emailChanged(email),
        validator: (value) {
          final trimmed = value?.trim() ?? '';
          if (trimmed.isEmpty) {
            return context.tr(
              'auth.validation_email_required',
              fallback: 'Email is required',
            );
          }
          if (!AuthValidators.emailRegex.hasMatch(trimmed)) {
            return context.tr(
              'auth.validation_email_invalid',
              fallback: 'Invalid email address',
            );
          }
          return null;
        },
        onFieldSubmitted: (_) => onSubmitted?.call(),
        textInputAction: TextInputAction.done,
        keyboardType: TextInputType.emailAddress,
        inputFormatters: [
          FilteringTextInputFormatter.deny(RegExp(r'\s')),
          FilteringTextInputFormatter.deny(AuthValidators.emojiRegex),
        ],
        autofillHints: const [AutofillHints.email],
        autocorrect: false,
        enableSuggestions: false,
        scrollPadding: const EdgeInsets.only(bottom: 120),
        style: TextStyle(color: contrastColor),
        decoration: buildAuthDecoration(
          context: context,
          contrastColor: contrastColor,
          hint: context.tr(
            'auth.email_hint_full',
            fallback: 'Enter your email address',
          ),
          prefixIcon: Icons.email_outlined,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Send Reset Link Button
// ---------------------------------------------------------------------------

/// Action button dispatching the password reset email.
class SendResetLinkButton extends StatelessWidget {
  /// Whether the reset request is actively processing.
  final bool isSubmitting;

  /// Callback invoked when button is pressed.
  final VoidCallback onPressed;

  /// Creates a [SendResetLinkButton] widget.
  const SendResetLinkButton({
    super.key,
    required this.isSubmitting,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: context.tr('auth.send_reset_link', fallback: 'Reset Password'),
      child: ElevatedButton(
        onPressed: isSubmitting ? null : onPressed,
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(double.infinity, 56),
        ),
        child: isSubmitting
            ? const VowlButtonSpinner(size: 24, color: Colors.white)
            // maxLines + overflow (not Flexible — this Text is the button's
            // direct child, not inside a Row/Column, and Flexible requires
            // an immediate Flex ancestor or it throws an "Incorrect use of
            // ParentDataWidget" error) guards against a longer translation
            // wrapping to two lines and looking visually broken inside this
            // full-width, fixed-height button at high accessibility text
            // scale.
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  context.tr(
                    'auth.send_reset_link',
                    fallback: 'Reset Password',
                  ),
                  maxLines: 1,
                ),
              ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Footer
// ---------------------------------------------------------------------------

/// Footer row prompting users to log in if they remember credentials.
class RememberPasswordFooter extends StatelessWidget {
  /// Secondary theme color for helper text.
  final Color secondaryColor;

  /// Creates a [RememberPasswordFooter] widget.
  const RememberPasswordFooter({super.key, required this.secondaryColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // FittedBox + scaleDown: a longer translation on a narrow (320px)
        // device will scale the text down proportionally instead of
        // overflowing or truncating.
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              context.tr(
                'auth.remember_password_prompt',
                fallback: 'Remembered your password?',
              ),
              style: TextStyle(
                fontFamily: 'Outfit',
                color: secondaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        TextButton(
          onPressed: () {
            FocusManager.instance.primaryFocus?.unfocus();
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRouter.loginRoute);
            }
          },
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            splashFactory: NoSplash.splashFactory,
            overlayColor: Colors.transparent,
          ),
          child: Text(
            context.tr('auth.login', fallback: 'Log In'),
            style: TextStyle(
              fontFamily: 'Outfit',
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.indigo400
                  : AppColors.indigo500,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}
