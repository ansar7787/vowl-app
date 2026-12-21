import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vowl/features/settings/presentation/widgets/tts_voice_sheet_body.dart';
import 'package:vowl/features/settings/presentation/widgets/tts_voice_sheet_extras.dart';

/// Clean-White Swiss Bento voice & Pro studio picker modal (`<= 225` lines).
class TtsVoiceSelectionBottomSheet extends StatefulWidget {
  final TtsVoicePreset initialPreset;
  final bool? isPremium;
  final bool showUpgradePaywall;

  const TtsVoiceSelectionBottomSheet({
    super.key,
    required this.initialPreset,
    this.isPremium,
    this.showUpgradePaywall = true,
  });

  static Future<TtsVoicePreset?> show(
    BuildContext context, {
    required TtsVoicePreset currentPreset,
    bool? isPremium,
    bool showUpgradePaywall = true,
  }) async {
    final result = await showModalBottomSheet<TtsVoicePreset>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TtsVoiceSelectionBottomSheet(
        initialPreset: currentPreset,
        isPremium: isPremium,
        showUpgradePaywall: showUpgradePaywall,
      ),
    );
    return result ?? await TtsVoiceHelper.getSavedPreset();
  }

  @override
  State<TtsVoiceSelectionBottomSheet> createState() => _TtsVoiceSelectionBottomSheetState();
}

class _TtsVoiceSelectionBottomSheetState extends State<TtsVoiceSelectionBottomSheet> {
  late TtsVoicePreset _selectedPreset;
  double _speedMultiplier = TtsVoiceHelper.defaultSpeedMultiplier;
  bool _slowPracticeMode = false;
  String? _currentlyPlayingId;
  StreamSubscription<AuthState>? _authSubscription;

  bool get _isPremium {
    try {
      if (di.sl.isRegistered<AuthBloc>()) {
        final blocUser = di.sl<AuthBloc>().state.user;
        if (blocUser != null) return blocUser.isPremium;
      }
    } catch (_) {}
    return widget.isPremium ?? false;
  }

  @override
  void initState() {
    super.initState();
    _selectedPreset = (widget.initialPreset.isPremium && !_isPremium) ? TtsVoicePreset.clearGuide : widget.initialPreset;
    TtsVoiceHelper.syncPremiumStatusHint(widget.isPremium);
    _loadVoiceStudioState();
    try {
      if (di.sl.isRegistered<AuthBloc>()) {
        _authSubscription = di.sl<AuthBloc>().stream.listen((_) {
          if (mounted) _loadVoiceStudioState();
        });
      }
    } catch (_) {}
  }

