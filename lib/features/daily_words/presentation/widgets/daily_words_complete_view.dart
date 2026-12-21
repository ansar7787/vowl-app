import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';

/// Clean-White Swiss Bento completion summary for `/daily-words`.
class DailyWordsCompleteView extends StatelessWidget {
  final int learnedCount;
  final int reviewCount;
  final int totalWords;
  final VoidCallback onOpenWordBank;
  final VoidCallback onRestart;
  final VoidCallback onDone;

  const DailyWordsCompleteView({
    super.key,
    required this.learnedCount,
    required this.reviewCount,
    required this.totalWords,
    required this.onOpenWordBank,
    required this.onRestart,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final emerald = context.isDark
        ? AppColors.emerald400
        : AppColors.emerald600;
    final amber = context.isDark ? AppColors.amber400 : AppColors.amber600;

    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              VowlBentoCard(
                borderRadius: 18,
                backgroundColor: tokens.surfaceVariant,
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: emerald.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.check_circle_rounded,
                        size: 32,
                        color: emerald,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      context.tr(
                        'daily_words.session_complete',
                        fallback: 'Daily Set Complete',
                      ),
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: textTheme.headlineSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      context.tr(
                        'daily_words.complete_desc',
                        fallback: 'You reviewed all $totalWords words for today.',
                        args: ['$totalWords'],
                      ),
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _MetricCell(
                        label: context.tr(
                          'daily_words.mastered_today',
                          fallback: 'Got It',
                        ),
                        value: '$learnedCount',
                        color: emerald,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricCell(
                        label: context.tr(
                          'daily_words.queued_review',
                          fallback: 'Review Later',
                        ),
                        value: '$reviewCount',
                        color: amber,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              VowlBentoButton(
                label: context.tr('daily_words.done_home', fallback: 'Back to Home'),
                trailingIcon: Icons.arrow_forward_rounded,
                borderRadius: 14,
                minHeight: 52,
                onTap: onDone,
              ),
              const SizedBox(height: 10),
              VowlBentoButton(
                label: context.tr('word_bank.title', fallback: 'Open Word Bank'),
                leadingIcon: Icons.book_rounded,
                backgroundColor: tokens.surface,
                foregroundColor: tokens.textPrimary,
                borderColor: tokens.border,
                borderRadius: 14,
                minHeight: 48,
                onTap: onOpenWordBank,
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: onRestart,
                child: Text(
                  context.tr(
                    'daily_words.practice_again',
                    fallback: 'Practice Today Again',
                  ),
                  style: textTheme.labelLarge?.copyWith(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricCell extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MetricCell({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return VowlBentoCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            softWrap: true,
            style: textTheme.labelMedium?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: textTheme.headlineMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
