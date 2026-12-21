import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/features/settings/presentation/widgets/tts_audio_preview_button.dart';
import 'package:vowl/features/settings/presentation/widgets/tts_voice_speed_controls.dart';

/// Clean-White Swiss Bento Pro Voice Studio panel (`<= 175` lines).
class TtsVoiceStudioCard extends StatelessWidget {
  final bool isUserPremium;
  final bool slowPracticeMode;
  final double speedMultiplier;
  final bool isPreviewPlaying;
  final VoidCallback onPreviewStudioTap;
  final VoidCallback onUpgradeTap;
  final ValueChanged<bool> onSlowPracticeChanged;
  final ValueChanged<double> onSpeedSliderChanged;
  final ValueChanged<double> onSpeedCommit;

  const TtsVoiceStudioCard({
    super.key,
    required this.isUserPremium,
    required this.slowPracticeMode,
    required this.speedMultiplier,
    required this.isPreviewPlaying,
    required this.onPreviewStudioTap,
    required this.onUpgradeTap,
    required this.onSlowPracticeChanged,
    required this.onSpeedSliderChanged,
    required this.onSpeedCommit,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final activeMultiplier = isUserPremium
        ? (slowPracticeMode ? TtsVoiceHelper.slowPracticeMultiplier : speedMultiplier)
        : TtsVoiceHelper.defaultSpeedMultiplier;

    return VowlBentoCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.sliders, size: 16, color: indigo),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.tr('voice_studio.title', fallback: 'Pro Voice Studio'),
                  softWrap: true,
                  style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
                ),
              ),
              if (isUserPremium) ...[
                TtsAudioPreviewButton(
                  isPlaying: isPreviewPlaying,
                  isSelected: true,
                  tooltip: 'Test studio voice speed',
                  stopTooltip: 'Stop studio voice sample',
                  onTap: onPreviewStudioTap,
                ),
                const SizedBox(width: 6),
              ],
              GestureDetector(
                onTap: isUserPremium ? null : onUpgradeTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: isUserPremium ? const Color(0xFF047857) : const Color(0xFFB45309),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    isUserPremium
                        ? context.tr('voice_studio.unlocked_pill', fallback: 'UNLOCKED')
                        : context.tr('voice_studio.pro_pill', fallback: 'PRO'),
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Semantics(
            toggled: isUserPremium && slowPracticeMode,
            label: context.tr('voice_studio.slow_mode_title', fallback: 'Slow Practice Mode'),
            child: InkWell(
              onTap: () => onSlowPracticeChanged(!slowPracticeMode),
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: tokens.bentoCompartment,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: tokens.border),
                      ),
                      child: const Icon(Icons.slow_motion_video_rounded, size: 18, color: AppColors.teal500),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr('voice_studio.slow_mode_title', fallback: 'Slow Practice Mode'),
                            softWrap: true,
                            style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600, color: tokens.textPrimary),
                          ),
                          Text(
                            context.tr(
                              'voice_studio.slow_mode_subtitle',
                              fallback: 'Gentle 0.65x pace for syllable clarity',
                            ),
                            softWrap: true,
                            style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (!isUserPremium)
                      const TtsProLockCircle()
                    else
                      Switch.adaptive(
                        value: slowPracticeMode,
                        onChanged: onSlowPracticeChanged,
                        activeThumbColor: Colors.white,
                        activeTrackColor: AppColors.teal500,
                      ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: tokens.borderSubtle),
          ),
          TtsVoiceSpeedControls(
            isUserPremium: isUserPremium,
            slowPracticeMode: slowPracticeMode,
            activeMultiplier: activeMultiplier,
            onUpgradeTap: onUpgradeTap,
            onSpeedSliderChanged: onSpeedSliderChanged,
            onSpeedCommit: onSpeedCommit,
          ),
          if (isUserPremium && slowPracticeMode) ...[
            const SizedBox(height: 8),
            Text(
              context.tr(
                'voice_studio.slow_active_hint',
                fallback: 'Slow Practice Mode is active. Use the slider anytime for a custom speed.',
              ),
              softWrap: true,
              textAlign: TextAlign.center,
              style: textTheme.labelSmall?.copyWith(color: AppColors.teal500, fontWeight: FontWeight.w600),
            ),
          ],
        ],
      ),
    );
  }
}
