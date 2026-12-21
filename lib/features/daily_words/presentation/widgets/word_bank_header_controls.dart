import 'package:flutter/material.dart';
import 'package:vowl/core/presentation/widgets/vowl_bento_card.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/app_theme.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/daily_words/presentation/pages/word_bank_screen.dart';
import 'package:vowl/features/daily_words/presentation/widgets/word_bank_filter_tabs.dart';

/// Top summary matrix (`Due` · `Practice` · `Mastered`), search input, and
/// 4-tab hairline filter rail for [WordBankScreen].
class WordBankHeaderControls extends StatelessWidget {
  final TextEditingController searchController;
  final WordBankFilter currentFilter;
  final int allCount;
  final int todayCount;
  final int practiceCount;
  final int masteredCount;
  final int dueCount;
  final ValueChanged<WordBankFilter> onFilterChanged;
  final VoidCallback onClearSearch;
  final VoidCallback? onPracticeDue;

  const WordBankHeaderControls({
    super.key,
    required this.searchController,
    required this.currentFilter,
    required this.allCount,
    required this.todayCount,
    required this.practiceCount,
    required this.masteredCount,
    required this.dueCount,
    required this.onFilterChanged,
    required this.onClearSearch,
    this.onPracticeDue,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final indigo = context.isDark ? AppColors.indigo400 : AppColors.indigo600;
    final emerald = context.isDark
        ? AppColors.emerald400
        : AppColors.emerald600;
    final amber = context.isDark ? AppColors.amber400 : AppColors.amber600;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: VowlBentoCard(
                    borderRadius: 14,
                    backgroundColor: dueCount > 0
                        ? amber.withValues(alpha: 0.10)
                        : tokens.surface,
                    borderColor: dueCount > 0
                        ? amber.withValues(alpha: 0.35)
                        : tokens.border,
                    padding: const EdgeInsets.all(10),
                    onTap: dueCount > 0 ? onPracticeDue : null,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('word_bank.due_now', fallback: 'Due Now'),
                          softWrap: true,
                          style: textTheme.labelSmall?.copyWith(
                            color: dueCount > 0 ? amber : tokens.textSecondary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              '$dueCount',
                              style: textTheme.titleLarge?.copyWith(
                                color: dueCount > 0 ? amber : tokens.textPrimary,
                                fontWeight: FontWeight.w900,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                            if (dueCount > 0) ...[
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  context.tr('word_bank.review', fallback: 'Review'),
                                  softWrap: true,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: amber,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: WordBankStatCell(
                    label: context.tr('word_bank.filter_practice', fallback: 'Practice'),
                    count: practiceCount,
                    color: indigo,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: WordBankStatCell(
                    label: context.tr('word_bank.filter_mastered', fallback: 'Mastered'),
                    count: masteredCount,
                    color: emerald,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: searchController,
            style: textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
            decoration: InputDecoration(
              filled: true,
              fillColor: tokens.surface,
              prefixIcon: Icon(Icons.search_rounded, size: 20, color: tokens.textTertiary),
              hintText: context.tr('word_bank.search_hint', fallback: 'Search learned words...'),
              hintStyle: textTheme.bodyMedium?.copyWith(color: tokens.textTertiary),
              suffixIcon: ValueListenableBuilder<TextEditingValue>(
                valueListenable: searchController,
                builder: (_, val, _) {
                  if (val.text.isEmpty) return const SizedBox.shrink();
                  return IconButton(
                    icon: Icon(Icons.close_rounded, size: 18, color: tokens.textTertiary),
                    onPressed: onClearSearch,
                  );
                },
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: tokens.border)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: tokens.border)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: indigo, width: 1.5)),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: tokens.bentoCompartment,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: tokens.border),
            ),
            child: Row(
              children: [
                WordBankFilterTab(
                  label: context.tr('word_bank.filter_all', fallback: 'All'),
                  count: allCount,
                  selected: currentFilter == WordBankFilter.all,
                  activeColor: indigo,
                  onTap: () => onFilterChanged(WordBankFilter.all),
                ),
                WordBankFilterTab(
                  label: context.tr('word_bank.filter_today', fallback: 'Today'),
                  count: todayCount,
                  selected: currentFilter == WordBankFilter.today,
                  activeColor: indigo,
                  onTap: () => onFilterChanged(WordBankFilter.today),
                ),
                WordBankFilterTab(
                  label: context.tr('word_bank.filter_practice', fallback: 'Practice'),
                  count: practiceCount,
                  selected: currentFilter == WordBankFilter.practice,
                  activeColor: amber,
                  onTap: () => onFilterChanged(WordBankFilter.practice),
                ),
                WordBankFilterTab(
                  label: context.tr('word_bank.filter_mastered', fallback: 'Mastered'),
                  count: masteredCount,
                  selected: currentFilter == WordBankFilter.mastered,
                  activeColor: emerald,
                  onTap: () => onFilterChanged(WordBankFilter.mastered),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
