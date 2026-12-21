import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Clean-White Swiss Bento header & real deck progress rail for `/daily-words`.
class DailyWordsHeaderBar extends StatelessWidget {
  final String title;
  final String? subtitle;
  final int currentIndex;
  final int totalWords;
  final bool isComplete;
  final bool canGoPrevious;
  final VoidCallback onBack;
  final VoidCallback onPrevious;

  const DailyWordsHeaderBar({
    super.key,
    required this.title,
    this.subtitle,
    required this.currentIndex,
    required this.totalWords,
    this.isComplete = false,
    required this.canGoPrevious,
    required this.onBack,
    required this.onPrevious,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emerald = context.isDark
        ? AppColors.emerald400
        : AppColors.emerald600;
    final accent = isComplete ? emerald : indigo;

    final safeTotal = totalWords > 0 ? totalWords : 1;
    final displayNum = isComplete
        ? totalWords
        : (currentIndex + 1).clamp(1, safeTotal);
    final progress = totalWords > 0
        ? (isComplete ? 1.0 : (displayNum / safeTotal))
        : 0.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Semantics(
                button: true,
                label: context.tr('common.back', fallback: 'Back'),
                child: InkWell(
                  onTap: onBack,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: tokens.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: tokens.border),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 18,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
              ),
              if (canGoPrevious) ...[
                const SizedBox(width: 8),
                Semantics(
                  button: true,
                  label: context.tr(
                    'daily_words.previous_word',
                    fallback: 'Previous word',
                  ),
                  child: InkWell(
                    onTap: onPrevious,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: tokens.surfaceVariant,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: tokens.border),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.skip_previous_rounded,
                        size: 20,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      softWrap: true,
                      style: textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                        height: 1.1,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        softWrap: true,
                        style: textTheme.labelSmall?.copyWith(
                          color: tokens.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: accent.withValues(alpha: 0.25)),
                ),
                child: Text(
                  totalWords > 0 ? '$displayNum/$safeTotal' : '0/0',
                  style: textTheme.labelMedium?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          if (totalWords > 0) ...[
            const SizedBox(height: 12),
            VowlProgressBar(
              progress: progress,
              activeColor: accent,
              height: 6,
              semanticsLabel: context.tr(
                'daily_words.progress_label',
                fallback: 'Word $displayNum of $safeTotal',
                args: ['$displayNum', '$safeTotal'],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
