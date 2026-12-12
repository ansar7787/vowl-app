import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/theme/category_colors.dart';

/// Responsive wrapping letter-slot strip for the Mastery Speed Pad.
///
/// Supports tap-slot-to-undo, gold hint-locked slots, shake feedback on errors,
/// and slot-by-slot green/amber correctness diff after evaluation.
class MasteryWordSlots extends StatelessWidget {
  final List<String> slots;
  final String targetWord;
  final int activeSlotIndex;
  final Set<int> lockedHintIndices;
  final bool isAnswered;
  final bool? isCorrect;
  final int shakeCount;
  final bool hasUnlockedInput;
  final Color primaryColor;
  final bool isDark;
  final ValueChanged<int> onTapSlot;
  final VoidCallback onBackspace;
  final VoidCallback onClear;

  const MasteryWordSlots({
    super.key,
    required this.slots,
    required this.targetWord,
    required this.activeSlotIndex,
    required this.lockedHintIndices,
    required this.isAnswered,
    required this.isCorrect,
    required this.shakeCount,
    required this.hasUnlockedInput,
    required this.primaryColor,
    required this.isDark,
    required this.onTapSlot,
    required this.onBackspace,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final slotWidth = slots.length > 7 ? 38.w : 46.w;

    return ShakeableWrapper(
      shakeCount: shakeCount,
      offset: 5.0,
      duration: const Duration(milliseconds: 240),
      child: Container(
        key: const Key('speed_spelling_slots_board'),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: isAnswered
                ? (isCorrect == true
                      ? AppColors.emerald500
                      : AppColors.gameIncorrect)
                : (isDark ? AppColors.slate700 : AppColors.slate200),
            width: isAnswered ? 1.8 : 1.2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6.w,
              runSpacing: 8.h,
              children: List.generate(slots.length, (i) {
                final char = slots[i];
                final isHintLocked = lockedHintIndices.contains(i);
                final isActive =
                    !isAnswered && !isHintLocked && activeSlotIndex == i;
                final isSlotMatch =
                    isAnswered &&
                    i < targetWord.length &&
                    char == targetWord[i];

                Color borderColor;
                Color fillColor;
                Color textColor;

                final categoryInk = isDark
                    ? CategoryColors.accessibleAccent(
                        CategoryColors.eliteMastery,
                        isDark: true,
                      )
                    : CategoryColors.eliteMasteryDark;
                if (isAnswered) {
                  borderColor = isSlotMatch
                      ? AppColors.emerald500
                      : CategoryColors.eliteMastery;
                  fillColor = isSlotMatch
                      ? AppColors.emerald500.withValues(alpha: 0.14)
                      : CategoryColors.eliteMastery.withValues(alpha: 0.14);
                  textColor = isSlotMatch ? AppColors.emerald500 : categoryInk;
                } else if (isHintLocked) {
                  borderColor = CategoryColors.eliteMastery;
                  fillColor = CategoryColors.eliteMastery.withValues(
                    alpha: isDark ? 0.18 : 0.14,
                  );
                  textColor = categoryInk;
                } else if (isActive) {
                  borderColor = primaryColor;
                  fillColor = primaryColor.withValues(
                    alpha: isDark ? 0.16 : 0.08,
                  );
                  textColor = isDark ? Colors.white : AppColors.slate900;
                } else {
                  borderColor = char.isNotEmpty
                      ? primaryColor.withValues(alpha: 0.5)
                      : (isDark ? AppColors.slate700 : AppColors.slate300);
                  fillColor = isDark ? AppColors.slate800 : AppColors.slate50;
                  textColor = isDark ? Colors.white : AppColors.slate900;
                }

                return Semantics(
                  button: !isAnswered && !isHintLocked,
                  label: isHintLocked
                      ? 'Hint letter ${char.toUpperCase()}'
                      : 'Slot ${i + 1}: ${char.isEmpty ? "empty" : char}',
                  child: ScaleButton(
                    key: Key('speed_spelling_slot_$i'),
                    onTap: (isAnswered || isHintLocked)
                        ? null
                        : () => onTapSlot(i),
                    child: Container(
                      width: slotWidth,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 48,
                      ),
                      padding: EdgeInsets.symmetric(vertical: 10.h),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: fillColor,
                        borderRadius: BorderRadius.circular(11.r),
                        border: Border.all(
                          color: borderColor,
                          width: isActive || isHintLocked || isAnswered
                              ? 2
                              : 1.2,
                        ),
                      ),
                      child: Text(
                        char.isEmpty ? '•' : char.toUpperCase(),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w700,
                          color: char.isEmpty
                              ? (isDark
                                    ? AppColors.slate500
                                    : AppColors.slate400)
                              : textColor,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            if (isAnswered && isCorrect == false && targetWord.isNotEmpty) ...[
              SizedBox(height: 8.h),
              Builder(
                builder: (context) {
                  var matched = 0;
                  for (
                    var i = 0;
                    i < slots.length && i < targetWord.length;
                    i++
                  ) {
                    if (slots[i] == targetWord[i]) matched++;
                  }
                  return Text(
                    '$matched/${targetWord.length} letters right — fix the yellow ones',
                    key: const Key('speed_spelling_retry_match_hint'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? CategoryColors.accessibleAccent(
                              CategoryColors.eliteMastery,
                              isDark: true,
                            )
                          : CategoryColors.eliteMasteryDark,
                    ),
                  );
                },
              ),
            ],
            SizedBox(height: 10.h),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10.w,
              runSpacing: 8.h,
              children: [
                Opacity(
                  opacity: (hasUnlockedInput && !isAnswered) ? 1.0 : 0.35,
                  child: _MiniControlButton(
                    key: const Key('speed_spelling_backspace_button'),
                    icon: Icons.backspace_rounded,
                    label: 'Delete',
                    enabled: hasUnlockedInput && !isAnswered,
                    isDark: isDark,
                    onTap: onBackspace,
                    onLongPress: onClear,
                  ),
                ),
                Opacity(
                  opacity: (hasUnlockedInput && !isAnswered) ? 1.0 : 0.35,
                  child: _MiniControlButton(
                    key: const Key('speed_spelling_clear_button'),
                    icon: Icons.refresh_rounded,
                    label: 'Clear',
                    enabled: hasUnlockedInput && !isAnswered,
                    isDark: isDark,
                    onTap: onClear,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _MiniControlButton({
    super.key,
    required this.icon,
    required this.label,
    required this.enabled,
    required this.isDark,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: enabled,
      enabled: enabled,
      label: label,
      child: ScaleButton(
        onTap: enabled ? onTap : null,
        onLongPress: enabled ? onLongPress : null,
        debounceDuration: Duration.zero,
        child: Container(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          padding: EdgeInsets.symmetric(horizontal: 12.w),
          decoration: BoxDecoration(
            color: isDark ? AppColors.slate800 : AppColors.slate100,
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(
              color: isDark ? AppColors.slate700 : AppColors.slate200,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16.sp,
                color: isDark ? AppColors.slate300 : AppColors.slate700,
              ),
              SizedBox(width: 6.w),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.slate300 : AppColors.slate700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
