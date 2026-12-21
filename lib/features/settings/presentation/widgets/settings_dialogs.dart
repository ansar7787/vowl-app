import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/auth/domain/entities/user_entity.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/profile_bloc.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_account_dialogs.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_confirmation_dialogs.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_dialog_primitives.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_final_delete_dialog.dart';

/// Unified clean-white Swiss Bento dialogs facade for Settings & cross-feature callers.
class SettingsDialogs {
  SettingsDialogs._();

  static void showEditProfile(BuildContext context, UserEntity user) {
    ProfileBloc? profileBloc;
    try {
      profileBloc = context.read<ProfileBloc>();
    } catch (_) {}
    showDialog<void>(
      context: context,
      builder: (_) => profileBloc != null
          ? BlocProvider<ProfileBloc>.value(
              value: profileBloc,
              child: EditProfileDialogContent(user: user),
            )
          : EditProfileDialogContent(user: user),
    );
  }

  static void showLogout(BuildContext context) {
    final authBloc = context.read<AuthBloc>();
    showDialog<void>(
      context: context,
      builder: (ctx) {
        final tokens = ctx.tokens;
        final textTheme = Theme.of(ctx).textTheme;
        return SettingsDialogShell(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(
                child: SettingsDialogIconBadge(icon: Icons.logout_rounded),
              ),
              const SizedBox(height: 14),
              Text(
                ctx.tr('settings_dialogs.logout_title', fallback: 'Sign Out?'),
                softWrap: true,
                textAlign: TextAlign.center,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                ctx.tr(
                  'settings_dialogs.logout_body',
                  fallback:
                      'Your progress is synced to your account. You can sign back in anytime.',
                ),
                softWrap: true,
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  height: 1.4,
                  color: tokens.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: SettingsDialogSecondaryButton(
                      label: ctx.tr('common.cancel', fallback: 'Cancel'),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SettingsDialogPrimaryButton(
                      label: ctx.tr('settings.logout', fallback: 'Sign Out'),
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        authBloc.add(const AuthLogoutRequested());
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  static void showPasswordReset(BuildContext context, String email) {
    final authBloc = context.read<AuthBloc>();
    showDialog<void>(
      context: context,
      builder: (ctx) {
        final tokens = ctx.tokens;
        final textTheme = Theme.of(ctx).textTheme;
        return SettingsDialogShell(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(
                child: SettingsDialogIconBadge(icon: Icons.lock_reset_rounded),
              ),
              const SizedBox(height: 14),
              Text(
                ctx.tr(
                  'settings_dialogs.password_reset_title',
                  fallback: 'Reset Password?',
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
                ctx.tr(
                  'settings_dialogs.password_reset_body',
                  fallback: 'We will send a password reset link to $email.',
                ),
                softWrap: true,
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  height: 1.4,
                  color: tokens.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: SettingsDialogSecondaryButton(
                      label: ctx.tr('common.cancel', fallback: 'Cancel'),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SettingsDialogPrimaryButton(
                      label: ctx.tr(
                        'settings_dialogs.send_reset_link',
                        fallback: 'Send Link',
                      ),
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        authBloc.add(AuthPasswordResetRequested(email));
                        CustomSnackBar.show(
                          context: context,
                          message: context.tr(
                            'settings_dialogs.password_reset_sent',
                            fallback: 'Password reset email sent.',
                          ),
                          type: CustomSnackBarType.info,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  static void showBatteryOptimizationHelp(BuildContext context) {
    presentBatteryOptimizationDialog(context);
  }

  static void showAccountDeleteFlow(BuildContext context) {
    final authBloc = context.read<AuthBloc>();
    showDialog<void>(
      context: context,
      builder: (_) => FinalDeleteDialogContent(authBloc: authBloc),
    );
  }

  static Future<bool?> showDeleteConfirmation(
    BuildContext context, {
    required String title,
    required String description,
    String? confirmLabel,
    String? cancelLabel,
    VoidCallback? onConfirm,
  }) {
    return presentDeleteConfirmationDialog(
      context,
      title: title,
      description: description,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      onConfirm: onConfirm,
    );
  }
}
