import 'dart:async';
import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/app_router.dart';
import 'package:vowl/core/utils/feature_badge_service.dart';
import 'package:vowl/core/utils/haptic_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/core/utils/voice_discovery_service.dart';
import 'package:vowl/features/settings/presentation/widgets/tts_voice_selection_bottom_sheet.dart';

/// Clean-White Swiss Bento sheet surfaced after a first voice game introducing
/// free multi-accent pronunciation customization (US, UK, AU, IN).
class VoiceDiscoveryCard extends StatelessWidget {
  const VoiceDiscoveryCard({super.key});

  static bool _isScheduling = false;

  static const _accentChips = <String>['US', 'UK', 'AU', 'IN'];

  /// Schedules the one-time discovery sheet after a short settle delay.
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
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final brandColor = context.isDark
        ? AppColors.indigo400
        : AppColors.indigo600;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border.all(color: tokens.border, width: 1.0),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: tokens.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: tokens.brandTint,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: brandColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Icon(
                      Icons.record_voice_over_rounded,
                      color: brandColor,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr(
                            'voice_discovery.title',
                            fallback: 'Did you know?',
                          ),
                          softWrap: true,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: tokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          context.tr(
                            'voice_discovery.tag',
                            fallback: 'Free Accent Customization',
                          ),
                          softWrap: true,
                          style: textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: brandColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                context.tr(
                  'voice_discovery.subtitle',
                  fallback:
                      'You can customize your learning voice! Try American, British, Australian, or Indian English, all included free.',
                ),
                softWrap: true,
                style: textTheme.bodyMedium?.copyWith(
                  height: 1.45,
                  color: tokens.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              VowlBentoCard(
                borderRadius: 12,
                backgroundColor: tokens.bentoCompartment,
                borderColor: tokens.border,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _accentChips
                      .map(
                        (code) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.surface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: tokens.border),
                          ),
                          child: Text(
                            code,
                            style: textTheme.labelSmall?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      )
                      .toList(growable: false),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: VowlBentoButton(
                      label: context.tr(
                        'voice_discovery.explore_cta',
                        fallback: 'Explore Voices',
                      ),
                      backgroundColor: AppColors.indigo600,
                      onTap: () {
                        if (di.sl.isRegistered<HapticService>()) {
                          di.sl<HapticService>().selection();
                        }
                        Navigator.of(context).pop(true);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: VowlBentoButton(
                      label: context.tr(
                        'voice_discovery.later',
                        fallback: 'Later',
                      ),
                      backgroundColor: tokens.surface,
                      foregroundColor: tokens.textPrimary,
                      borderColor: tokens.border,
                      onTap: () {
                        if (di.sl.isRegistered<HapticService>()) {
                          di.sl<HapticService>().light();
                        }
                        Navigator.of(context).pop(false);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
