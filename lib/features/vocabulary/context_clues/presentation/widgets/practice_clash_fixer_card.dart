import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/features/vocabulary/context_clues/presentation/controllers/context_clues_practice_controller.dart';

/// Guided Contradiction Clash Fixer card:
/// Step 1: Spot the clashing clue inside the passage.
/// Step 2: Swap the broken word for the word that fits the context.
class PracticeClashFixerCard extends StatelessWidget {
  final ContextCluesPracticeItem item;
  final bool clueSpotted;
  final String? chosenRepairWord;
  final bool isSolved;
  final bool hintVisible;
  final String? feedbackMessage;
  final int shakeTick;
  final VoidCallback onSpotClashingClue;
  final VoidCallback onTapWrongPassageToken;
  final ValueChanged<String> onSelectRepairWord;

  const PracticeClashFixerCard({
    super.key,
    required this.item,
    required this.clueSpotted,
    required this.chosenRepairWord,
    required this.isSolved,
    required this.hintVisible,
    required this.feedbackMessage,
    required this.shakeTick,
    required this.onSpotClashingClue,
    required this.onTapWrongPassageToken,
    required this.onSelectRepairWord,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return ShakeableWrapper(
      shakeCount: shakeTick,
      offset: 4.0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              color: isDark ? AppColors.slate900 : Colors.white,
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(
                color: isSolved
                    ? AppColors.emerald500.withValues(alpha: 0.5)
                    : (isDark ? AppColors.slate800 : AppColors.slate200),
                width: 1.4,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.rose500.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Text(
                        'FIX THE CLASH',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w800,
                          color: AppColors.rose500,
                        ),
                      ),
                    ),
                    const Spacer(),
                    TtsSpeakerButtonWidget(
                      text: isSolved
                          ? item.passage.replaceFirst(
                              item.wrongWord,
                              item.correctRepair,
                            )
                          : item.passage,
                      color: AppColors.indigo500,
                      size: 20.r,
                    ),
                  ],
                ),
                SizedBox(height: 10.h),
                Text(
                  !clueSpotted
                      ? 'Step 1: Tap the clue phrase that clashes with "${item.wrongWord}".'
                      : (isSolved
                            ? 'Repaired! Notice how the sentence makes complete sense now.'
                            : 'Step 2: Swap "${item.wrongWord}" with the word that fits.'),
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.5.sp,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.slate300 : AppColors.slate700,
                  ),
                ),
                SizedBox(height: 12.h),
                _buildInteractivePassage(isDark, reduceMotion),
              ],
            ),
          ),
          if (clueSpotted) ...[
            SizedBox(height: 14.h),
            Text(
              'PICK THE WORD THAT FITS',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 11.sp,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.0,
                color: isDark ? Colors.amber.shade300 : Colors.amber.shade800,
              ),
            ),
            SizedBox(height: 10.h),
            Wrap(
              spacing: 10.w,
              runSpacing: 10.h,
              children: item.repairWords.map((word) {
                final isPicked = chosenRepairWord == word;
                final isRight =
                    word.toLowerCase() == item.correctRepair.toLowerCase();
                Color bg = isDark ? AppColors.slate900 : Colors.white;
                Color border = isDark ? AppColors.slate700 : AppColors.slate200;
                Color textColor = isDark ? Colors.white : AppColors.slate900;

                if (isSolved && isRight) {
                  bg = AppColors.emerald500.withValues(alpha: 0.14);
                  border = AppColors.emerald500;
                  textColor = AppColors.emerald500;
                } else if (isPicked && !isRight) {
                  bg = AppColors.rose500.withValues(alpha: 0.14);
                  border = AppColors.rose500;
                  textColor = AppColors.rose500;
                }

                return ScaleButton(
                  debounceDuration: const Duration(milliseconds: 140),
                  onTap: isSolved ? null : () => onSelectRepairWord(word),
                  child: Container(
                    constraints: BoxConstraints(minHeight: 48.h),
                    padding: EdgeInsets.symmetric(
                      horizontal: 18.w,
                      vertical: 12.h,
                    ),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(
                        color: border,
                        width: isPicked || (isSolved && isRight) ? 1.8 : 1.2,
                      ),
                    ),
                    child: Text(
                      word,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
          if (hintVisible) ...[
            SizedBox(height: 12.h),
            _buildBanner(
              item.hint,
              AppColors.amber500,
              Icons.lightbulb_rounded,
              isDark,
            ),
          ],
          if (feedbackMessage != null) ...[
            SizedBox(height: 12.h),
            _buildBanner(
              feedbackMessage!,
              isSolved ? AppColors.emerald500 : AppColors.rose500,
              isSolved ? Icons.check_circle_rounded : Icons.info_rounded,
              isDark,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInteractivePassage(bool isDark, bool reduceMotion) {
    final clueLower = item.clashingClue.toLowerCase();
    final wrongLower = item.wrongWord.toLowerCase();
    final passage = item.passage;

    // Split around clashingClue & wrongWord cleanly
    final spans = <_PassageSegment>[];
    String remaining = passage;

    while (remaining.isNotEmpty) {
      final remLower = remaining.toLowerCase();
      final clueIdx = clueLower.isNotEmpty ? remLower.indexOf(clueLower) : -1;
      final wrongIdx = wrongLower.isNotEmpty
          ? remLower.indexOf(wrongLower)
          : -1;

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
                  fontSize: 15.5.sp,
                  fontWeight: FontWeight.w800,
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
                      fontSize: 15.5.sp,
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
                      fontSize: 15.5.sp,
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

  Widget _buildBanner(String text, Color color, IconData icon, bool isDark) {
    return Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.15 : 0.09),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18.r, color: color),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              text,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : AppColors.slate900,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PassageSegment {
  final String text;
  final String kind;

  const _PassageSegment({required this.text, required this.kind});
}
