import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/feature_badge_service.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/core/utils/voice_discovery_service.dart';
import 'package:vowl/features/settings/presentation/widgets/tts_voice_selection_bottom_sheet.dart';

/// One-time contextual prompt surfaced after a user completes their first
/// speaking or accent game, introducing pronunciation voice customization.
class VoiceDiscoveryCard extends StatelessWidget {
  const VoiceDiscoveryCard({super.key});

  static bool _isScheduling = false;

  /// Schedules the one-time discovery sheet after a short settle delay when
  /// [gameType] is a voice-focused game and the root navigator is active.
  static Future<void> maybeScheduleAfterGame(String? gameType) async {
    if (_isScheduling) return;
    if (!VoiceDiscoveryService.shouldPromptForGameType(gameType)) return;
    final initialOverlayCtx =
        AppRouter.rootNavigatorKey.currentState?.overlay?.context;
    if (initialOverlayCtx == null || !initialOverlayCtx.mounted) return;

    _isScheduling = true;
    try {
      await Future<void>.delayed(const Duration(milliseconds: 900));
      final overlayCtx =
          AppRouter.rootNavigatorKey.currentState?.overlay?.context;
      if (overlayCtx == null || !overlayCtx.mounted) return;
      if (!VoiceDiscoveryService.shouldPromptForGameType(gameType)) return;

      await show(overlayCtx);
    } finally {
      _isScheduling = false;
    }
  }

  /// Presents the contextual voice discovery sheet and persists seen state.
  static Future<void> show(BuildContext context) async {
    await VoiceDiscoveryService.markSeen();
    if (!context.mounted) return;
    final shouldExplore = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const VoiceDiscoveryCard(),
    );
    if (shouldExplore == true && context.mounted) {
      await FeatureBadgeService.markSeen(FeatureBadgeService.voicePreset);
      final preset = await TtsVoiceHelper.getSavedPreset();
      if (!context.mounted) return;
      await TtsVoiceSelectionBottomSheet.show(
        context,
        currentPreset: preset,
        showUpgradePaywall: false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMidnight =
        isDark && Theme.of(context).scaffoldBackgroundColor == Colors.black;
    final reduceMotion = VowlMotion.shouldReduceMotion(context);
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final safeBottom = bottomInset > 0 ? bottomInset + 16.h : 24.h;

    final cardBg = isMidnight
        ? AppColors.midnightSurface
        : (isDark ? AppColors.midnightNavy : Colors.white);
    final borderColor = isMidnight
        ? Colors.white.withValues(alpha: 0.12)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.slate200);

    final content = Container(
      margin: EdgeInsets.fromLTRB(16.w, 0, 16.w, safeBottom),
      padding: EdgeInsets.all(20.r),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: borderColor, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.12),
            blurRadius: 24,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44.r,
                height: 44.r,
                decoration: BoxDecoration(
                  color: AppColors.indigo500.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Icon(
                  Icons.record_voice_over_rounded,
                  color: AppColors.indigo500,
                  size: 22.r,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(
                        'voice_discovery.title',
                        fallback: 'Did you know?',
                      ),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      context.tr(
                        'voice_discovery.tag',
                        fallback: 'Free Accent Customization',
                      ),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.indigo500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 14.h),
          Text(
            context.tr(
              'voice_discovery.subtitle',
              fallback:
                  'You can customize your learning voice! Try American, British, Australian, or Indian English, all included free.',
            ),
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 14.sp,
              height: 1.45,
              color: isDark ? Colors.white70 : AppColors.slate600,
            ),
          ),
          SizedBox(height: 18.h),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: Semantics(
                  button: true,
                  child: ScaleButton(
                    onTap: () {
                      if (di.sl.isRegistered<HapticService>()) {
                        di.sl<HapticService>().selection();
                      }
                      Navigator.of(context).pop(true);
                    },
                    child: Container(
                      height: 46.h,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.indigo600, AppColors.indigo500],
                        ),
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                      child: Text(
                        context.tr(
                          'voice_discovery.explore_cta',
                          fallback: 'Explore Voices',
                        ),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                flex: 2,
                child: Semantics(
                  button: true,
                  child: ScaleButton(
                    onTap: () {
                      if (di.sl.isRegistered<HapticService>()) {
                        di.sl<HapticService>().light();
                      }
                      Navigator.of(context).pop(false);
                    },
                    child: Container(
                      height: 46.h,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : AppColors.slate100,
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                      child: Text(
                        context.tr('voice_discovery.later', fallback: 'Later'),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white70 : AppColors.slate700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (reduceMotion) return content;
    return content
        .animate()
        .fadeIn(duration: 240.ms, curve: Curves.easeOut)
        .slideY(
          begin: 0.12,
          end: 0,
          duration: 280.ms,
          curve: Curves.easeOutCubic,
        );
  }
}
