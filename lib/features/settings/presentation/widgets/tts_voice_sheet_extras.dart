import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/settings/presentation/widgets/settings_dialog_primitives.dart';

/// Modal header used by [TtsVoiceSelectionBottomSheet].
class TtsVoiceSheetHeader extends StatelessWidget {
  final VoidCallback onClose;

  const TtsVoiceSheetHeader({super.key, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;

    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: tokens.bentoCompartment,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: tokens.border),
          ),
          child: Icon(LucideIcons.mic, color: indigo, size: 19),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('settings.pronunciation_voice', fallback: 'Pronunciation Voice'),
                softWrap: true,
                style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
              ),
              const SizedBox(height: 2),
              Text(
                context.tr('voice_studio.subtitle', fallback: 'Natural on-device voices for lessons & games'),
                softWrap: true,
                style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Material(
          color: tokens.bentoCompartment,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onClose,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: tokens.border),
              ),
              child: Icon(Icons.close_rounded, size: 18, color: tokens.textSecondary),
            ),
          ),
        ),
      ],
    );
  }
}

/// Post-signup Pro Voice Studio informational dialog (`<= 235` lines).
void showTtsProInfoDialog(BuildContext context) {
  final tokens = context.tokens;
  final textTheme = Theme.of(context).textTheme;
  showDialog<void>(
    context: context,
    builder: (ctx) => SettingsDialogShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: SettingsDialogIconBadge(icon: LucideIcons.crown, color: AppColors.amber500)),
          const SizedBox(height: 14),
          Text(
            ctx.tr('voice_studio.pro_info_title', fallback: 'Pro Voice Studio'),
            softWrap: true,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: tokens.textPrimary),
          ),
          const SizedBox(height: 8),
          Text(
            ctx.tr(
              'voice_studio.pro_info_body',
              fallback:
                  'All 6 accent voices are free! Upgrade to Vowl Premium anytime for Slow Practice Mode (0.65x) and custom speech speed (0.5x–1.5x).',
            ),
            softWrap: true,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(height: 1.45, color: tokens.textSecondary),
          ),
          const SizedBox(height: 18),
          SettingsDialogPrimaryButton(
            label: ctx.tr('actions.got_it', fallback: 'Got It'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    ),
  );
}

/// Hairline warning banner shown when no device Text-to-Speech engine is present.
class TtsNoEngineBanner extends StatelessWidget {
  final VoidCallback onInstallTap;
  final VoidCallback onCheckAgainTap;

  const TtsNoEngineBanner({
    super.key,
    required this.onInstallTap,
    required this.onCheckAgainTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: tokens.error.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: tokens.error.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: tokens.error, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    context.tr(
                      'voice_studio.no_engine_warning',
                      fallback:
                          'No Text-to-Speech engine detected on this device. Voice previews and audio may be unavailable until a speech engine is installed.',
                    ),
                    softWrap: true,
                    style: textTheme.bodySmall?.copyWith(color: tokens.textPrimary, height: 1.35),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Material(
                  color: tokens.error,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    onTap: onInstallTap,
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.download_rounded, size: 15, color: Colors.white),
                          const SizedBox(width: 6),
                          Text(
                            context.tr('voice_studio.install_speech_services', fallback: 'Install Speech Services'),
                            style: textTheme.labelMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Material(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    onTap: onCheckAgainTap,
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: tokens.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.refresh_rounded, color: tokens.textPrimary, size: 15),
                          const SizedBox(width: 6),
                          Text(
                            context.tr('voice_studio.check_again', fallback: 'Check Again'),
                            style: textTheme.labelMedium?.copyWith(color: tokens.textPrimary, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
