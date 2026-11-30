import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/context_clues/data/models/context_clues_practice_item.dart';

/// Interactive passage renderer for [PracticeClashFixerCard].
class PracticeClashPassageView extends StatelessWidget {
  final ContextCluesPracticeItem item;
  final bool clueSpotted;
  final bool isSolved;
  final bool isDark;
  final bool reduceMotion;
  final VoidCallback onSpotClashingClue;
  final VoidCallback onTapWrongPassageToken;

  const PracticeClashPassageView({
    super.key,
    required this.item,
    required this.clueSpotted,
    required this.isSolved,
    required this.isDark,
    required this.reduceMotion,
    required this.onSpotClashingClue,
    required this.onTapWrongPassageToken,
  });

  @override
  Widget build(BuildContext context) {
    final clueLower = item.clashingClue.toLowerCase();
    final wrongLower = item.wrongWord.toLowerCase();
    final wrongPattern = wrongLower.isNotEmpty
        ? RegExp('\\b${RegExp.escape(wrongLower)}\\b', caseSensitive: false)
        : null;
    final spans = <_PassageSegment>[];
    String remaining = item.passage;

    while (remaining.isNotEmpty) {
      final remLower = remaining.toLowerCase();
      final clueIdx = clueLower.isNotEmpty ? remLower.indexOf(clueLower) : -1;
      final wrongIdx = wrongPattern?.firstMatch(remaining)?.start ?? -1;

      int nextIdx = -1;
      String matchKind = '';
      int matchLen = 0;

      if (clueIdx != -1 && (wrongIdx == -1 || clueIdx <= wrongIdx)) {
        nextIdx = clueIdx;
        matchKind = 'clue';
        matchLen = item.clashingClue.length;
      } else if (wrongIdx != -1) {
        nextIdx = wrongIdx;
        matchKind = 'wrong';
        matchLen = item.wrongWord.length;
      }

      if (nextIdx == -1) {
        spans.add(_PassageSegment(text: remaining, kind: 'plain'));
        break;
      }
      if (nextIdx > 0) {
        spans.add(
          _PassageSegment(text: remaining.substring(0, nextIdx), kind: 'plain'),
        );
      }
      spans.add(
        _PassageSegment(
          text: remaining.substring(nextIdx, nextIdx + matchLen),
          kind: matchKind,
        ),
      );
      remaining = remaining.substring(nextIdx + matchLen);
    }

    return Wrap(
      spacing: 4.w,
      runSpacing: 6.h,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: spans.expand<Widget>((seg) {
        if (seg.kind == 'wrong') {
          final word = isSolved ? item.correctRepair : seg.text;
          final color = isSolved ? AppColors.emerald500 : AppColors.rose500;
          return [
            AnimatedContainer(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8.r),
                border: Border.all(color: color),
              ),
              child: Text(
                word,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: color,
                  decoration: isSolved
                      ? TextDecoration.none
                      : TextDecoration.lineThrough,
                ),
              ),
            ),
          ];
        }
        if (seg.kind == 'clue') {
          return [
            Semantics(
              button: !clueSpotted,
              label: seg.text,
              child: GestureDetector(
                onTap: onSpotClashingClue,
                child: AnimatedContainer(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: clueSpotted
                        ? AppColors.amber400.withValues(
                            alpha: isDark ? 0.25 : 0.3,
                          )
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8.r),
                    border: clueSpotted
                        ? Border.all(color: AppColors.amber500)
                        : null,
                  ),
                  child: Text(
                    seg.text,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 16.sp,
                      fontWeight: clueSpotted
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: clueSpotted
                          ? (isDark ? AppColors.amber200 : AppColors.amber900)
                          : (isDark ? Colors.white : AppColors.slate900),
                    ),
                  ),
                ),
              ),
            ),
          ];
        }

        return seg.text
            .split(RegExp(r'\s+'))
            .where((w) => w.isNotEmpty)
            .map(
              (w) => GestureDetector(
                onTap: clueSpotted ? null : onTapWrongPassageToken,
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 3.h),
                  child: Text(
                    w,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w500,
                      color: isDark ? AppColors.slate200 : AppColors.slate800,
                    ),
                  ),
                ),
              ),
            );
      }).toList(),
    );
  }
}

class _PassageSegment {
  final String text;
  final String kind;

  const _PassageSegment({required this.text, required this.kind});
}
