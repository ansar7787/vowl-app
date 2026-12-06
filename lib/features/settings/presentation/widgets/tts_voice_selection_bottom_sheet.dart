import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/tts_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/features/auth/presentation/bloc/auth_bloc.dart';

/// Modal bottom sheet allowing users to customize speech pronunciation voice style.
/// Designed with responsive layout to prevent overflows across all screen sizes and text scales.
/// All standard regional & style voice presets are free for every learner.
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
      builder: (ctx) => TtsVoiceSelectionBottomSheet(
        initialPreset: currentPreset,
        isPremium: isPremium,
        showUpgradePaywall: showUpgradePaywall,
      ),
    );
    return result ?? await TtsVoiceHelper.getSavedPreset();
  }

  @override
  State<TtsVoiceSelectionBottomSheet> createState() =>
      _TtsVoiceSelectionBottomSheetState();
}

class _TtsVoiceSelectionBottomSheetState
    extends State<TtsVoiceSelectionBottomSheet> {
  late TtsVoicePreset _selectedPreset;
  double _speedMultiplier = TtsVoiceHelper.defaultSpeedMultiplier;
  bool _slowPracticeMode = false;
  String? _currentlyPlayingId;
  StreamSubscription<AuthState>? _authSubscription;

  bool get _isPremium {
    try {
      if (di.sl.isRegistered<AuthBloc>()) {
        final blocUser = di.sl<AuthBloc>().state.user;
        if (blocUser != null) {
          return blocUser.isPremium;
        }
      }
    } catch (_) {}
    if (widget.isPremium != null) return widget.isPremium!;
    return false;
  }

  @override
  void initState() {
    super.initState();
    _selectedPreset = (widget.initialPreset.isPremium && !_isPremium)
        ? TtsVoicePreset.clearGuide
        : widget.initialPreset;
    TtsVoiceHelper.syncPremiumStatusHint(widget.isPremium);
    _loadVoiceStudioState();

    try {
      if (di.sl.isRegistered<AuthBloc>()) {
        _authSubscription = di.sl<AuthBloc>().stream.listen((_) {
          if (mounted) {
            _loadVoiceStudioState();
          }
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
    final savedSpeed = await TtsVoiceHelper.getSavedSpeedMultiplier(
      isPremium: isPrem,
    );
    final savedSlow = await TtsVoiceHelper.isSlowPracticeMode(
      isPremium: isPrem,
    );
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
      if (di.sl.isRegistered<TtsService>()) {
        unawaited(di.sl<TtsService>().stop());
      }
    } catch (_) {}
    super.dispose();
  }

  Future<void> _playPreview(TtsVoicePreset preset) async {
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().light();
    }

    // Toggle stop if already playing the current preset
    if (_currentlyPlayingId == preset.id) {
      try {
        if (di.sl.isRegistered<TtsService>()) {
          await di.sl<TtsService>().stop();
        }
      } catch (_) {}
      if (mounted) {
        setState(() {
          _currentlyPlayingId = null;
        });
      }
      return;
    }

    setState(() {
      _currentlyPlayingId = preset.id;
    });

    final targetId = preset.id;
    try {
      if (di.sl.isRegistered<TtsService>()) {
        await di.sl<TtsService>().previewPreset(
          preset,
          onDone: () {
            if (mounted && _currentlyPlayingId == targetId) {
              setState(() {
                _currentlyPlayingId = null;
              });
            }
          },
          onError: (_) {
            if (mounted && _currentlyPlayingId == targetId) {
              setState(() {
                _currentlyPlayingId = null;
              });
            }
          },
        );
      }
    } catch (_) {
      if (mounted && _currentlyPlayingId == targetId) {
        setState(() {
          _currentlyPlayingId = null;
        });
      }
    }
  }

  Future<void> _selectPreset(TtsVoicePreset preset) async {
    // If the voice is premium and user is on free tier, handle upsell or info
    if (preset.isPremium && !_isPremium) {
      if (di.sl.isRegistered<HapticService>()) {
        di.sl<HapticService>().selection();
      }
      try {
        if (di.sl.isRegistered<TtsService>()) {
          await di.sl<TtsService>().stop();
        }
      } catch (_) {}
      if (mounted) {
        setState(() {
          _currentlyPlayingId = null;
        });
      }
      if (!mounted) return;

      if (!widget.showUpgradePaywall) {
        // Post-signup/discovery mode: Do not show hard paywall. Show polite informational guidance.
        _showPostSignupVoiceInfoDialog();
        return;
      }

      // Settings mode: Navigate directly to the full Premium screen
      await context.push(AppRouter.premiumRoute);

      // Re-check premium status upon return and refresh UI immediately
      if (mounted) {
        await _loadVoiceStudioState();
        if (_isPremium) {
          await _applyPresetSelection(preset);
        }
      }
      return;
    }

    await _applyPresetSelection(preset);
  }

  Future<void> _openProUpgradeOrInfo() async {
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
    try {
      if (di.sl.isRegistered<TtsService>()) {
        await di.sl<TtsService>().stop();
      }
    } catch (_) {}
    if (mounted) {
      setState(() {
        _currentlyPlayingId = null;
      });
    }
    if (!mounted) return;

    if (!widget.showUpgradePaywall) {
      _showPostSignupVoiceInfoDialog();
      return;
    }

    await context.push(AppRouter.premiumRoute);
    if (mounted) {
      await _loadVoiceStudioState();
    }
  }

  Future<void> _toggleSlowPracticeMode(bool enabled) async {
    if (!_isPremium) {
      await _openProUpgradeOrInfo();
      return;
    }
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
    final wasPlaying = _currentlyPlayingId != null;
    setState(() {
      _slowPracticeMode = enabled;
      _currentlyPlayingId = null;
    });
    await TtsVoiceHelper.saveSlowPracticeMode(enabled);
    try {
      if (di.sl.isRegistered<TtsService>()) {
        if (wasPlaying) {
          await di.sl<TtsService>().stop();
        }
        await di.sl<TtsService>().reloadVoice();
      }
    } catch (_) {}
  }

  double _snapSpeed(double multiplier) {
    final clamped = multiplier.clamp(
      TtsVoiceHelper.minSpeedMultiplier,
      TtsVoiceHelper.maxSpeedMultiplier,
    );
    return (clamped * 20).round() / 20.0;
  }

  void _onSpeedSliderChanged(double multiplier) {
    if (!_isPremium) return;
    final snapped = _snapSpeed(multiplier);
    if (snapped == _speedMultiplier && !_slowPracticeMode) return;
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
    setState(() {
      _speedMultiplier = snapped;
      _slowPracticeMode = false;
    });
  }

  Future<void> _updateSpeechSpeed(double multiplier) async {
    if (!_isPremium) {
      await _openProUpgradeOrInfo();
      return;
    }
    final clamped = _snapSpeed(multiplier);
    final wasPlaying = _currentlyPlayingId != null;
    setState(() {
      _speedMultiplier = clamped;
      _slowPracticeMode = false;
      if (wasPlaying) {
        _currentlyPlayingId = null;
      }
    });
    await TtsVoiceHelper.saveSlowPracticeMode(false);
    await TtsVoiceHelper.saveSpeedMultiplier(clamped);
    try {
      if (di.sl.isRegistered<TtsService>()) {
        if (wasPlaying) {
          await di.sl<TtsService>().stop();
        }
        await di.sl<TtsService>().reloadVoice();
      }
    } catch (_) {}
  }

  String _formatSpeedLabel(double value) {
    final text = value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
    return '${text}x';
  }

  void _showPostSignupVoiceInfoDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isMidnight
            ? AppColors.midnightSurface
            : (isDark ? AppColors.midnightNavy : Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
        ),
        icon: Container(
          width: 48.r,
          height: 48.r,
          decoration: BoxDecoration(
            color: AppColors.amber500.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(LucideIcons.crown, color: AppColors.amber500, size: 24.r),
        ),
        title: Text(
          context.tr('voice_studio.pro_info_title', fallback: 'Pro Voice Studio'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 18.sp,
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        content: Text(
          context.tr(
            'voice_studio.pro_info_body',
            fallback:
                'All 6 accent voices are free! Upgrade to Vowl Premium anytime for Slow Practice Mode (0.65x) and custom speech speed (0.5x–1.5x).',
          ),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 13.sp,
            height: 1.4,
            color: isDark ? Colors.white70 : Colors.black87,
          ),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              context.tr('actions.got_it', fallback: 'Got It'),
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 14.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.indigo500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _applyPresetSelection(TtsVoicePreset preset) async {
    if (_selectedPreset == preset) return;

    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
    try {
      if (di.sl.isRegistered<TtsService>()) {
        await di.sl<TtsService>().stop();
      }
    } catch (_) {}

    setState(() {
      _selectedPreset = preset;
      _currentlyPlayingId = null;
    });

    // Persist and synchronize services in the background without abruptly closing sheet
    await TtsVoiceHelper.savePreset(preset);

    try {
      if (di.sl.isRegistered<TtsService>()) {
        await di.sl<TtsService>().reloadVoice();
      }
    } catch (_) {}
  }

  void _closeSheet() {
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().light();
    }
    try {
      if (di.sl.isRegistered<TtsService>()) {
        di.sl<TtsService>().stop();
      }
    } catch (_) {}
    final safePreset = (_selectedPreset.isPremium && !_isPremium)
        ? TtsVoicePreset.clearGuide
        : _selectedPreset;
    Navigator.of(context).pop(safePreset);
  }

  Future<void> _openTtsStore() async {
    if (di.sl.isRegistered<HapticService>()) {
      di.sl<HapticService>().selection();
    }
    final marketUri = Uri.parse('market://details?id=com.google.android.tts');
    final webUri = Uri.parse(
      'https://play.google.com/store/apps/details?id=com.google.android.tts',
    );
    try {
      if (await canLaunchUrl(marketUri)) {
        await launchUrl(marketUri, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      try {
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final systemBottomPadding = MediaQuery.viewPaddingOf(context).bottom;
    final safeBottom =
        (systemBottomPadding > 0 ? systemBottomPadding : 24.h) +
        bottomInset +
        12.h;
    final isUserPremium = _isPremium;

    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final sheetBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? const Color(0xFF131A29) : Colors.white);
    final borderColor = isMidnight
        ? Colors.white.withValues(alpha: 0.12)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.slate200);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32.r)),
        border: Border.all(color: borderColor, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.12),
            blurRadius: 28,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      padding: EdgeInsets.only(
        left: 20.w,
        right: 20.w,
        top: 14.h,
        bottom: safeBottom,
      ),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top drag handle
            Center(
              child: Container(
                width: 44.w,
                height: 4.5.h,
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.2)
                      : Colors.black.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(3.r),
                ),
              ),
            ),
            SizedBox(height: 16.h),

            // Sheet Header
            Row(
              children: [
                Container(
                  width: 42.r,
                  height: 42.r,
                  decoration: BoxDecoration(
                    color: AppColors.indigo500.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Center(
                    child: Icon(
                      LucideIcons.mic,
                      color: AppColors.indigo500,
                      size: 22.r,
                    ),
                  ),
                ),
                SizedBox(width: 14.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                          'settings.pronunciation_voice',
                          fallback: 'Pronunciation Voice',
                        ),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w900,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        context.tr(
                          'voice_studio.subtitle',
                          fallback:
                              'Natural on-device voices for lessons & games',
                        ),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12.sp,
                          color: isDark ? Colors.white60 : AppColors.slate600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                ScaleButton(
                  onTap: _closeSheet,
                  child: Container(
                    width: 36.r,
                    height: 36.r,
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : AppColors.slate100,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(
                        Icons.close_rounded,
                        size: 18.r,
                        color: isDark ? Colors.white70 : AppColors.slate700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 18.h),

            // No Engine Warning Banner (Empty/Degraded State)
            if (di.sl.isRegistered<TtsService>() &&
                di.sl<TtsService>().engineStatus == TtsEngineStatus.noEngine)
              Container(
                margin: EdgeInsets.only(bottom: 16.h),
                padding: EdgeInsets.all(12.r),
                decoration: BoxDecoration(
                  color: AppColors.rose500.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(
                    color: AppColors.rose500.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.rose500,
                          size: 20.r,
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Text(
                            context.tr(
                              'voice_studio.no_engine_warning',
                              fallback:
                                  'No Text-to-Speech engine detected on this device. Voice previews and audio may be unavailable until a speech engine is installed.',
                            ),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.sp,
                              color: isDark ? Colors.white70 : Colors.black87,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10.h),
                    Wrap(
                      spacing: 8.w,
                      runSpacing: 8.h,
                      children: [
                        ScaleButton(
                          onTap: _openTtsStore,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14.w,
                              vertical: 8.h,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.rose500,
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.download_rounded,
                                  color: Colors.white,
                                  size: 16.r,
                                ),
                                SizedBox(width: 6.w),
                                Text(
                                  context.tr(
                                    'voice_studio.install_speech_services',
                                    fallback: 'Install Speech Services',
                                  ),
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        ScaleButton(
                          onTap: () async {
                            if (di.sl.isRegistered<HapticService>()) {
                              di.sl<HapticService>().selection();
                            }
                            TtsVoiceHelper.invalidateVoiceCache();
                            if (di.sl.isRegistered<TtsService>()) {
                              await di.sl<TtsService>().reloadVoice();
                              if (mounted) setState(() {});
                            }
                          },
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14.w,
                              vertical: 8.h,
                            ),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.white12 : Colors.black12,
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.refresh_rounded,
                                  color: isDark
                                      ? Colors.white70
                                      : Colors.black87,
                                  size: 16.r,
                                ),
                                SizedBox(width: 6.w),
                                Text(
                                  context.tr(
                                    'voice_studio.check_again',
                                    fallback: 'Check Again',
                                  ),
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? Colors.white70
                                        : Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

            // Voice Preset Option Cards
            ...TtsVoicePreset.values.map((preset) {
              final isLocked = preset.isPremium && !isUserPremium;
              final isSelected = _selectedPreset == preset;
              final isPlaying = _currentlyPlayingId == preset.id;

              return Padding(
                padding: EdgeInsets.only(bottom: 10.h),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _selectPreset(preset),
                    borderRadius: BorderRadius.circular(16.r),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 12.h,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.indigo500.withValues(
                                alpha: isDark ? 0.15 : 0.08,
                              )
                            : (isMidnight
                                  ? const Color(0xFF0F1523)
                                  : (isDark
                                        ? const Color(0xFF161F33)
                                        : AppColors.slate50)),
                        borderRadius: BorderRadius.circular(18.r),
                        border: Border.all(
                          color: isSelected ? AppColors.indigo500 : borderColor,
                          width: 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          // Preset Icon
                          Container(
                            width: 40.r,
                            height: 40.r,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.indigo500.withValues(alpha: 0.18)
                                  : (isDark
                                        ? Colors.white.withValues(alpha: 0.06)
                                        : Colors.black.withValues(alpha: 0.04)),
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                            child: Icon(
                              preset.icon,
                              size: 20.r,
                              color: isSelected
                                  ? AppColors.indigo500
                                  : (isDark
                                        ? Colors.white70
                                        : AppColors.slate700),
                            ),
                          ),
                          SizedBox(width: 12.w),

                          // Title, Badges and Subtitle
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 6.w,
                                  runSpacing: 2.h,
                                  children: [
                                    Text(
                                      preset.title,
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 15.sp,
                                        fontWeight: FontWeight.w600,
                                        color: isSelected
                                            ? (isDark
                                                  ? Colors.white
                                                  : AppColors.indigo500)
                                            : Theme.of(
                                                context,
                                              ).colorScheme.onSurface,
                                      ),
                                    ),
                                    if (preset.isPremium)
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 7.w,
                                          vertical: 2.h,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isDark
                                              ? const Color(0xFF261D0C)
                                              : const Color(0xFFFEF3C7),
                                          borderRadius: BorderRadius.circular(
                                            6.r,
                                          ),
                                          border: Border.all(
                                            color: isDark
                                                ? const Color(0xFF453314)
                                                : const Color(0xFFFDE68A),
                                            width: 0.8,
                                          ),
                                        ),
                                        child: Text(
                                          isUserPremium ? 'UNLOCKED' : 'PRO',
                                          style: TextStyle(
                                            fontFamily: 'Outfit',
                                            fontSize: 9.5.sp,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.8,
                                            color: isDark
                                                ? const Color(0xFFFBBF24)
                                                : const Color(0xFFD97706),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                SizedBox(height: 3.h),
                                Text(
                                  preset.subtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 11.5.sp,
                                    height: 1.25,
                                    color: isDark
                                        ? Colors.white54
                                        : Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 8.w),

                          // Interactive Audio Preview Button (Always available for preview)
                          _AudioPreviewButton(
                            isPlaying: isPlaying,
                            isSelected: isSelected,
                            isDark: isDark,
                            onTap: () => _playPreview(preset),
                          ),

                          SizedBox(width: 8.w),

                          // Selection or Lock Indicator
                          if (isLocked)
                            Container(
                              width: 22.r,
                              height: 22.r,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.05)
                                    : Colors.black.withValues(alpha: 0.04),
                                border: Border.all(
                                  color: isDark
                                      ? Colors.white12
                                      : Colors.black12,
                                  width: 1,
                                ),
                              ),
                              child: Icon(
                                LucideIcons.lock,
                                size: 11.r,
                                color: isDark ? Colors.white38 : Colors.black38,
                              ),
                            )
                          else
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 22.r,
                              height: 22.r,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isSelected
                                    ? AppColors.indigo500
                                    : Colors.transparent,
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.indigo500
                                      : (isDark
                                            ? Colors.white.withValues(
                                                alpha: 0.2,
                                              )
                                            : Colors.black.withValues(
                                                alpha: 0.2,
                                              )),
                                  width: 1.5,
                                ),
                              ),
                              child: AnimatedScale(
                                scale: isSelected ? 1.0 : 0.0,
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOutBack,
                                child: Icon(
                                  Icons.check,
                                  size: 14.r,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),

            SizedBox(height: 8.h),

            // Pro Voice Studio (Slow Practice Mode & Custom Speed Control)
            _buildProVoiceStudio(
              context,
              isDark: isDark,
              isMidnight: isMidnight,
              borderColor: borderColor,
              isUserPremium: isUserPremium,
            ),

            SizedBox(height: 14.h),

            // Bottom Action Button
            Semantics(
              button: true,
              child: SizedBox(
                width: double.infinity,
                height: 50.h,
                child: ScaleButton(
                  onTap: _closeSheet,
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.indigo500,
                      borderRadius: BorderRadius.circular(16.r),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.indigo500.withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      context.tr('common.done', fallback: 'Done'),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProVoiceStudio(
    BuildContext context, {
    required bool isDark,
    required bool isMidnight,
    required Color borderColor,
    required bool isUserPremium,
  }) {
    final cardBg = isMidnight
        ? const Color(0xFF0F1523)
        : (isDark ? const Color(0xFF161F33) : AppColors.slate50);
    final activeMultiplier = isUserPremium
        ? (_slowPracticeMode
              ? TtsVoiceHelper.slowPracticeMultiplier
              : _speedMultiplier)
        : TtsVoiceHelper.defaultSpeedMultiplier;
    final sliderValue = activeMultiplier.clamp(
      TtsVoiceHelper.minSpeedMultiplier,
      TtsVoiceHelper.maxSpeedMultiplier,
    );
    const presetSpeeds = [0.75, 1.0, 1.25];

    return Container(
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: isUserPremium
              ? AppColors.indigo500.withValues(alpha: 0.35)
              : borderColor,
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.sliders,
                size: 16.r,
                color: AppColors.indigo500,
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  context.tr(
                    'voice_studio.title',
                    fallback: 'Pro Voice Studio',
                  ),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isUserPremium) ...[
                _AudioPreviewButton(
                  isPlaying: _currentlyPlayingId == _selectedPreset.id,
                  isSelected: true,
                  isDark: isDark,
                  tooltip: 'Test studio voice speed',
                  stopTooltip: 'Stop studio voice sample',
                  onTap: () => _playPreview(_selectedPreset),
                ),
                SizedBox(width: 6.w),
              ],
              GestureDetector(
                onTap: isUserPremium ? null : _openProUpgradeOrInfo,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 7.w,
                    vertical: 2.5.h,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF261D0C)
                        : const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(6.r),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF453314)
                          : const Color(0xFFFDE68A),
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    isUserPremium
                        ? context.tr(
                            'voice_studio.unlocked_pill',
                            fallback: 'UNLOCKED',
                          )
                        : context.tr(
                            'voice_studio.pro_pill',
                            fallback: 'PRO',
                          ),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 9.5.sp,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.7,
                      color: isDark
                          ? const Color(0xFFFBBF24)
                          : const Color(0xFFD97706),
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),

          // 1. Slow Practice Mode
          Semantics(
            toggled: isUserPremium && _slowPracticeMode,
            label: context.tr(
              'voice_studio.slow_mode_title',
              fallback: 'Slow Practice Mode',
            ),
            child: InkWell(
              onTap: () => _toggleSlowPracticeMode(!_slowPracticeMode),
              borderRadius: BorderRadius.circular(12.r),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 4.h),
                child: Row(
                  children: [
                    Container(
                      width: 34.r,
                      height: 34.r,
                      decoration: BoxDecoration(
                        color: AppColors.teal500.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Icon(
                        Icons.slow_motion_video_rounded,
                        size: 18.r,
                        color: AppColors.teal500,
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr(
                              'voice_studio.slow_mode_title',
                              fallback: 'Slow Practice Mode',
                            ),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 13.5.sp,
                              fontWeight: FontWeight.w700,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            context.tr(
                              'voice_studio.slow_mode_subtitle',
                              fallback: 'Gentle 0.65x pace for syllable clarity',
                            ),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 11.sp,
                              color: isDark ? Colors.white54 : Colors.black54,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.w),
                    if (!isUserPremium)
                      _buildProLockCircle(isDark)
                    else
                      Switch(
                        value: _slowPracticeMode,
                        onChanged: _toggleSlowPracticeMode,
                        activeThumbColor: Colors.white,
                        activeTrackColor: AppColors.teal500,
                      ),
                  ],
                ),
              ),
            ),
          ),

          Padding(
            padding: EdgeInsets.symmetric(vertical: 10.h),
            child: Divider(
              height: 1,
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : AppColors.slate200,
            ),
          ),

          // 2. Speech Speed Slider & Quick Presets
          Row(
            children: [
              Icon(
                LucideIcons.gauge,
                size: 16.r,
                color: AppColors.indigo500,
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  context.tr(
                    'voice_studio.speed_title',
                    fallback: 'Speech Speed',
                  ),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.5.sp,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Builder(
                builder: (_) {
                  final badgeAccent = (_slowPracticeMode && isUserPremium)
                      ? AppColors.teal500
                      : AppColors.indigo500;
                  return Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 3.h,
                    ),
                    decoration: BoxDecoration(
                      color: badgeAccent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      _formatSpeedLabel(activeMultiplier),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w800,
                        color: badgeAccent,
                      ),
                    ),
                  );
                },
              ),
              if (!isUserPremium) ...[
                SizedBox(width: 6.w),
                _buildProLockCircle(isDark),
              ],
            ],
          ),

          GestureDetector(
            onTap: isUserPremium ? null : _openProUpgradeOrInfo,
            behavior: HitTestBehavior.opaque,
            child: AbsorbPointer(
              absorbing: !isUserPremium,
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: isUserPremium
                      ? AppColors.indigo500
                      : (isDark ? Colors.white24 : AppColors.slate300),
                  inactiveTrackColor: isDark
                      ? Colors.white12
                      : AppColors.slate200,
                  thumbColor: isUserPremium
                      ? AppColors.indigo500
                      : (isDark ? Colors.white38 : AppColors.slate400),
                  overlayColor: AppColors.indigo500.withValues(alpha: 0.14),
                  trackHeight: 4.h,
                ),
                child: Slider(
                  value: sliderValue,
                  min: TtsVoiceHelper.minSpeedMultiplier,
                  max: TtsVoiceHelper.maxSpeedMultiplier,
                  divisions: 20,
                  label: _formatSpeedLabel(sliderValue),
                  onChanged: isUserPremium ? _onSpeedSliderChanged : null,
                  onChangeEnd: isUserPremium ? _updateSpeechSpeed : null,
                ),
              ),
            ),
          ),

          Row(
            children: [
              for (int i = 0; i < presetSpeeds.length; i++) ...[
                Expanded(
                  child: _buildSpeedPresetChip(
                    speed: presetSpeeds[i],
                    isActive:
                        !(_slowPracticeMode && isUserPremium) &&
                        (activeMultiplier - presetSpeeds[i]).abs() < 0.025,
                    isDark: isDark,
                    borderColor: borderColor,
                  ),
                ),
                if (i < presetSpeeds.length - 1) SizedBox(width: 8.w),
              ],
            ],
          ),

          if (isUserPremium && _slowPracticeMode) ...[
            SizedBox(height: 8.h),
            Text(
              context.tr(
                'voice_studio.slow_active_hint',
                fallback:
                    'Slow Practice Mode is active. Use the slider anytime for a custom speed.',
              ),
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 10.5.sp,
                color: AppColors.teal500,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSpeedPresetChip({
    required double speed,
    required bool isActive,
    required bool isDark,
    required Color borderColor,
  }) {
    return Semantics(
      button: true,
      selected: isActive,
      child: GestureDetector(
        onTap: () => _updateSpeechSpeed(speed),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: EdgeInsets.symmetric(vertical: 7.h),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.indigo500
                : (isDark
                      ? Colors.white.withValues(alpha: 0.06)
                      : Colors.white),
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(
              color: isActive ? AppColors.indigo500 : borderColor,
              width: 1,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _formatSpeedLabel(speed),
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: isActive
                    ? Colors.white
                    : (isDark ? Colors.white70 : AppColors.slate700),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProLockCircle(bool isDark) {
    return Container(
      width: 22.r,
      height: 22.r,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.black.withValues(alpha: 0.04),
        border: Border.all(
          color: isDark ? Colors.white12 : Colors.black12,
          width: 1,
        ),
      ),
      child: Icon(
        LucideIcons.lock,
        size: 11.r,
        color: isDark ? Colors.white38 : Colors.black38,
      ),
    );
  }
}

/// Sleek 2026 audio preview button with dynamic equalizer wave animation.
/// Completely avoids legacy circular progress spinners.
class _AudioPreviewButton extends StatefulWidget {
  final bool isPlaying;
  final bool isSelected;
  final bool isDark;
  final String? tooltip;
  final String? stopTooltip;
  final VoidCallback onTap;

  const _AudioPreviewButton({
    required this.isPlaying,
    required this.isSelected,
    required this.isDark,
    this.tooltip,
    this.stopTooltip,
    required this.onTap,
  });

  @override
  State<_AudioPreviewButton> createState() => _AudioPreviewButtonState();
}

class _AudioPreviewButtonState extends State<_AudioPreviewButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    if (widget.isPlaying) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _AudioPreviewButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying != oldWidget.isPlaying) {
      if (widget.isPlaying) {
        _controller.repeat(reverse: true);
      } else {
        _controller.stop();
        _controller.reset();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = AppColors.indigo500;
    final idleColor = widget.isDark ? Colors.white54 : Colors.black45;

    final tooltipLabel = widget.isPlaying
        ? (widget.stopTooltip ?? 'Stop voice sample')
        : (widget.tooltip ?? 'Listen to voice sample');

    return Tooltip(
      message: tooltipLabel,
      child: Semantics(
        button: true,
        label: tooltipLabel,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(10.r),
            child: Container(
              width: 34.r,
              height: 34.r,
              decoration: BoxDecoration(
                color: widget.isPlaying
                    ? activeColor.withValues(alpha: 0.12)
                    : (widget.isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.black.withValues(alpha: 0.03)),
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(
                  color: widget.isPlaying
                      ? activeColor.withValues(alpha: 0.3)
                      : Colors.transparent,
                  width: 1,
                ),
              ),
              alignment: Alignment.center,
              child: widget.isPlaying
                  ? AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        final val = _controller.value;
                        final h1 =
                            5.0 +
                            7.0 * (0.5 + 0.5 * math.sin(val * 2 * math.pi));
                        final h2 =
                            5.0 +
                            9.0 *
                                (0.5 +
                                    0.5 * math.sin((val + 0.33) * 2 * math.pi));
                        final h3 =
                            5.0 +
                            6.5 *
                                (0.5 +
                                    0.5 * math.sin((val + 0.66) * 2 * math.pi));

                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            _buildBar(h1.r, activeColor),
                            SizedBox(width: 2.w),
                            _buildBar(h2.r, activeColor),
                            SizedBox(width: 2.w),
                            _buildBar(h3.r, activeColor),
                          ],
                        );
                      },
                    )
                  : Icon(
                      LucideIcons.volume2,
                      size: 16.r,
                      color: widget.isSelected ? activeColor : idleColor,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBar(double height, Color color) {
    return Container(
      width: 2.5.w,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2.r),
      ),
    );
  }
}
