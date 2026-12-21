import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/daily_words/domain/entities/daily_word.dart';

/// Clean-White Swiss Bento flashcard back showing definition, example usage,
/// native translations, and pronunciation triggers.
class DailyWordCardBack extends StatelessWidget {
  final DailyWord word;
  final VoidCallback onSpeak;
  final VoidCallback onSpeakExample;
  final VoidCallback? onSpeakTranslatedDef;
  final VoidCallback? onSpeakTranslatedExample;
  final VoidCallback onTranslate;
  final VoidCallback onFlip;
  final bool isTranslating;
  final String? translatedDefinition;
  final String? translatedExample;
  final ScrollController scrollController;

  const DailyWordCardBack({
    super.key,
    required this.word,
    required this.onSpeak,
    required this.onSpeakExample,
    this.onSpeakTranslatedDef,
    this.onSpeakTranslatedExample,
    required this.onTranslate,
    required this.onFlip,
    required this.isTranslating,
    this.translatedDefinition,
    this.translatedExample,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emerald = context.isDark
        ? AppColors.emerald400
        : AppColors.emerald600;

    return VowlBentoCard(
      borderRadius: 18,
      padding: const EdgeInsets.all(18),
      onTap: onFlip,
      child: SingleChildScrollView(
        controller: scrollController,
        physics: const ClampingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    word.word,
                    softWrap: true,
                    style: textTheme.headlineSmall?.copyWith(
                      color: indigo,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onTranslate,
                  tooltip: context.tr(
                    'daily_words.translate',
                    fallback: 'Translate',
                  ),
                  icon: Icon(
                    isTranslating
                        ? Icons.hourglass_top_rounded
                        : Icons.translate_rounded,
                    color: translatedDefinition != null ? emerald : indigo,
                    size: 20,
                  ),
                ),
                IconButton(
                  onPressed: onSpeak,
                  tooltip: context.tr('daily_words.listen', fallback: 'Listen'),
                  icon: Icon(Icons.volume_up_rounded, color: indigo, size: 22),
                ),
              ],
            ),
            Divider(height: 20, thickness: 1, color: tokens.border),
            Text(
              context.tr('daily_words.definition', fallback: 'Definition'),
              style: textTheme.labelMedium?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              word.definition,
              softWrap: true,
              style: textTheme.bodyLarge?.copyWith(
                color: tokens.textPrimary,
                height: 1.5,
              ),
            ),
            if (translatedDefinition != null) ...[
              const SizedBox(height: 8),
              _TranslatedBox(
                text: translatedDefinition!,
                color: emerald,
                onSpeak: onSpeakTranslatedDef,
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr('daily_words.example', fallback: 'Example'),
                    style: textTheme.labelMedium?.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onSpeakExample,
                  tooltip: context.tr(
                    'daily_words.listen_example',
                    fallback: 'Listen to example',
                  ),
                  icon: Icon(Icons.volume_up_rounded, size: 20, color: indigo),
                ),
              ],
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: tokens.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: tokens.border),
              ),
              child: Text(
                '"${word.example}"',
                softWrap: true,
                style: textTheme.bodyMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontStyle: FontStyle.italic,
                  height: 1.45,
                ),
              ),
            ),
            if (translatedExample != null) ...[
              const SizedBox(height: 8),
              _TranslatedBox(
                text: translatedExample!,
                color: emerald,
                onSpeak: onSpeakTranslatedExample,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TranslatedBox extends StatelessWidget {
  final String text;
  final Color color;
  final VoidCallback? onSpeak;

  const _TranslatedBox({
    required this.text,
    required this.color,
    this.onSpeak,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              softWrap: true,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
          ),
          if (onSpeak != null)
            IconButton(
              onPressed: onSpeak,
              icon: Icon(Icons.volume_up_rounded, size: 18, color: color),
            ),
        ],
      ),
    );
  }
}
