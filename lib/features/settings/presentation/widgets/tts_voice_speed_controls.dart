import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';

/// Speech speed slider and quick-preset chip controls for [TtsVoiceStudioCard] (`<= 145` lines).
class TtsVoiceSpeedControls extends StatelessWidget {
  final bool isUserPremium;
  final bool slowPracticeMode;
  final double activeMultiplier;
  final VoidCallback onUpgradeTap;
  final ValueChanged<double> onSpeedSliderChanged;
  final ValueChanged<double> onSpeedCommit;

  const TtsVoiceSpeedControls({
    super.key,
    required this.isUserPremium,
    required this.slowPracticeMode,
    required this.activeMultiplier,
    required this.onUpgradeTap,
    required this.onSpeedSliderChanged,
    required this.onSpeedCommit,
  });

  static String formatSpeed(double value) =>
      '${value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '')}x';

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final sliderValue = activeMultiplier.clamp(
      TtsVoiceHelper.minSpeedMultiplier,
      TtsVoiceHelper.maxSpeedMultiplier,
    );
    const presetSpeeds = [0.75, 1.0, 1.25];
    final badgeColor = (slowPracticeMode && isUserPremium) ? AppColors.teal500 : indigo;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(LucideIcons.gauge, size: 16, color: indigo),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                context.tr('voice_studio.speed_title', fallback: 'Speech Speed'),
                softWrap: true,
                style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600, color: tokens.textPrimary),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                formatSpeed(activeMultiplier),
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: badgeColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            if (!isUserPremium) ...[const SizedBox(width: 6), const TtsProLockCircle()],
          ],
        ),
        GestureDetector(
          onTap: isUserPremium ? null : onUpgradeTap,
          behavior: HitTestBehavior.opaque,
          child: AbsorbPointer(
            absorbing: !isUserPremium,
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: isUserPremium ? indigo : tokens.border,
                inactiveTrackColor: tokens.borderSubtle,
                thumbColor: isUserPremium ? indigo : tokens.textTertiary,
                overlayColor: indigo.withValues(alpha: 0.14),
                trackHeight: 4,
              ),
              child: Slider(
                value: sliderValue,
                min: TtsVoiceHelper.minSpeedMultiplier,
                max: TtsVoiceHelper.maxSpeedMultiplier,
                divisions: 20,
                label: formatSpeed(sliderValue),
                onChanged: isUserPremium ? onSpeedSliderChanged : null,
                onChangeEnd: isUserPremium ? onSpeedCommit : null,
              ),
            ),
          ),
        ),
        Row(
          children: [
            for (int i = 0; i < presetSpeeds.length; i++) ...[
              Expanded(
                child: _SpeedChip(
                  label: formatSpeed(presetSpeeds[i]),
                  isActive:
                      !(slowPracticeMode && isUserPremium) &&
                      (activeMultiplier - presetSpeeds[i]).abs() < 0.025,
                  onTap: () => onSpeedCommit(presetSpeeds[i]),
                ),
              ),
              if (i < presetSpeeds.length - 1) const SizedBox(width: 8),
            ],
          ],
        ),
      ],
    );
  }
}

/// Hairline circular Pro lock icon for gated voice-studio features.
class TtsProLockCircle extends StatelessWidget {
  const TtsProLockCircle({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: tokens.bentoCompartment,
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: Icon(LucideIcons.lock, size: 11, color: tokens.textTertiary),
    );
  }
}

class _SpeedChip extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _SpeedChip({required this.label, required this.isActive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    return Material(
      color: isActive ? indigo.withValues(alpha: 0.10) : tokens.bentoCompartment,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: isActive ? indigo : tokens.border, width: isActive ? 1.5 : 1),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: isActive ? indigo : tokens.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}
