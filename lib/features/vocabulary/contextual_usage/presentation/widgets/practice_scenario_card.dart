import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/contextual_usage/presentation/controllers/contextual_usage_phase_controller.dart';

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
            color: hintActive
                ? AppColors.amber500
                : (isDark ? AppColors.slate700 : AppColors.slate200),
            width: isDragging || hintActive ? 1.8 : 1.2,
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
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.open_with_rounded,
                  size: 14.r,
                  color: isDark ? AppColors.slate400 : AppColors.slate500,
                ),
                SizedBox(width: 6.w),
                Flexible(
                  child: Text(
                    'Drag onto a bucket or tap a bucket',
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.slate400 : AppColors.slate500,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            Text.rich(
              TextSpan(children: _buildHighlightedSentence(card)),
              textAlign: TextAlign.center,
              softWrap: true,
            ),
          ],
        ),
      ),
    );
  }

  List<InlineSpan> _buildHighlightedSentence(ContextSortCard card) {
    final text = card.sentence;
    final baseStyle = TextStyle(
      fontFamily: 'Outfit',
      fontSize: 16.sp,
      height: 1.45,
      fontWeight: FontWeight.w600,
      color: isDark ? Colors.white : AppColors.slate900,
    );

    if (!hintActive || card.clueWord.isEmpty) {
      return [TextSpan(text: text, style: baseStyle)];
    }

    final lowerText = text.toLowerCase();
    final lowerClue = card.clueWord.toLowerCase();
    final matchIdx = lowerText.indexOf(lowerClue);
    if (matchIdx == -1) {
      return [
        TextSpan(text: text, style: baseStyle),
        TextSpan(
          text: '\nClue: ${card.clueWord}',
          style: baseStyle.copyWith(
            fontSize: 13.sp,
            color: AppColors.amber500,
            fontWeight: FontWeight.w700,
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
          fontWeight: FontWeight.w800,
          decoration: TextDecoration.underline,
          decorationThickness: 2,
        ),
      ),
      if (endIdx < text.length)
        TextSpan(text: text.substring(endIdx), style: baseStyle),
    ];
  }
}
