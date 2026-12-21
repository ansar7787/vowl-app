import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/features/settings/presentation/widgets/tts_audio_preview_button.dart';

export 'package:vowl/features/settings/presentation/widgets/tts_audio_preview_button.dart';

/// Clean-White Swiss Bento voice-preset row inside `TtsVoiceSelectionBottomSheet` (`<= 175` lines).
class TtsVoicePresetTile extends StatelessWidget {
  final TtsVoicePreset preset;
  final bool isSelected;
  final bool isPlaying;
  final bool isLocked;
  final bool isUserPremium;
  final VoidCallback onSelect;
  final VoidCallback onPreview;

  const TtsVoicePresetTile({
    super.key,
    required this.preset,
    required this.isSelected,
    required this.isPlaying,
    required this.isLocked,
    required this.isUserPremium,
    required this.onSelect,
    required this.onPreview,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isSelected ? indigo.withValues(alpha: 0.08) : tokens.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onSelect,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? indigo : tokens.border,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: isSelected ? indigo.withValues(alpha: 0.12) : tokens.bentoCompartment,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected ? indigo.withValues(alpha: 0.35) : tokens.border,
                    ),
                  ),
                  child: Icon(
                    preset.icon,
                    size: 18,
                    color: isSelected ? indigo : tokens.textSecondary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        runSpacing: 2,
                        children: [
                          Text(
                            preset.title,
                            softWrap: true,
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                              color: tokens.textPrimary,
                            ),
                          ),
                          if (preset.isPremium)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: isUserPremium
                                    ? const Color(0xFF047857)
                                    : const Color(0xFFB45309),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                isUserPremium ? 'UNLOCKED' : 'PRO',
                                style: textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        preset.subtitle,
                        softWrap: true,
                        style: textTheme.bodySmall?.copyWith(
                          height: 1.3,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                TtsAudioPreviewButton(
                  isPlaying: isPlaying,
                  isSelected: isSelected,
                  onTap: onPreview,
                ),
                const SizedBox(width: 8),
                if (isLocked)
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: tokens.bentoCompartment,
                      border: Border.all(color: tokens.borderSubtle),
                    ),
                    child: Icon(LucideIcons.lock, size: 11, color: tokens.textTertiary),
                  )
                else
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected ? indigo : Colors.transparent,
                      border: Border.all(
                        color: isSelected ? indigo : tokens.border,
                        width: 1.5,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, size: 14, color: Colors.white)
                        : null,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
