import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_dialog_primitives.dart';

/// Final typed-confirmation dialog before permanently deleting an account.
class FinalDeleteDialogContent extends StatefulWidget {
  final AuthBloc authBloc;

  const FinalDeleteDialogContent({super.key, required this.authBloc});

  @override
  State<FinalDeleteDialogContent> createState() =>
      _FinalDeleteDialogContentState();
}

class _FinalDeleteDialogContentState extends State<FinalDeleteDialogContent> {
  final TextEditingController _confirmController = TextEditingController();
  bool _isTypedMatch = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _confirmController.dispose();
    super.dispose();
  }

  void _onAuthStateChanged(BuildContext context, AuthState state) {
    if (!_isSubmitting) return;
    if (state.status == AuthStatus.unauthenticated) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    if (state.message != null && state.message!.isNotEmpty) {
      final msg = state.message!;
      final isSuccess = msg.contains('deleted_success');
      if (mounted) {
        setState(() => _isSubmitting = false);
        CustomSnackBar.show(
          context: context,
          message: msg == 'settings_dialogs.account_deleted_success'
              ? context.tr(
                  msg,
                  fallback: 'Account deleted successfully.',
                )
              : msg,
          type: isSuccess ? CustomSnackBarType.success : CustomSnackBarType.error,
        );
      }
      widget.authBloc.add(const AuthClearMessage());
    }
  }

  void _submitDeletion() {
    if (!_isTypedMatch || _isSubmitting) return;
    setState(() => _isSubmitting = true);
    widget.authBloc.add(const AuthDeleteAccountRequested());
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return BlocListener<AuthBloc, AuthState>(
      bloc: widget.authBloc,
      listener: _onAuthStateChanged,
      child: SettingsDialogShell(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: SettingsDialogIconBadge(
                icon: Icons.warning_amber_rounded,
                color: tokens.error,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              context.tr(
                'settings_dialogs.final_delete_title',
                fallback: 'Delete Account Forever?',
              ),
              softWrap: true,
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              context.tr(
                'settings_dialogs.final_delete_body',
                fallback:
                    'Your XP, streaks, coins, and saved progress will be permanently erased and cannot be recovered.',
              ),
              softWrap: true,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                height: 1.4,
                color: tokens.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              context.tr(
                'settings_dialogs.type_delete_prompt',
                fallback: 'Type DELETE to confirm',
              ),
              style: textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _confirmController,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              onChanged: (value) {
                final matches = value.trim().toUpperCase() == 'DELETE';
                if (matches != _isTypedMatch) {
                  setState(() => _isTypedMatch = matches);
                }
              },
              decoration: InputDecoration(
                hintText: 'DELETE',
                filled: true,
                fillColor: tokens.bentoCompartment,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: tokens.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: tokens.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: tokens.error, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: SettingsDialogSecondaryButton(
                    label: context.tr('common.cancel', fallback: 'Cancel'),
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SettingsDialogPrimaryButton(
                    label: context.tr(
                      'settings.delete_account',
                      fallback: 'Delete Account',
                    ),
                    backgroundColor: tokens.error,
                    isLoading: _isSubmitting,
                    onPressed: _isTypedMatch ? _submitDeletion : null,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
