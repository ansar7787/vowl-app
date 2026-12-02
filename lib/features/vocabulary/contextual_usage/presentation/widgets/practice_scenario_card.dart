import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/controllers/contextual_usage_phase_controller.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/theme/contextual_usage_tokens.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/widgets/context_translate_bar.dart';

/// Draggable scenario prompt card displayed in Step 1 of Practice.
class PracticeScenarioCard extends StatelessWidget {
  final ContextSortCard card;
  final bool hintActive;
  final bool isDark;
  final bool isDragging;

  const PracticeScenarioCard({
    super.key,
    required this.card,
    required this.hintActive,
    required this.isDark,
    this.isDragging = false,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        key: Key('practice_sort_card_${card.id}'),
        width: double.infinity,
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: isDark ? AppColors.slate900 : Colors.white,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(
            color: card.isRematch
                ? AppColors.amber500
                : (hintActive
                      ? AppColors.amber500
                      : (isDark ? AppColors.slate700 : AppColors.slate200)),
            width: isDragging || hintActive || card.isRematch ? 1.8 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.06),
              blurRadius: isDragging ? 14 : 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (card.isRematch) ...[
              Center(
                child: Container(
                  key: const Key('practice_rematch_badge'),
                  margin: EdgeInsets.only(bottom: 8.h),
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 3.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.amber500.withValues(
                      alpha: isDark ? 0.22 : 0.14,
                    ),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(
                    context.tr(
                      'contextual_usage_ui.rematch_review',
                      fallback: 'Try again',
                    ),
                    style: ContextualUsageTokens.label(
                      isDark ? Colors.amber.shade200 : Colors.amber.shade900,
                    ),
                  ),
                ),
              ),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.open_with_rounded,
                  size: 15.r,
                  color: ContextualUsageTokens.mutedText(isDark),
                ),
                SizedBox(width: 6.w),
                Flexible(
                  child: Text(
                    context.tr(
                      'contextual_usage_ui.drag_or_tap_bucket',
                      fallback: 'Drag onto a card above, or tap one',
                    ),
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: ContextualUsageTokens.label(
                      ContextualUsageTokens.mutedText(isDark),
                      weight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Text.rich(
              TextSpan(children: _buildHighlightedSentence(context, card)),
              textAlign: TextAlign.center,
              softWrap: true,
            ),
            if (!isDragging) ...[
              SizedBox(height: 8.h),
              ContextTranslateBar(
                key: ValueKey('practice_scenario_translate_${card.id}'),
                originalText: card.sentence.replaceAll(RegExp(r'_+'), '...'),
                accentColor: AppColors.amber500,
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<InlineSpan> _buildHighlightedSentence(
    BuildContext context,
    ContextSortCard card,
  ) {
    final text = card.sentence;
    final baseStyle = ContextualUsageTokens.prompt(isDark);

    if (!hintActive || card.clueWord.isEmpty) {
      return [TextSpan(text: text, style: baseStyle)];
    }

    final lowerText = text.toLowerCase();
    final lowerClue = card.clueWord.toLowerCase();
    final matchIdx = lowerText.indexOf(lowerClue);
    if (matchIdx == -1) {
      final clueLine = context.tr(
        'contextual_usage_ui.clue_label',
        args: [card.clueWord],
        fallback: 'Clue: ${card.clueWord}',
      );
      return [
        TextSpan(text: text, style: baseStyle),
        TextSpan(
          text: '\n$clueLine',
          style: ContextualUsageTokens.body(
            AppColors.amber500,
            weight: FontWeight.w600,
          ),
        ),
      ];
    }

    final endIdx = matchIdx + card.clueWord.length;
    return [
      if (matchIdx > 0)
        TextSpan(text: text.substring(0, matchIdx), style: baseStyle),
      TextSpan(
        text: text.substring(matchIdx, endIdx),
        style: baseStyle.copyWith(
          color: AppColors.amber500,
          fontWeight: FontWeight.w700,
          decoration: TextDecoration.underline,
          decorationThickness: 2,
        ),
      ),
      if (endIdx < text.length)
        TextSpan(text: text.substring(endIdx), style: baseStyle),
    ];
  }
}
