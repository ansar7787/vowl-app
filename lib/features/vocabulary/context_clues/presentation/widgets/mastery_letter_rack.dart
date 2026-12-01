import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';

/// Responsive Wordle-style answer slots + 10-tile scrambled Letter Rack
/// with rack-index tracking and an explicit Lock Meaning CTA.
class MasteryLetterRack extends StatelessWidget {
  final List<String> answerChars;
  final List<String> rackLetters;
  final List<int?> placedRackIndices;
  final bool isAnswered;
  final bool? isCorrect;
  final int shakeTick;
  final Color primaryColor;
  final ValueChanged<int> onTapSlot;
  final ValueChanged<int> onTapRackTile;
  final VoidCallback onClear;
  final VoidCallback? onBackspace;
  final VoidCallback onLockMeaning;

  const MasteryLetterRack({
    super.key,
    required this.answerChars,
    required this.rackLetters,
    required this.placedRackIndices,
    required this.isAnswered,
    required this.isCorrect,
    required this.shakeTick,
    required this.primaryColor,
    required this.onTapSlot,
    required this.onTapRackTile,
    required this.onClear,
    this.onBackspace,
    required this.onLockMeaning,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isComplete =
        placedRackIndices.isNotEmpty &&
        placedRackIndices.every((idx) => idx != null);
    final hasAnyPlaced = placedRackIndices.any((idx) => idx != null);
    final activeSlotIndex = isAnswered ? -1 : placedRackIndices.indexOf(null);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ShakeableWrapper(
            shakeCount: shakeTick,
            offset: 5.0,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final count = math.max(1, answerChars.length);
                final spacing = 5.w;
                final maxBox =
                    ((constraints.maxWidth - (spacing * (count - 1))) / count)
                        .clamp(28.0, 44.w);

                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(answerChars.length, (slotIdx) {
                    final rackIdx = slotIdx < placedRackIndices.length
                        ? placedRackIndices[slotIdx]
                        : null;
                    final letter =
                        (rackIdx != null &&
                            rackIdx >= 0 &&
                            rackIdx < rackLetters.length)
                        ? rackLetters[rackIdx]
                        : '';

                    final isActiveCursor =
                        !isAnswered && slotIdx == activeSlotIndex;

                    Color bg = isDark ? AppColors.slate900 : Colors.white;
                    Color border = letter.isNotEmpty
                        ? primaryColor
                        : (isActiveCursor
                              ? primaryColor.withValues(alpha: 0.75)
                              : (isDark
                                    ? AppColors.slate700
                                    : AppColors.slate300));
                    if (isActiveCursor && letter.isEmpty) {
                      bg = primaryColor.withValues(alpha: isDark ? 0.14 : 0.07);
                    }
                    Color textColor = isDark
                        ? Colors.white
                        : AppColors.slate900;

                    if (isAnswered && isCorrect == true) {
                      bg = AppColors.emerald500.withValues(alpha: 0.16);
                      border = AppColors.emerald500;
                      textColor = AppColors.emerald500;
                    } else if (isAnswered && isCorrect == false) {
                      bg = AppColors.rose500.withValues(alpha: 0.16);
                      border = AppColors.rose500;
                      textColor = AppColors.rose500;
                    }

                    return Padding(
                      padding: EdgeInsets.only(
                        right: slotIdx < answerChars.length - 1 ? spacing : 0,
                      ),
                      child: ScaleButton(
                        debounceDuration: const Duration(milliseconds: 100),
                        onTap: (!isAnswered && letter.isNotEmpty)
                            ? () => onTapSlot(slotIdx)
                            : null,
                        child: Container(
                          width: maxBox,
                          height: 48.h,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(10.r),
                            border: Border.all(
                              color: border,
                              width: letter.isNotEmpty || isActiveCursor
                                  ? 2.0
                                  : 1.3,
                            ),
                          ),
                          child: Text(
                            letter.isNotEmpty
                                ? letter
                                : (isActiveCursor ? '_' : ''),
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 18.sp,
                              fontWeight: FontWeight.w700,
                              color: letter.isNotEmpty
                                  ? textColor
                                  : primaryColor.withValues(alpha: 0.65),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
          ),
          SizedBox(height: 16.h),
          LayoutBuilder(
            builder: (context, constraints) {
              const cols = 5;
              final gap = 8.w;
              final tileWidth =
                  (constraints.maxWidth - (gap * (cols - 1))) / cols;

              return Wrap(
                spacing: gap,
                runSpacing: 8.h,
                alignment: WrapAlignment.center,
                children: List.generate(rackLetters.length, (rackIdx) {
                  final used = placedRackIndices.contains(rackIdx);
                  final letter = rackLetters[rackIdx];

                  return SizedBox(
                    width: tileWidth,
                    height: 48.h,
                    child: ScaleButton(
                      debounceDuration: const Duration(milliseconds: 120),
                      onTap: (isAnswered || used)
                          ? null
                          : () => onTapRackTile(rackIdx),
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 150),
                        opacity: used ? 0.28 : 1.0,
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: used
                                ? (isDark
                                      ? AppColors.slate800
                                      : AppColors.slate200)
                                : (isDark ? AppColors.slate800 : Colors.white),
                            borderRadius: BorderRadius.circular(12.r),
                            border: Border.all(
                              color: used
                                  ? Colors.transparent
                                  : (isDark
                                        ? AppColors.slate700
                                        : AppColors.slate300),
                              width: 1.4,
                            ),
                            boxShadow: used
                                ? null
                                : [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: isDark ? 0.3 : 0.05,
                                      ),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                          ),
                          child: Text(
                            letter,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 18.sp,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white : AppColors.slate900,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              );
            },
          ),
          SizedBox(height: 14.h),
          Row(
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: 48.h),
                child: OutlinedButton(
                  onPressed: (!isAnswered && hasAnyPlaced) ? onClear : null,
                  style: OutlinedButton.styleFrom(
                    minimumSize: Size(0, 48.h),
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 10.h,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Clear',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              if (onBackspace != null) ...[
                SizedBox(width: 8.w),
                Semantics(
                  button: true,
                  label: 'Backspace',
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: 48.h,
                      minWidth: 48.w,
                    ),
                    child: OutlinedButton(
                      onPressed: (!isAnswered && hasAnyPlaced)
                          ? onBackspace
                          : null,
                      style: OutlinedButton.styleFrom(
                        minimumSize: Size(48.w, 48.h),
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                      ),
                      child: Icon(Icons.backspace_outlined, size: 18.r),
                    ),
                  ),
                ),
              ],
              SizedBox(width: 10.w),
              Expanded(
                child: ScaleButton(
                  debounceDuration: const Duration(milliseconds: 200),
                  onTap: (!isAnswered && isComplete) ? onLockMeaning : null,
                  child: Container(
                    constraints: BoxConstraints(minHeight: 48.h),
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 10.h,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: (!isAnswered && isComplete)
                          ? primaryColor
                          : (isDark ? AppColors.slate800 : AppColors.slate200),
                      borderRadius: BorderRadius.circular(14.r),
                      boxShadow: (!isAnswered && isComplete)
                          ? [
                              BoxShadow(
                                color: primaryColor.withValues(alpha: 0.35),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Check Answer',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w700,
                          color: (!isAnswered && isComplete)
                              ? Colors.white
                              : (isDark
                                    ? AppColors.slate500
                                    : AppColors.slate500),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
