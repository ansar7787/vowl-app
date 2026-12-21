import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_dialog_primitives.dart';
import 'package:vowl/features/settings/presentation/widgets/tts_voice_preset_tile.dart';
import 'package:vowl/features/settings/presentation/widgets/tts_voice_sheet_extras.dart';
import 'package:vowl/features/settings/presentation/widgets/tts_voice_studio_card.dart';

/// Scrollable Clean-White Swiss Bento sheet body for [TtsVoiceSelectionBottomSheet] (`<= 125` lines).
class TtsVoiceSheetBody extends StatelessWidget {
  final TtsVoicePreset selectedPreset;
  final String? currentlyPlayingId;
  final bool isUserPremium;
  final bool slowPracticeMode;
  final double speedMultiplier;
  final bool noEngineAvailable;
  final VoidCallback onClose;
  final VoidCallback onInstallTts;
  final VoidCallback onRecheckTts;
  final ValueChanged<TtsVoicePreset> onSelectPreset;
  final ValueChanged<TtsVoicePreset> onPreviewPreset;
  final VoidCallback onUpgradeTap;
  final ValueChanged<bool> onSlowPracticeChanged;
  final ValueChanged<double> onSpeedSliderChanged;
  final ValueChanged<double> onSpeedCommit;

  const TtsVoiceSheetBody({
    super.key,
    required this.selectedPreset,
    required this.currentlyPlayingId,
    required this.isUserPremium,
    required this.slowPracticeMode,
    required this.speedMultiplier,
    required this.noEngineAvailable,
    required this.onClose,
    required this.onInstallTts,
    required this.onRecheckTts,
    required this.onSelectPreset,
    required this.onPreviewPreset,
    required this.onUpgradeTap,
    required this.onSlowPracticeChanged,
    required this.onSpeedSliderChanged,
    required this.onSpeedCommit,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final systemBottom = MediaQuery.viewPaddingOf(context).bottom;
    final safeBottom = (systemBottom > 0 ? systemBottom : 20.0) + bottomInset + 8;

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.88),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: tokens.border),
      ),
      padding: EdgeInsets.fromLTRB(16, 12, 16, safeBottom),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: tokens.border, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 14),
            TtsVoiceSheetHeader(onClose: onClose),
            const SizedBox(height: 14),
            if (noEngineAvailable)
              TtsNoEngineBanner(onInstallTap: onInstallTts, onCheckAgainTap: onRecheckTts),
            ...TtsVoicePreset.values.map(
              (preset) => TtsVoicePresetTile(
                preset: preset,
                isSelected: selectedPreset == preset,
                isPlaying: currentlyPlayingId == preset.id,
                isLocked: preset.isPremium && !isUserPremium,
                isUserPremium: isUserPremium,
                onSelect: () => onSelectPreset(preset),
                onPreview: () => onPreviewPreset(preset),
              ),
            ),
            const SizedBox(height: 6),
            TtsVoiceStudioCard(
              isUserPremium: isUserPremium,
              slowPracticeMode: slowPracticeMode,
              speedMultiplier: speedMultiplier,
              isPreviewPlaying: currentlyPlayingId == selectedPreset.id,
              onPreviewStudioTap: () => onPreviewPreset(selectedPreset),
              onUpgradeTap: onUpgradeTap,
              onSlowPracticeChanged: onSlowPracticeChanged,
              onSpeedSliderChanged: onSpeedSliderChanged,
              onSpeedCommit: onSpeedCommit,
            ),
            const SizedBox(height: 14),
            SettingsDialogPrimaryButton(
              label: context.tr('common.done', fallback: 'Done'),
              onPressed: onClose,
            ),
          ],
        ),
      ),
    );
  }
}