  @override
  void didUpdateWidget(covariant TtsVoiceSelectionBottomSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isPremium != widget.isPremium) {
      TtsVoiceHelper.syncPremiumStatusHint(widget.isPremium);
      _loadVoiceStudioState();
    }
  }

  Future<void> _loadVoiceStudioState() async {
    await TtsVoiceHelper.loadVoiceStudioSettings();
    final isPrem = _isPremium;
    final savedSpeed = await TtsVoiceHelper.getSavedSpeedMultiplier(isPremium: isPrem);
    final savedSlow = await TtsVoiceHelper.isSlowPracticeMode(isPremium: isPrem);
    if (!mounted) return;
    setState(() {
      _speedMultiplier = savedSpeed;
      _slowPracticeMode = savedSlow;
    });
  }

  @override
  void dispose() {
    TtsVoiceHelper.syncPremiumStatusHint(null);
    _authSubscription?.cancel();
    try {
      if (di.sl.isRegistered<TtsService>()) unawaited(di.sl<TtsService>().stop());
    } catch (_) {}
    super.dispose();
  }

  void _haptic(bool light) {
    try {
      if (!di.sl.isRegistered<HapticService>()) return;
      light ? di.sl<HapticService>().light() : di.sl<HapticService>().selection();
    } catch (_) {}
  }

  Future<void> _stopTts({bool reload = false}) async {
    try {
      if (di.sl.isRegistered<TtsService>()) {
        await di.sl<TtsService>().stop();
        if (reload) await di.sl<TtsService>().reloadVoice();
      }
    } catch (_) {}
  }

  Future<void> _playPreview(TtsVoicePreset preset) async {
    _haptic(true);
    if (_currentlyPlayingId == preset.id) {
      await _stopTts();
      if (mounted) setState(() => _currentlyPlayingId = null);
      return;
    }
    setState(() => _currentlyPlayingId = preset.id);
    final targetId = preset.id;
    void clearIfTarget([_]) {
      if (mounted && _currentlyPlayingId == targetId) setState(() => _currentlyPlayingId = null);
    }

    try {
      if (di.sl.isRegistered<TtsService>()) {
        await di.sl<TtsService>().previewPreset(preset, onDone: clearIfTarget, onError: clearIfTarget);
      }
    } catch (_) {
      clearIfTarget();
    }
  }

  Future<void> _openProGate({TtsVoicePreset? applyOnUpgrade}) async {
    _haptic(false);
    await _stopTts();
    if (mounted) setState(() => _currentlyPlayingId = null);
    if (!mounted) return;
    if (!widget.showUpgradePaywall) return showTtsProInfoDialog(context);
    await context.push(AppRouter.premiumRoute);
    if (mounted) {
      await _loadVoiceStudioState();
      if (applyOnUpgrade != null && _isPremium) await _applyPreset(applyOnUpgrade);
    }
  }

  double _snapSpeed(double m) =>
      (m.clamp(TtsVoiceHelper.minSpeedMultiplier, TtsVoiceHelper.maxSpeedMultiplier) * 20).round() / 20.0;

  Future<void> _toggleSlowPracticeMode(bool enabled) async {
    if (!_isPremium) return _openProGate();
    _haptic(false);
    setState(() {
      _slowPracticeMode = enabled;
      _currentlyPlayingId = null;
    });
    await TtsVoiceHelper.saveSlowPracticeMode(enabled);
    await _stopTts(reload: true);
  }

  void _onSpeedSliderChanged(double multiplier) {
    if (!_isPremium) return;
    final snapped = _snapSpeed(multiplier);
    if (snapped == _speedMultiplier && !_slowPracticeMode) return;
    _haptic(false);
    setState(() {
      _speedMultiplier = snapped;
      _slowPracticeMode = false;
    });
  }

  Future<void> _updateSpeechSpeed(double multiplier) async {
    if (!_isPremium) return _openProGate();
    final clamped = _snapSpeed(multiplier);
    setState(() {
      _speedMultiplier = clamped;
      _slowPracticeMode = false;
      _currentlyPlayingId = null;
    });
    await TtsVoiceHelper.saveSlowPracticeMode(false);
    await TtsVoiceHelper.saveSpeedMultiplier(clamped);
    await _stopTts(reload: true);
  }

  Future<void> _applyPreset(TtsVoicePreset preset) async {
    if (preset.isPremium && !_isPremium) return _openProGate(applyOnUpgrade: preset);
    if (_selectedPreset == preset) return;
    _haptic(false);
    await _stopTts();
    setState(() {
      _selectedPreset = preset;
      _currentlyPlayingId = null;
    });
    await TtsVoiceHelper.savePreset(preset);
    await _stopTts(reload: true);
  }

  void _closeSheet() {
    _haptic(true);
    _stopTts();
    Navigator.of(context).pop((_selectedPreset.isPremium && !_isPremium) ? TtsVoicePreset.clearGuide : _selectedPreset);
  }

  Future<void> _openTtsStore() async {
    _haptic(false);
    final marketUri = Uri.parse('market://details?id=com.google.android.tts');
    final webUri = Uri.parse('https://play.google.com/store/apps/details?id=com.google.android.tts');
    try {
      await launchUrl(await canLaunchUrl(marketUri) ? marketUri : webUri, mode: LaunchMode.externalApplication);
    } catch (_) {
      try {
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      } catch (_) {}
    }
  }

  Future<void> _recheckEngine() async {
    _haptic(false);
    TtsVoiceHelper.invalidateVoiceCache();
    if (di.sl.isRegistered<TtsService>()) {
      await di.sl<TtsService>().reloadVoice();
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final noEngine = di.sl.isRegistered<TtsService>() && di.sl<TtsService>().engineStatus == TtsEngineStatus.noEngine;
    return TtsVoiceSheetBody(
      selectedPreset: _selectedPreset,
      currentlyPlayingId: _currentlyPlayingId,
      isUserPremium: _isPremium,
      slowPracticeMode: _slowPracticeMode,
      speedMultiplier: _speedMultiplier,
      noEngineAvailable: noEngine,
      onClose: _closeSheet,
      onInstallTts: _openTtsStore,
      onRecheckTts: _recheckEngine,
      onSelectPreset: _applyPreset,
      onPreviewPreset: _playPreview,
      onUpgradeTap: _openProGate,
      onSlowPracticeChanged: _toggleSlowPracticeMode,
      onSpeedSliderChanged: _onSpeedSliderChanged,
      onSpeedCommit: _updateSpeechSpeed,
    );
  }
}
