import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_dialog_primitives.dart';

/// Presents the Android background-battery guidance dialog cleanly.
Future<void> presentBatteryOptimizationDialog(BuildContext context) {
  return showDialog<void>(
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
              child: SettingsDialogIconBadge(icon: Icons.battery_saver_rounded),
            ),
            const SizedBox(height: 14),
            Text(
              ctx.tr(
                'settings_dialogs.battery_optimization_title',
                fallback: 'Reliable Reminders',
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
                'settings_dialogs.battery_optimization_body',
                fallback:
                    'Some Android devices pause background alarms to save battery, which can delay daily streak reminders.\n\nTo deliver alerts on time:\n• Open App Info\n• Set Battery usage to Unrestricted\n• Enable Autostart if available',
              ),
              softWrap: true,
              style: textTheme.bodySmall?.copyWith(
                height: 1.45,
                color: tokens.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: SettingsDialogSecondaryButton(
                    label: ctx.tr('actions.got_it', fallback: 'Got It'),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SettingsDialogPrimaryButton(
                    label: ctx.tr(
                      'settings_dialogs.open_app_settings',
                      fallback: 'App Settings',
                    ),
                    onPressed: () async {
                      Navigator.of(ctx).pop();
                      try {
                        await openAppSettings();
                      } catch (_) {
                        if (context.mounted) {
                          CustomSnackBar.show(
                            context: context,
                            message: context.tr(
                              'settings_dialogs.open_settings_failed',
                              fallback: 'Could not open system settings.',
                            ),
                            type: CustomSnackBarType.error,
                          );
                        }
                      }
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

/// Presents a destructive delete confirmation dialog (`GameDialogHelper` compatible).
Future<bool?> presentDeleteConfirmationDialog(
  BuildContext context, {
  required String title,
  required String description,
  String? confirmLabel,
  String? cancelLabel,
  VoidCallback? onConfirm,
}) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) {
      final tokens = ctx.tokens;
      final textTheme = Theme.of(ctx).textTheme;
      return SettingsDialogShell(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: SettingsDialogIconBadge(
                icon: Icons.delete_outline_rounded,
                color: tokens.error,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              softWrap: true,
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description,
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
                    label: cancelLabel ??
                        ctx.tr('common.cancel', fallback: 'Cancel'),
                    onPressed: () => Navigator.of(ctx).pop(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SettingsDialogPrimaryButton(
                    label: confirmLabel ??
                        ctx.tr('common.delete', fallback: 'Delete'),
                    backgroundColor: tokens.error,
                    onPressed: () {
                      Navigator.of(ctx).pop(true);
                      onConfirm?.call();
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
