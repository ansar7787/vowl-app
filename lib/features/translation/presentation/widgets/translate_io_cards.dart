import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Clean-White Swiss Bento Source Input + Target Output translation cards.
class TranslateIoCards extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String sourceLanguage;
  final String? targetLanguage;
  final String translatedText;
  final String? errorMessage;
  final bool isFocused;
  final bool isTranslating;
  final bool isListening;
  final bool isSourceSpeaking;
  final bool isTargetSpeaking;
  final int maxCharacters;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmit;
  final VoidCallback onPaste;
  final VoidCallback onClear;
  final VoidCallback onToggleMic;
  final VoidCallback onSpeakSource;
  final VoidCallback onSpeakTarget;
  final VoidCallback onCopyOutput;

  const TranslateIoCards({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.sourceLanguage,
    required this.targetLanguage,
    required this.translatedText,
    this.errorMessage,
    required this.isFocused,
    required this.isTranslating,
    required this.isListening,
    required this.isSourceSpeaking,
    required this.isTargetSpeaking,
    required this.maxCharacters,
    required this.onChanged,
    required this.onSubmit,
    required this.onPaste,
    required this.onClear,
    required this.onToggleMic,
    required this.onSpeakSource,
    required this.onSpeakTarget,
    required this.onCopyOutput,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final hasInput = controller.text.trim().isNotEmpty;
    final hasOutput = translatedText.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Source Input Card
        VowlBentoCard(
          borderRadius: 16,
          borderColor: isFocused ? indigo : tokens.border,
          borderWidth: isFocused ? 1.5 : 1.0,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      sourceLanguage,
                      style: textTheme.labelMedium?.copyWith(
                        color: indigo,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    '${controller.text.length}/$maxCharacters',
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.textTertiary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TextField(
                controller: controller,
                focusNode: focusNode,
                onChanged: onChanged,
                maxLength: maxCharacters,
                buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => onSubmit(),
                minLines: 3,
                maxLines: 6,
                style: textTheme.bodyLarge?.copyWith(
                  color: tokens.textPrimary,
                  height: 1.45,
                ),
                decoration: InputDecoration(
                  hintText: context.tr(
                    'translation.type_to_translate',
                    fallback: 'Type something to translate...',
                  ),
                  hintStyle: textTheme.bodyLarge?.copyWith(
                    color: tokens.textTertiary,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 6),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _MiniActionPill(
                    icon: isListening ? Icons.stop_rounded : Icons.mic_none_rounded,
                    label: isListening
                        ? context.tr('translation.stop_mic', fallback: 'Listening')
                        : context.tr('translation.voice', fallback: 'Voice'),
                    tint: isListening ? tokens.error : tokens.textSecondary,
                    highlight: isListening,
                    onTap: onToggleMic,
                  ),
                  if (!hasInput)
                    _MiniActionPill(
                      icon: Icons.paste_rounded,
                      label: context.tr('translation.paste', fallback: 'Paste'),
                      tint: tokens.textSecondary,
                      onTap: onPaste,
                    ),
                  if (hasInput) ...[
                    _MiniActionPill(
                      icon: isSourceSpeaking
                          ? Icons.graphic_eq_rounded
                          : Icons.volume_up_rounded,
                      label: context.tr('translation.listen', fallback: 'Listen'),
                      tint: isSourceSpeaking ? indigo : tokens.textSecondary,
                      highlight: isSourceSpeaking,
                      onTap: onSpeakSource,
                    ),
                    _MiniActionPill(
                      icon: Icons.close_rounded,
                      label: context.tr('translation.clear', fallback: 'Clear'),
                      tint: tokens.textSecondary,
                      onTap: onClear,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Translated Output Card
        VowlBentoCard(
          borderRadius: 16,
          backgroundColor: tokens.surfaceVariant,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      targetLanguage ??
                          context.tr('translation.target', fallback: 'Translation'),
                      style: textTheme.labelMedium?.copyWith(
                        color: tokens.textSecondary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (isTranslating)
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(indigo),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (errorMessage != null)
                Text(
                  context.tr(errorMessage!, fallback: errorMessage!),
                  softWrap: true,
                  style: textTheme.bodyMedium?.copyWith(color: tokens.error),
                )
              else
                SelectableText(
                  hasOutput
                      ? translatedText
                      : context.tr(
                          'translation.output_placeholder',
                          fallback: 'Translation appears here.',
                        ),
                  style: textTheme.titleMedium?.copyWith(
                    color: hasOutput ? tokens.textPrimary : tokens.textTertiary,
                    fontWeight: hasOutput ? FontWeight.w700 : FontWeight.w500,
                    height: 1.45,
                  ),
                ),
              if (hasOutput) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _MiniActionPill(
                      icon: isTargetSpeaking
                          ? Icons.graphic_eq_rounded
                          : Icons.volume_up_rounded,
                      label: context.tr('translation.listen', fallback: 'Listen'),
                      tint: indigo,
                      highlight: isTargetSpeaking,
                      onTap: onSpeakTarget,
                    ),
                    _MiniActionPill(
                      icon: Icons.copy_rounded,
                      label: context.tr('common.copy', fallback: 'Copy'),
                      tint: tokens.textPrimary,
                      onTap: onCopyOutput,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color tint;
  final bool highlight;
  final VoidCallback onTap;

  const _MiniActionPill({
    required this.icon,
    required this.label,
    required this.tint,
    this.highlight = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Material(
      color: highlight ? tint.withValues(alpha: 0.12) : tokens.surface,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: highlight ? tint : tokens.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: tint),
              const SizedBox(width: 5),
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: tint,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
