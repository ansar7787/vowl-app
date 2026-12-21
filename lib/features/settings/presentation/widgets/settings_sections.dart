import 'package:flutter/material.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/feature_badge_service.dart';
import 'package:vowl/core/utils/injection_container.dart' as di;
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/core/utils/tts_voice_helper.dart';
import 'package:vowl/core/utils/widgets/language_selection_bottom_sheet.dart';
import 'package:vowl/features/settings/presentation/widgets/language_picker_sheet.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_widgets.dart';

/// Audio, voice, language, and motion-accessibility sections (`<= 215` lines).
class SettingsPreferencesSection extends StatelessWidget {
  final bool soundEnabled;
  final bool gameSoundsEnabled;
  final bool hapticsEnabled;
  final bool reduceGestures;
  final bool lowAnimationMode;
  final TtsVoicePreset ttsPreset;
  final bool isPreviewPlaying;
  final String? translationLanguageName;
  final ValueChanged<bool> onSoundChanged;
  final ValueChanged<bool> onGameSoundsChanged;
  final ValueChanged<bool> onHapticsChanged;
  final ValueChanged<bool> onReduceGesturesChanged;
  final ValueChanged<bool> onLowAnimationChanged;
  final VoidCallback onToggleVoicePreview;
  final VoidCallback onOpenVoicePicker;
  final Future<void> Function() onTranslationUpdated;

  const SettingsPreferencesSection({
    super.key,
    required this.soundEnabled,
    required this.gameSoundsEnabled,
    required this.hapticsEnabled,
    required this.reduceGestures,
    required this.lowAnimationMode,
    required this.ttsPreset,
    required this.isPreviewPlaying,
    required this.translationLanguageName,
    required this.onSoundChanged,
    required this.onGameSoundsChanged,
    required this.onHapticsChanged,
    required this.onReduceGesturesChanged,
    required this.onLowAnimationChanged,
    required this.onToggleVoicePreview,
    required this.onOpenVoicePicker,
    required this.onTranslationUpdated,
  });

  @override
  Widget build(BuildContext context) {
    final localeService = di.sl.isRegistered<LocaleService>() ? di.sl<LocaleService>() : LocaleService();
    final transLabel = (translationLanguageName != null && translationLanguageName!.isNotEmpty)
        ? translationLanguageName
        : context.tr('settings.tap_to_choose', fallback: 'Tap to choose');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSectionTitle(title: context.tr('settings.audio_feedback', fallback: 'Audio & Feedback')),
        SettingsGroup(
          children: [
            SettingsSwitchTile(
              icon: Icons.volume_up_outlined,
              title: context.tr('settings.sound_effects', fallback: 'Sound Effects'),
              value: soundEnabled,
              onChanged: onSoundChanged,
            ),
            SettingsSwitchTile(
              icon: Icons.music_note_outlined,
              title: context.tr('settings.game_sounds', fallback: 'Game Sounds'),
              value: gameSoundsEnabled,
              onChanged: onGameSoundsChanged,
            ),
            SettingsSwitchTile(
              icon: Icons.vibration_outlined,
              title: context.tr('settings.haptic_feedback', fallback: 'Haptic Feedback'),
              value: hapticsEnabled,
              onChanged: onHapticsChanged,
            ),
            ValueListenableBuilder<int>(
              valueListenable: FeatureBadgeService.version,
              builder: (_, _, _) => SettingsTile(
                icon: Icons.record_voice_over_outlined,
                title: context.tr('settings.pronunciation_voice', fallback: 'Pronunciation Voice'),
                subtitle: ttsPreset.title,
                showNewBadge: FeatureBadgeService.isNewCached(FeatureBadgeService.voicePreset),
                trailingWidget: _InlineVoiceTestPill(
                  isPlaying: isPreviewPlaying,
                  onTap: onToggleVoicePreview,
                ),
                onTap: onOpenVoicePicker,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        SettingsSectionTitle(
          title: context.tr('settings.languages_translation', fallback: 'Languages & Translation'),
        ),
        SettingsGroup(
          children: [
            ListenableBuilder(
              listenable: localeService,
              builder: (_, _) => SettingsTile(
                icon: Icons.language_outlined,
                title: context.tr('settings.app_language', fallback: 'App Language'),
                trailingText: '${localeService.currentLocaleFlag} ${localeService.currentLocaleName}',
                onTap: () => LanguagePickerSheet.show(context),
              ),
            ),
            ValueListenableBuilder<int>(
              valueListenable: FeatureBadgeService.version,
              builder: (_, _, _) => SettingsTile(
                icon: Icons.translate_outlined,
                title: context.tr('settings.translation_language', fallback: 'Translation Language'),
                trailingText: transLabel,
                showNewBadge: FeatureBadgeService.isNewCached(FeatureBadgeService.translationLanguage),
                onTap: () async {
                  final picked = await LanguageSelectionBottomSheet.show(
                    context,
                    currentLanguage: translationLanguageName,
                  );
                  if (picked != null && picked.isNotEmpty) {
                    await FeatureBadgeService.markSeen(FeatureBadgeService.translationLanguage);
                    await onTranslationUpdated();
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        SettingsSectionTitle(
          title: context.tr('settings.accessibility_motion', fallback: 'Accessibility & Motion'),
        ),
        SettingsGroup(
          children: [
            SettingsSwitchTile(
              icon: Icons.touch_app_outlined,
              title: context.tr('settings.reduce_gestures', fallback: 'Reduce Complex Gestures'),
              value: reduceGestures,
              onChanged: onReduceGesturesChanged,
            ),
            SettingsSwitchTile(
              icon: Icons.battery_saver_rounded,
              title: context.tr('settings.low_animation_mode', fallback: 'Low Animation Mode'),
              subtitle: context.tr(
                'settings.low_animation_subtitle',
                fallback: 'Reduce motion, transitions & save battery',
              ),
              value: lowAnimationMode,
              onChanged: onLowAnimationChanged,
            ),
          ],
        ),
      ],
    );
  }
}

class _InlineVoiceTestPill extends StatelessWidget {
  final bool isPlaying;
  final VoidCallback onTap;

  const _InlineVoiceTestPill({required this.isPlaying, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;

    return Material(
      color: isPlaying ? indigo.withValues(alpha: 0.12) : tokens.bentoCompartment,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: isPlaying ? indigo : tokens.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded,
                size: 15,
                color: isPlaying ? indigo : tokens.textPrimary,
              ),
              const SizedBox(width: 4),
              Text(
                isPlaying ? context.tr('common.playing', fallback: 'Playing') : context.tr('common.test', fallback: 'Test'),
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: isPlaying ? indigo : tokens.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
