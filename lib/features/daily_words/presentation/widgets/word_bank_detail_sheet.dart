import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/daily_words/domain/entities/daily_word.dart';
import 'package:vowl/features/daily_words/domain/entities/word_progress.dart';

/// Clean-White Swiss Bento modal bottom sheet displaying a word's full
/// phonetic, definition, example, SRS review count, and practice launch CTA.
class WordBankDetailSheet extends StatelessWidget {
  final WordProgress progress;
  final DailyWord? detail;
  final String metaDateText;
  final VoidCallback onListenWord;
  final VoidCallback onListenExample;
  final VoidCallback onPractice;

  const WordBankDetailSheet({
    super.key,
    required this.progress,
    required this.detail,
    required this.metaDateText,
    required this.onListenWord,
    required this.onListenExample,
    required this.onPractice,
  });

  static Future<void> show(
    BuildContext context, {
    required WordProgress progress,
    required DailyWord? detail,
    required String metaDateText,
    required VoidCallback onListenWord,
    required VoidCallback onListenExample,
    required VoidCallback onPractice,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => WordBankDetailSheet(
        progress: progress,
        detail: detail,
        metaDateText: metaDateText,
        onListenWord: onListenWord,
        onListenExample: onListenExample,
        onPractice: onPractice,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emerald = context.isDark
        ? AppColors.emerald500
        : AppColors.emerald600;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.82,
      ),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: tokens.border)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: tokens.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          progress.word,
                          softWrap: true,
                          style: textTheme.headlineMedium?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        if (detail?.phonetic.isNotEmpty ?? false) ...[
                          const SizedBox(height: 4),
                          Text(
                            detail!.phonetic,
                            style: textTheme.titleSmall?.copyWith(
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: onListenWord,
                    icon: Icon(Icons.volume_up_rounded, color: indigo, size: 24),
                  ),
                ],
              ),
              if (detail != null) ...[
                const SizedBox(height: 14),
                Text(
                  context.tr('daily_words.definition', fallback: 'Definition'),
                  style: textTheme.labelMedium?.copyWith(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  detail!.definition,
                  softWrap: true,
                  style: textTheme.bodyLarge?.copyWith(
                    color: tokens.textPrimary,
                    height: 1.45,
                  ),
                ),
                if (detail!.example.isNotEmpty) ...[
                  const SizedBox(height: 14),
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
                        onPressed: onListenExample,
                        icon: Icon(
                          Icons.volume_up_rounded,
                          size: 20,
                          color: indigo,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: tokens.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: tokens.border),
                    ),
                    child: Text(
                      '"${detail!.example}"',
                      softWrap: true,
                      style: textTheme.bodyMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: tokens.bentoCompartment,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: tokens.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      metaDateText,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                    Text(
                      'Reviews: ${progress.reviewCount}',
                      style: textTheme.labelMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              VowlBentoButton(
                label: progress.box >= 3
                    ? context.tr(
                        'word_bank.practice_mastered',
                        fallback: 'Practice Mastered Word',
                      )
                    : context.tr(
                        'word_bank.test_mastery',
                        fallback: 'Test for Mastery',
                      ),
                leadingIcon: progress.box >= 3
                    ? Icons.workspace_premium_rounded
                    : Icons.school_rounded,
                backgroundColor: progress.box >= 3 ? emerald : indigo,
                borderRadius: 14,
                minHeight: 50,
                onTap: () {
                  Navigator.of(context).pop();
                  onPractice();
                },
              ),
              const SizedBox(height: 10),
              VowlBentoButton(
                label: context.tr('common.close', fallback: 'Close'),
                backgroundColor: tokens.surface,
                foregroundColor: tokens.textPrimary,
                borderColor: tokens.border,
                borderRadius: 14,
                minHeight: 46,
                onTap: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
