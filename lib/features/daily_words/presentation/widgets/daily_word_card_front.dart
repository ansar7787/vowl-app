import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/daily_words/domain/entities/daily_word.dart';

/// Clean-White Swiss Bento flashcard front displaying crisp word metadata,
/// phonetic script, Listen/Slow/Translate controls, and optional translation.
class DailyWordCardFront extends StatelessWidget {
  final DailyWord word;
  final VoidCallback onSpeak;
  final VoidCallback onSpeakSlow;
  final VoidCallback? onSpeakTranslated;
  final VoidCallback onTranslate;
  final VoidCallback onFlip;
  final bool isTranslating;
  final String? translatedWord;

  const DailyWordCardFront({
    super.key,
    required this.word,
    required this.onSpeak,
    required this.onSpeakSlow,
    this.onSpeakTranslated,
    required this.onTranslate,
    required this.onFlip,
    required this.isTranslating,
    this.translatedWord,
  });

  String _difficultyLabel(int difficulty) {
    if (difficulty <= 1) return 'A1 Beginner';
    if (difficulty == 2) return 'A2 Elementary';
    if (difficulty == 3) return 'B1 Intermediate';
    if (difficulty == 4) return 'B2 Upper-Int';
    if (difficulty == 5) return 'C1 Advanced';
    return 'C2 Mastery';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emerald = context.isDark
        ? AppColors.emerald400
        : AppColors.emerald600;

    final parts = <String>[
      if (word.partOfSpeech.isNotEmpty) word.partOfSpeech.toUpperCase(),
      _difficultyLabel(word.difficulty),
      if (word.frequencyRank > 0)
        'Top ${((word.frequencyRank / 1000).ceil() * 1000)}',
    ];

    return Semantics(
      label: '${word.word}. ${word.partOfSpeech}. Tap to flip.',
      child: VowlBentoCard(
        borderRadius: 18,
        padding: const EdgeInsets.all(20),
        onTap: onFlip,
        child: Center(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  parts.join(' · '),
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: textTheme.labelMedium?.copyWith(
                    color: indigo,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  word.word,
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: textTheme.displaySmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.6,
                  ),
                ),
                if (word.phonetic.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    word.phonetic,
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: textTheme.titleMedium?.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _WordToolPill(
                      icon: Icons.volume_up_rounded,
                      label: context.tr('daily_words.listen', fallback: 'Listen'),
                      color: indigo,
                      onTap: onSpeak,
                    ),
                    _WordToolPill(
                      icon: Icons.slow_motion_video_rounded,
                      label: context.tr('daily_words.slow', fallback: 'Slow'),
                      color: tokens.textPrimary,
                      onTap: onSpeakSlow,
                    ),
                    _WordToolPill(
                      icon: isTranslating
                          ? Icons.hourglass_top_rounded
                          : Icons.translate_rounded,
                      label: context.tr(
                        'daily_words.translate',
                        fallback: 'Translate',
                      ),
                      color: translatedWord != null ? emerald : indigo,
                      onTap: onTranslate,
                    ),
                  ],
                ),
                if (translatedWord != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: emerald.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: emerald.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            translatedWord!,
                            textAlign: TextAlign.center,
                            softWrap: true,
                            style: textTheme.titleMedium?.copyWith(
                              color: emerald,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (onSpeakTranslated != null)
                          IconButton(
                            onPressed: onSpeakTranslated,
                            icon: Icon(
                              Icons.volume_up_rounded,
                              size: 20,
                              color: emerald,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WordToolPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _WordToolPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Material(
      color: tokens.surfaceVariant,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: tokens.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
