import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vowl/core/presentation/widgets/notification_permission_sheet.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/custom_snack_bar.dart';
import 'package:vowl/core/utils/feature_badge_service.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/notification_permission_helper.dart';
import 'package:vowl/core/utils/notification_service.dart';
import 'package:vowl/core/utils/sound_service.dart';
import 'package:vowl/core/utils/translation_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/auth/presentation/bloc/profile_bloc.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_account_section.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_actions_helper.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_dialogs.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_pinned_header.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_sections.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_theme_matrix.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_widgets.dart';
import 'package:vowl/features/settings/presentation/widgets/tts_voice_selection_bottom_sheet.dart';

/// Clean-White Swiss Bento Settings hub (`/settings`, `<= 235` lines).
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _appVersion = '1.0.0';
  bool _notificationsEnabled = true;
  bool _notifOsBlocked = false;
  AppLifecycleListener? _lifecycleListener;
  bool _soundEnabled = true;
  bool _gameSoundsEnabled = true;
  bool _hapticsEnabled = true;
  bool _reduceGestures = false;
  late bool _lowAnimationMode = VowlMotion.lowAnimationModeOverride.value;
  bool _analyticsEnabled = true;
  double _cacheSizeMB = 0.0;
  TtsVoicePreset _ttsPreset = TtsVoicePreset.clearGuide;
  bool _isPreviewPlaying = false;
  String? _translationLangName;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(onResume: _syncOsNotificationState);
    _syncOsNotificationState();
    _hydrateState();
  }

  @override
  void dispose() {
    _lifecycleListener?.dispose();
    try { if (di.sl.isRegistered<TtsService>()) unawaited(di.sl<TtsService>().stop()); } catch (_) {}
    super.dispose();
  }

  Future<void> _syncOsNotificationState() async {
    final osStatus = await NotificationPermissionHelper.checkOsStatus();
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getBool('notifications_enabled') ?? true;
    if (!mounted) return;
    setState(() {
      _notifOsBlocked = osStatus == NotificationOsStatus.permanentlyDenied;
      _notificationsEnabled = osStatus == NotificationOsStatus.granted ? stored : false;
    });
  }

  Future<void> _hydrateState() async {
    final snapshot = await SettingsActionsHelper.loadInitialState();
    final osStatus = await NotificationPermissionHelper.checkOsStatus();
    final transName = await _readTranslationLangName();
    if (!mounted) return;
    setState(() {
      _appVersion = snapshot.appVersion;
      _notificationsEnabled = snapshot.notificationsEnabled;
      _notifOsBlocked = osStatus == NotificationOsStatus.permanentlyDenied;
      _soundEnabled = snapshot.soundEnabled;
      _gameSoundsEnabled = snapshot.gameSoundsEnabled;
      _hapticsEnabled = snapshot.hapticsEnabled;
      _reduceGestures = snapshot.reduceGestures;
      _lowAnimationMode = snapshot.lowAnimationMode;
      _analyticsEnabled = snapshot.analyticsEnabled;
      _ttsPreset = snapshot.ttsPreset;
      _cacheSizeMB = snapshot.cacheSizeMB;
      _translationLangName = transName;
    });
  }

  Future<String?> _readTranslationLangName() async {
    try {
      final svc = di.sl.isRegistered<TranslationService>() ? di.sl<TranslationService>() : TranslationService();
      return await svc.getConfiguredLanguageName();
    } catch (_) { return null; }
  }

  Future<void> _setPref(String key, bool value, void Function() updateState, [Future<void> Function()? sideEffect]) async {
    setState(updateState);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
    if (sideEffect != null) await sideEffect();
  }

  Future<void> _toggleNotifications(bool value) async {
    if (value) {
      final result = await NotificationPermissionHelper.requestPermission();
      if (!mounted) return;
      if (!result.granted) {
        setState(() {
          _notificationsEnabled = false;
          _notifOsBlocked = result.permanentlyDenied;
        });
        if (result.permanentlyDenied) {
          await NotificationPermissionSheet.show(context, isPermanentlyDenied: true);
        }
        return;
      }
      _notifOsBlocked = false;
    }
    if (!mounted) return;
    await _setPref('notifications_enabled', value, () => _notificationsEnabled = value, () async {
      if (di.sl.isRegistered<NotificationService>()) {
        await di.sl<NotificationService>().onNotificationPreferenceChanged(value);
      }
    });
  }

  Future<void> _toggleVoicePreview() async {
    if (!di.sl.isRegistered<TtsService>()) return;
    final tts = di.sl<TtsService>();
    if (_isPreviewPlaying) {
      await tts.stop();
      if (mounted) setState(() => _isPreviewPlaying = false);
      return;
    }
    setState(() => _isPreviewPlaying = true);
    void clear([_]) { if (mounted) setState(() => _isPreviewPlaying = false); }

    await tts.previewPreset(_ttsPreset, onDone: clear, onError: clear);
  }

  Future<void> _openVoicePicker() async {
    final isPrem = context.read<AuthBloc>().state.user?.isPremium ?? false;
    final picked = await TtsVoiceSelectionBottomSheet.show(context, currentPreset: _ttsPreset, isPremium: isPrem);
    await FeatureBadgeService.markSeen(FeatureBadgeService.voicePreset);
    if (mounted) setState(() => _ttsPreset = picked ?? _ttsPreset);
  }

  void _onAuthMessage(BuildContext context, AuthState authState) {
    final msg = authState.message;
    if (msg == null || msg.isEmpty) return;
    final lower = msg.toLowerCase();
    final isSuccess = lower.contains('sent') || lower.contains('deleted_success');
    CustomSnackBar.show(
      context: context,
      message: msg == 'settings_dialogs.account_deleted_success' ? context.tr(msg, fallback: 'Account deleted successfully.') : msg,
      type: isSuccess ? CustomSnackBarType.success : CustomSnackBarType.error,
    );
    context.read<AuthBloc>().add(const AuthClearMessage());
  }

  void _onProfileMessage(BuildContext context, ProfileState profileState) {
    final msg = profileState.message;
    if (msg == null || msg.isEmpty) return;
    final lower = msg.toLowerCase();
    final isSuccess = lower.contains('updated') || lower.contains('success');
    final display = switch (msg) {
      'profile.display_name_updated' => context.tr(msg, fallback: 'Display name updated.'),
      'profile.photo_updated' => context.tr(msg, fallback: 'Profile photo updated.'),
      _ => msg,
    };
    CustomSnackBar.show(context: context, message: display, type: isSuccess ? CustomSnackBarType.success : CustomSnackBarType.error);
    context.read<ProfileBloc>().add(const ProfileClearMessage());
  }

  void _navigateBack(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      context.canPop() ? context.pop() : context.go(AppRouter.profileRoute);
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final user = authState.user;

    return MultiBlocListener(
      listeners: [
        BlocListener<AuthBloc, AuthState>(listenWhen: (p, c) => c.message != null && c.message != p.message, listener: _onAuthMessage),
        BlocListener<ProfileBloc, ProfileState>(listenWhen: (p, c) => c.message != null && c.message != p.message, listener: _onProfileMessage),
      ],
      child: SettingsLoadingBarrier(
        isLoading: authState.status == AuthStatus.loggingOut,
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: Column(
            children: [
              SettingsPinnedHeaderBar(
                title: context.tr('settings.title', fallback: 'Settings'),
                onBack: () => _navigateBack(context),
                trailing: SettingsHeaderActionButton(
                  icon: Icons.info_outline_rounded,
                  tooltip: context.tr('settings.about', fallback: 'About'),
                  onTap: () => GoRouter.maybeOf(context)?.push('/about'),
                ),
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                      padding: EdgeInsets.fromLTRB(16, 14, 16, MediaQuery.paddingOf(context).bottom + 32),
                      children: [
                        if (user != null) ...[SettingsAccountSummaryCard(user: user), const SizedBox(height: 18)],
                        SettingsSectionTitle(title: context.tr('settings.appearance', fallback: 'Appearance')),
                        const SettingsThemeMatrix(),
                        const SizedBox(height: 18),
                        SettingsPreferencesSection(
                          soundEnabled: _soundEnabled,
                          gameSoundsEnabled: _gameSoundsEnabled,
                          hapticsEnabled: _hapticsEnabled,
                          reduceGestures: _reduceGestures,
                          lowAnimationMode: _lowAnimationMode,
                          ttsPreset: _ttsPreset,
                          isPreviewPlaying: _isPreviewPlaying,
                          translationLanguageName: _translationLangName,
                          onSoundChanged: (v) => _setPref('sound_enabled', v, () => _soundEnabled = v, () async {
                            if (di.sl.isRegistered<SoundService>()) di.sl<SoundService>().setMuted(!v);
                          }),
                          onGameSoundsChanged: (v) => _setPref('game_sounds_enabled', v, () => _gameSoundsEnabled = v, () async {
                            if (di.sl.isRegistered<SoundService>()) di.sl<SoundService>().setGameSoundsEnabled(v);
                          }),
                          onHapticsChanged: (v) => _setPref('haptics_enabled', v, () => _hapticsEnabled = v, () async {
                            if (di.sl.isRegistered<HapticService>()) di.sl<HapticService>().isHapticsEnabled = v;
                          }),
                          onReduceGesturesChanged: (v) => _setPref('reduce_complex_gestures', v, () => _reduceGestures = v),
                          onLowAnimationChanged: (v) {
                            VowlMotion.lowAnimationModeOverride.value = v;
                            _setPref('low_animation_mode', v, () => _lowAnimationMode = v);
                          },
                          onToggleVoicePreview: _toggleVoicePreview,
                          onOpenVoicePicker: _openVoicePicker,
                          onTranslationUpdated: () async {
                            final name = await _readTranslationLangName();
                            if (mounted) setState(() => _translationLangName = name);
                          },
                        ),
                        const SizedBox(height: 18),
                        SettingsAccountSection(
                          isAuthenticated: user != null,
                          userEmail: user?.email ?? '',
                          notificationsEnabled: _notificationsEnabled,
                          notificationsSubtitle: !_notificationsEnabled && _notifOsBlocked
                              ? context.tr('settings.notifications_blocked_subtitle', fallback: 'Blocked in device settings — tap to open')
                              : null,
                          analyticsEnabled: _analyticsEnabled,
                          cacheSizeMB: _cacheSizeMB,
                          appVersion: _appVersion,
                          onNotificationsChanged: _toggleNotifications,
                          onAnalyticsChanged: (v) => _setPref('analytics_enabled', v, () => _analyticsEnabled = v, () async {
                            try { await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(v); } catch (_) {}
                          }),
                          onClearCache: () async {
                            final left = await SettingsActionsHelper.clearAllCaches(context);
                            if (mounted) setState(() => _cacheSizeMB = left);
                          },
                          onCheckUpdates: () => SettingsActionsHelper.checkForUpdates(context),
                        ),
                        if (user != null) ...[const SizedBox(height: 20), SettingsSignOutBar(onTap: () => SettingsDialogs.showLogout(context))],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
