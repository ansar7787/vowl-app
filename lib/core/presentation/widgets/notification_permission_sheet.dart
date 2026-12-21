import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/presentation/widgets/vowl_micro_loader.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/notification_permission_helper.dart';

/// Clean-White 2027 Swiss Bento 2-step soft-primer sheet shown before the native
/// OS notification prompt, presenting honest scheduled Vowl reminders (`<= 270` lines).
class NotificationPermissionSheet extends StatefulWidget {
  final bool isPermanentlyDenied;

  const NotificationPermissionSheet({super.key, this.isPermanentlyDenied = false});

  static Future<bool> show(BuildContext context, {bool isPermanentlyDenied = false}) async {
    if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().selection();
    final res = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => NotificationPermissionSheet(isPermanentlyDenied: isPermanentlyDenied),
    );
    return res ?? false;
  }

  @override
  State<NotificationPermissionSheet> createState() => _NotificationPermissionSheetState();
}

class _NotificationPermissionSheetState extends State<NotificationPermissionSheet> {
  bool _isRequesting = false;
  late bool _needsDeviceSettings = widget.isPermanentlyDenied;

  Future<void> _onAllowTap() async {
    if (_isRequesting) return;
    setState(() => _isRequesting = true);
    if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().selection();

    if (_needsDeviceSettings) {
      await NotificationPermissionHelper.openDeviceNotificationSettings();
      if (mounted) Navigator.of(context).pop(false);
      return;
    }

    final result = await NotificationPermissionHelper.requestPermission();
    if (!mounted) return;
    if (result.granted) {
      CustomSnackBar.show(
        context: context,
        message: context.tr('notifications.enabled_snackbar', fallback: 'Reminders enabled! Your streak and weekly alerts are active.'),
        type: CustomSnackBarType.success,
      );
      Navigator.of(context).pop(true);
      return;
    }
    if (result.permanentlyDenied) {
      setState(() {
        _isRequesting = false;
        _needsDeviceSettings = true;
      });
      return;
    }
    await NotificationPermissionHelper.recordDismissed();
    if (mounted) Navigator.of(context).pop(false);
  }

  Future<void> _onDismiss() async {
    if (_isRequesting) return;
    if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().light();
    await NotificationPermissionHelper.recordDismissed();
    if (mounted) Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = context.isDark;
    final indigoInk = isDark ? AppColors.indigo400 : AppColors.indigo600;
    final indigoCta = isDark ? AppColors.indigo500 : AppColors.indigo600;
    final amberInk = isDark ? AppColors.amber400 : AppColors.amber600;
    final emeraldInk = isDark ? AppColors.emerald400 : AppColors.emerald600;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;

    final leftCard = _BenefitPairCard(
      icon: Icons.local_fire_department_rounded,
      iconColor: amberInk,
      title: context.tr('notifications.benefit_streak_title', fallback: 'Daily & Streak'),
      subtitle: context.tr('notifications.benefit_streak_sub', fallback: '9 AM word drops & 8:30 PM streak save'),
    );
    final rightCard = _BenefitPairCard(
      icon: Icons.emoji_events_rounded,
      iconColor: emeraldInk,
      title: context.tr('notifications.benefit_prize_title', fallback: 'Weekly League'),
      subtitle: context.tr('notifications.benefit_prize_sub', fallback: 'Sunday 8 PM reset & rank challenges'),
    );

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(top: BorderSide(color: tokens.border, width: 1.0)),
      ),
      padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.paddingOf(context).bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(color: tokens.border, borderRadius: BorderRadius.circular(999)),
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: indigoInk.withValues(alpha: isDark ? 0.16 : 0.10),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: indigoInk.withValues(alpha: isDark ? 0.40 : 0.28)),
                ),
                child: Icon(LucideIcons.bellRing, size: 24, color: indigoInk),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              context.tr('notifications.primer_eyebrow', fallback: 'SMART REMINDERS').toUpperCase(),
              textAlign: TextAlign.center,
              style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: 0.7, color: indigoInk),
            ),
            const SizedBox(height: 6),
            Text(
              _needsDeviceSettings
                  ? context.tr('notifications.primer_blocked_title', fallback: 'Turn On Alerts in Device Settings')
                  : context.tr('notifications.primer_title', fallback: 'Stay Consistent Without Spam'),
              textAlign: TextAlign.center,
              softWrap: true,
              style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.3, color: tokens.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              _needsDeviceSettings
                  ? context.tr('notifications.primer_blocked_subtitle', fallback: 'Notifications are off on your device.\nAllow them in Settings anytime.')
                  : context.tr('notifications.primer_subtitle', fallback: 'Only helpful practice & Sunday League\nalerts — turn off anytime in Settings.'),
              textAlign: TextAlign.center,
              softWrap: true,
              style: textTheme.bodySmall?.copyWith(height: 1.4, color: tokens.textSecondary),
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final stackCards = constraints.maxWidth < 300 || textScale >= 1.35;
                if (stackCards) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [leftCard, const SizedBox(height: 10), rightCard],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: leftCard),
                    const SizedBox(width: 10),
                    Expanded(child: rightCard),
                  ],
                );
              },
            ),
            const SizedBox(height: 18),
            VowlBentoButton(
              label: _needsDeviceSettings
                  ? context.tr('notifications.open_settings_btn', fallback: 'Open Device Settings')
                  : context.tr('notifications.enable_btn', fallback: 'Enable Notifications'),
              backgroundColor: indigoCta,
              foregroundColor: Colors.white,
              loadingChild: _isRequesting ? const VowlMicroLoader(size: 16, color: Colors.white) : null,
              onTap: _isRequesting ? null : _onAllowTap,
            ),
            const SizedBox(height: 8),
            VowlBentoButton(
              label: context.tr('notifications.not_now_btn', fallback: 'Not Now'),
              backgroundColor: tokens.surface,
              foregroundColor: tokens.textPrimary,
              borderColor: tokens.border,
              onTap: _isRequesting ? null : _onDismiss,
            ),
          ],
        ),
      ),
    );
  }
}

class _BenefitPairCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;

  const _BenefitPairCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 118),
      child: VowlBentoCard(
        borderRadius: 14,
        backgroundColor: tokens.bentoCompartment,
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: tokens.border),
              ),
              child: Icon(icon, size: 17, color: iconColor),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              softWrap: true,
              style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              softWrap: true,
              style: textTheme.bodySmall?.copyWith(
                color: tokens.textSecondary,
                height: 1.35,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
