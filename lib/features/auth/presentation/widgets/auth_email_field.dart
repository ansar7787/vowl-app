import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/constants/auth_validators.dart';
import 'package:vowl/features/auth/presentation/widgets/auth_decoration.dart';

/// Shared Clean-White Swiss Bento email input used across Auth screens.
class AuthEmailField extends StatelessWidget {
  final GlobalKey<FormFieldState>? fieldKey;
  final FocusNode? focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback? onSubmitted;
  final TextInputAction textInputAction;
  final String semanticHint;
  final String hintText;
  final Color? textColor;

  const AuthEmailField({
    super.key,
    this.fieldKey,
    this.focusNode,
    required this.onChanged,
    this.onSubmitted,
    this.textInputAction = TextInputAction.next,
    required this.semanticHint,
    required this.hintText,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final ink = textColor ?? tokens.textPrimary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('auth.email_field_label', fallback: 'Email'),
          style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700, color: tokens.textSecondary),
        ),
        const SizedBox(height: 6),
        Semantics(
          label: context.tr('auth.email_field_label', fallback: 'Email'),
          hint: semanticHint,
          textField: true,
          child: TextFormField(
            key: fieldKey,
            focusNode: focusNode,
            onChanged: onChanged,
            validator: (value) {
              final trimmed = value?.trim() ?? '';
              if (trimmed.isEmpty) {
                return context.tr('auth.validation_email_required', fallback: 'Email is required');
              }
              if (!AuthValidators.emailRegex.hasMatch(trimmed)) {
                return context.tr('auth.validation_email_invalid', fallback: 'Invalid email address');
              }
              return null;
            },
            onFieldSubmitted: (_) => onSubmitted != null ? onSubmitted!() : FocusScope.of(context).nextFocus(),
            textInputAction: textInputAction,
            keyboardType: TextInputType.emailAddress,
            inputFormatters: [
              FilteringTextInputFormatter.deny(RegExp(r'\s')),
              FilteringTextInputFormatter.deny(AuthValidators.emojiRegex),
            ],
            autofillHints: const [AutofillHints.email],
            autocorrect: false,
            enableSuggestions: false,
            scrollPadding: const EdgeInsets.only(bottom: 24),
            style: textTheme.bodyMedium?.copyWith(color: ink),
            decoration: buildAuthDecoration(
              context: context,
              contrastColor: ink,
              hint: hintText,
              prefixIcon: Icons.email_outlined,
            ),
          ),
        ),
      ],
    );
  }
}
