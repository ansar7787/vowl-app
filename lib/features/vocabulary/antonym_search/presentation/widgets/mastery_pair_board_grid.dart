import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';

/// Tactile 2-column Speed Pair Board grid for Antonym Search Mastery.
class MasteryPairBoardGrid extends StatelessWidget {
  final List<String> words;
  final Map<String, String> wordCues;
  final Set<String> reviewWords;
  final String? selectedWord;
  final Set<String> solvedWords;
  final Set<String> hintWords;
  final Set<String> matchFlashWords;
  final Set<String> mismatchFlashWords;
  final int shakeCount;
  final Color primaryColor;
  final bool isCompact;
  final ValueChanged<String> onTapWord;

  const MasteryPairBoardGrid({
    super.key,
    required this.words,
    this.wordCues = const {},
    this.reviewWords = const {},
    required this.selectedWord,
    required this.solvedWords,
    required this.hintWords,
    required this.matchFlashWords,
    required this.mismatchFlashWords,
    required this.shakeCount,
    required this.primaryColor,
    required this.isCompact,
    required this.onTapWord,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final rowGap = isCompact ? 8.h : 12.h;
    final rows = <Widget>[];

    for (int i = 0; i < words.length; i += 2) {
      final leftWord = words[i];
      final rightWord = i + 1 < words.length ? words[i + 1] : null;
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: i + 2 < words.length ? rowGap : 0),
          child: Row(
            children: [
              Expanded(
                child: _BoardWordTile(
                  word: leftWord,
                  cue: wordCues[leftWord] ?? '',
                  isReview: reviewWords.contains(leftWord),
                  isDark: isDark,
                  primaryColor: primaryColor,
                  isCompact: isCompact,
                  isSelected: selectedWord == leftWord,
                  isSolved: solvedWords.contains(leftWord),
                  isHinted: hintWords.contains(leftWord),
                  isMatchFlash: matchFlashWords.contains(leftWord),
                  isMismatchFlash: mismatchFlashWords.contains(leftWord),
                  onTap: () => onTapWord(leftWord),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: rightWord != null
                    ? _BoardWordTile(
                        word: rightWord,
                        cue: wordCues[rightWord] ?? '',
                        isReview: reviewWords.contains(rightWord),
                        isDark: isDark,
                        primaryColor: primaryColor,
                        isCompact: isCompact,
                        isSelected: selectedWord == rightWord,
                        isSolved: solvedWords.contains(rightWord),
                        isHinted: hintWords.contains(rightWord),
                        isMatchFlash: matchFlashWords.contains(rightWord),
                        isMismatchFlash: mismatchFlashWords.contains(rightWord),
                        onTap: () => onTapWord(rightWord),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    }

    return ShakeableWrapper(
      shakeCount: shakeCount,
      offset: 4,
      duration: const Duration(milliseconds: 200),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      ),
    );
  }
}

class _BoardWordTile extends StatelessWidget {
  final String word;
  final String cue;
  final bool isReview;
  final bool isDark;
  final Color primaryColor;
  final bool isCompact;
  final bool isSelected;
  final bool isSolved;
  final bool isHinted;
  final bool isMatchFlash;
  final bool isMismatchFlash;
  final VoidCallback onTap;

  const _BoardWordTile({
    required this.word,
    this.cue = '',
    this.isReview = false,
    required this.isDark,
    required this.primaryColor,
    required this.isCompact,
    required this.isSelected,
    required this.isSolved,
    required this.isHinted,
    required this.isMatchFlash,
    required this.isMismatchFlash,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color border;
    final Color fg;

    if (isMismatchFlash) {
      bg = AppColors.rose500.withValues(alpha: 0.22);
      border = AppColors.rose500;
      fg = AppColors.rose500;
    } else if (isMatchFlash || isSolved) {
      bg = AppColors.emerald500.withValues(alpha: isSolved ? 0.08 : 0.22);
      border = AppColors.emerald500.withValues(alpha: isSolved ? 0.35 : 1.0);
      fg = AppColors.emerald500;
    } else if (isSelected) {
      bg = primaryColor.withValues(alpha: isDark ? 0.24 : 0.14);
      border = primaryColor;
      fg = isDark ? Colors.white : AppColors.slate900;
    } else if (isHinted) {
      bg = AppColors.amber500.withValues(alpha: isDark ? 0.2 : 0.12);
      border = AppColors.amber500;
      fg = isDark ? AppColors.amber200 : AppColors.amber900;
    } else {
      bg = isDark ? AppColors.slate900 : Colors.white;
      border = isDark ? AppColors.slate800 : AppColors.slate200;
      fg = isDark ? Colors.white : AppColors.slate900;
    }

    return Semantics(
      button: !isSolved,
      selected: isSelected,
      label: isSolved ? '$word matched' : word,
      child: ScaleButton(
        key: ValueKey('board_tile_$word'),
        onTap: isSolved ? null : onTap,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 180),
          opacity: isSolved ? 0.38 : 1.0,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 130),
            constraints: BoxConstraints(minHeight: isCompact ? 50.h : 60.h),
            padding: EdgeInsets.symmetric(
              horizontal: 10.w,
              vertical: isCompact ? 10.h : 14.h,
            ),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: border,
                width:
                    (isSelected || isHinted || isMatchFlash || isMismatchFlash)
                    ? 2.4
                    : 1.4,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: primaryColor.withValues(alpha: 0.24),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : (!isSolved
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: isDark ? 0.22 : 0.05,
                              ),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isSolved) ...[
                  Icon(
                    Icons.check_rounded,
                    size: 16.r,
                    color: AppColors.emerald500,
                  ),
                  SizedBox(width: 4.w),
                ] else if (isSelected) ...[
                  Icon(Icons.link_rounded, size: 15.r, color: primaryColor),
                  SizedBox(width: 4.w),
                ] else if (isHinted) ...[
                  Icon(
                    Icons.lightbulb_rounded,
                    size: 15.r,
                    color: AppColors.amber500,
                  ),
                  SizedBox(width: 4.w),
                ],
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        word,
                        textAlign: TextAlign.center,
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: isCompact ? 14.sp : 15.5.sp,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          decoration: isSolved
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                          color: fg,
                        ),
                      ),
                      if (cue.isNotEmpty && !isSolved)
                        Padding(
                          padding: EdgeInsets.only(top: 2.h),
                          child: Text(
                            cue,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? primaryColor
                                  : (isDark
                                        ? AppColors.slate400
                                        : AppColors.slate500),
                            ),
                          ),
                        )
                      else if (isReview && !isSolved)
                        Padding(
                          padding: EdgeInsets.only(top: 2.h),
                          child: Icon(
                            Icons.bookmark_rounded,
                            size: 11.r,
                            color: AppColors.amber500,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
