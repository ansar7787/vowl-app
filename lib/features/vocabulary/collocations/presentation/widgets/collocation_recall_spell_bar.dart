import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/shakeable_wrapper.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/collocations/data/collocations_phase_models.dart';

/// Active first-letter spelling recall bar for higher-challenge Practice slots.
class CollocationRecallSpellBar extends StatelessWidget {
  final CollocationRepairTarget target;
  final String draft;
  final List<String> letterBank;
  final int shakeCount;
  final bool isDark;
  final ValueChanged<String> onTapLetter;
  final VoidCallback onBackspace;
  final VoidCallback onShowChoices;

  const CollocationRecallSpellBar({
    super.key,
    required this.target,
    required this.draft,
    required this.letterBank,
    required this.shakeCount,
    required this.isDark,
    required this.onTapLetter,
    required this.onBackspace,
    required this.onShowChoices,
  });

  @override
  Widget build(BuildContext context) {
    final expectedLen = target.correctAnchor.trim().length;
    final accent = Colors.amber.shade700;

    return ShakeableWrapper(
      shakeCount: shakeCount,
      offset: 4,
      duration: const Duration(milliseconds: 280),
      child: Container(
        padding: EdgeInsets.all(16.r),
        decoration: BoxDecoration(
          color: isDark ? AppColors.slate900 : Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: isDark ? AppColors.slate800 : AppColors.slate200,
            width: 1.2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr(
                'collocations_ui.spell_prompt',
                args: [target.flawedPhrase],
                fallback: 'Spell the right word for "${target.flawedPhrase}"',
              ),
              textAlign: TextAlign.center,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.slate300 : AppColors.slate600,
              ),
            ),
            SizedBox(height: 12.h),
            Wrap(
              spacing: 6.w,
              runSpacing: 6.h,
              alignment: WrapAlignment.center,
              children: List.generate(expectedLen, (i) {
                final hasChar = i < draft.length;
                final isStarter = i == 0;
                return Container(
                  width: 30.w,
                  height: 36.h,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isStarter
                        ? accent.withValues(alpha: 0.16)
                        : (hasChar
                              ? AppColors.indigo500.withValues(alpha: 0.14)
                              : (isDark
                                    ? AppColors.slate800
                                    : AppColors.slate100)),
                    borderRadius: BorderRadius.circular(8.r),
                    border: Border.all(
                      color: isStarter
                          ? accent
                          : (hasChar
                                ? AppColors.indigo500
                                : (isDark
                                      ? AppColors.slate700
                                      : AppColors.slate300)),
                    ),
                  ),
                  child: Text(
                    hasChar ? draft[i] : '_',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: isStarter
                          ? (isDark
                                ? Colors.amber.shade200
                                : Colors.amber.shade900)
                          : (isDark ? Colors.white : AppColors.slate900),
                    ),
                  ),
                );
              }),
            ),
            SizedBox(height: 12.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              alignment: WrapAlignment.center,
              children: [
                for (final ch in letterBank)
                  Semantics(
                    button: true,
                    label: 'Letter $ch',
                    child: ScaleButton(
                      debounceDuration: const Duration(milliseconds: 120),
                      onTap: () => onTapLetter(ch),
                      child: Container(
                        width: 42.w,
                        height: 44.h,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.slate800
                              : AppColors.slate100,
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: isDark
                                ? AppColors.slate700
                                : AppColors.slate300,
                            width: 1.3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  (isDark
                                          ? AppColors.slate700
                                          : AppColors.slate300)
                                      .withValues(alpha: 0.5),
                              offset: const Offset(0, 2),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: Text(
                          ch,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : AppColors.slate900,
                          ),
                        ),
                      ),
                    ),
                  ),
                Semantics(
                  button: true,
                  label: 'Backspace',
                  child: ScaleButton(
                    debounceDuration: const Duration(milliseconds: 120),
                    onTap: onBackspace,
                    child: Container(
                      width: 46.w,
                      height: 44.h,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.slate800 : AppColors.slate200,
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Icon(
                        Icons.backspace_outlined,
                        size: 18.r,
                        color: isDark ? AppColors.slate200 : AppColors.slate700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            Center(
              child: TextButton(
                onPressed: onShowChoices,
                child: Text(
                  context.tr(
                    'collocations_ui.show_choices',
                    fallback: 'Need a hint? Show choices',
                  ),
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.indigo500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
