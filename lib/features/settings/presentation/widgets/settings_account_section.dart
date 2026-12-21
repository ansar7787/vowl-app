import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_actions_helper.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_dialogs.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_widgets.dart';

/// Notifications, storage, support, legal, and gated Danger Zone sections (`<= 235` lines).
class SettingsAccountSection extends StatelessWidget {
  final bool isAuthenticated;
  final String userEmail;
  final bool notificationsEnabled;
  final String? notificationsSubtitle;
  final bool analyticsEnabled;
  final double cacheSizeMB;
  final String appVersion;
  final ValueChanged<bool> onNotificationsChanged;
  final ValueChanged<bool> onAnalyticsChanged;
  final VoidCallback onClearCache;
  final VoidCallback onCheckUpdates;

  const SettingsAccountSection({
    super.key,
    required this.isAuthenticated,
    required this.userEmail,
    required this.notificationsEnabled,
    this.notificationsSubtitle,
    required this.analyticsEnabled,
    required this.cacheSizeMB,
    required this.appVersion,
    required this.onNotificationsChanged,
    required this.onAnalyticsChanged,
    required this.onClearCache,
    required this.onCheckUpdates,
  });

  @override
  Widget build(BuildContext context) {
    final cacheLabel = '${cacheSizeMB.toStringAsFixed(1)} MB';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSectionTitle(
          title: context.tr(
            'settings.notifications_privacy',
            fallback: 'Notifications & Privacy',
          ),
        ),
        SettingsGroup(
          children: [
            SettingsSwitchTile(
              icon: Icons.notifications_none_rounded,
              title: context.tr(
                'settings.push_notifications',
                fallback: 'Push Notifications',
              ),
              subtitle: notificationsSubtitle,
              value: notificationsEnabled,
              onChanged: onNotificationsChanged,
            ),
            if (Platform.isAndroid)
              SettingsTile(
                icon: Icons.battery_saver_rounded,
                title: context.tr(
                  'settings.battery_optimization',
                  fallback: 'Background Delivery & Battery',
                ),
                subtitle: context.tr(
                  'settings.battery_optimization_subtitle',
                  fallback: 'Keep streak reminders reliable in background',
                ),
                onTap: () => SettingsDialogs.showBatteryOptimizationHelp(context),
              ),
            SettingsSwitchTile(
              icon: Icons.analytics_outlined,
              title: context.tr('settings.analytics', fallback: 'Analytics'),
              subtitle: context.tr(
                'settings.analytics_subtitle',
                fallback: 'Share anonymous diagnostics to improve Vowl',
              ),
              value: analyticsEnabled,
              onChanged: onAnalyticsChanged,
            ),
          ],
        ),
        const SizedBox(height: 18),
        SettingsSectionTitle(
          title: context.tr(
            'settings.storage_updates',
            fallback: 'Storage & Updates',
          ),
        ),
        SettingsGroup(
          children: [
            SettingsTile(
              icon: Icons.cleaning_services_outlined,
              title: context.tr(
                'settings.clear_cache',
                fallback: 'Clear App Cache',
              ),
              subtitle: context.tr(
                'settings.clear_cache_subtitle',
                fallback: '$cacheLabel temporary files',
              ),
              trailingText: cacheLabel,
              onTap: onClearCache,
            ),
            SettingsTile(
              icon: Icons.system_update_outlined,
              title: context.tr(
                'settings.check_updates',
                fallback: 'Check for Updates',
              ),
              trailingText: 'v$appVersion',
              onTap: onCheckUpdates,
            ),
          ],
        ),
        if (isAuthenticated) ...[
          const SizedBox(height: 18),
          SettingsSectionTitle(
            title: context.tr('settings.account_security', fallback: 'Account'),
          ),
          SettingsGroup(
            children: [
              SettingsTile(
                icon: Icons.lock_outline_rounded,
                title: context.tr(
                  'settings.security_password',
                  fallback: 'Security & Password',
                ),
                subtitle: userEmail.isNotEmpty ? userEmail : null,
                onTap: () {
                  if (userEmail.isNotEmpty) {
                    SettingsDialogs.showPasswordReset(context, userEmail);
                  }
                },
              ),
            ],
          ),
        ],
        const SizedBox(height: 18),
        SettingsSectionTitle(
          title: context.tr(
            'settings.support_legal',
            fallback: 'Support & Legal',
          ),
        ),
        SettingsGroup(
          children: [
            SettingsTile(
              icon: Icons.help_outline_rounded,
              title: context.tr('settings.help_center', fallback: 'Help Center'),
              onTap: () => SettingsActionsHelper.openSupportEmail(
                context,
                appVersion: appVersion,
              ),
            ),
            SettingsTile(
              icon: Icons.star_outline_rounded,
              title: context.tr('settings.rate_vowl', fallback: 'Rate Vowl'),
              onTap: () => SettingsActionsHelper.openRateStore(context),
            ),
            SettingsTile(
              icon: Icons.description_outlined,
              title: context.tr(
                'settings.terms_of_service',
                fallback: 'Terms of Service',
              ),
              onTap: () =>
                  SettingsActionsHelper.openLegalUrl(context, isTerms: true),
            ),
            SettingsTile(
              icon: Icons.privacy_tip_outlined,
              title: context.tr(
                'settings.privacy_policy',
                fallback: 'Privacy Policy',
              ),
              onTap: () =>
                  SettingsActionsHelper.openLegalUrl(context, isTerms: false),
            ),
            SettingsTile(
              icon: Icons.info_outline_rounded,
              title: context.tr('settings.about', fallback: 'About'),
              trailingText: 'v$appVersion',
              onTap: () => context.push('/about'),
            ),
          ],
        ),
        if (isAuthenticated) ...[
          const SizedBox(height: 18),
          SettingsSectionTitle(
            title: context.tr('settings.danger_zone', fallback: 'Danger Zone'),
            isDestructive: true,
          ),
          SettingsGroup(
            children: [
              SettingsTile(
                icon: Icons.delete_outline_rounded,
                title: context.tr(
                  'settings.delete_account',
                  fallback: 'Delete Account',
                ),
                subtitle: context.tr(
                  'settings.delete_account_subtitle',
                  fallback: 'Permanently erase account and learning progress',
                ),
                isDestructive: true,
                onTap: () => SettingsDialogs.showAccountDeleteFlow(context),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
