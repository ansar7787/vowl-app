import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/collocations/data/collocations_phase_models.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_translatable_area.dart';

/// Selector pills showing each repair target's status inside Practice cards.
class CollocationPracticeSpotChips extends StatelessWidget {
  final CollocationPracticeItem item;
  final int? activeRepairIndex;
  final Set<int> spottedSlots;
  final Set<int> repairedSlots;
  final bool isDark;
  final ValueChanged<int> onSelectSlot;

  const CollocationPracticeSpotChips({
    super.key,
    required this.item,
    required this.activeRepairIndex,
    required this.spottedSlots,
    required this.repairedSlots,
    required this.isDark,
    required this.onSelectSlot,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8.w,
      runSpacing: 8.h,
      children: [
        for (int i = 0; i < item.repairs.length; i++)
          Semantics(
            button: true,
            label: repairedSlots.contains(i)
                ? 'Fixed ${item.repairs[i].polishedPhrase}'
                : 'Part ${i + 1}',
            child: ScaleButton(
              debounceDuration: const Duration(milliseconds: 120),
              onTap:
                  repairedSlots.contains(i) ||
                      (item.spotFirst && !spottedSlots.contains(i))
                  ? null
                  : () => onSelectSlot(i),
              child: Container(
                constraints: BoxConstraints(minHeight: 44.h, maxWidth: 260.w),
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: repairedSlots.contains(i)
                      ? AppColors.emerald500.withValues(alpha: 0.14)
                      : activeRepairIndex == i
                      ? Colors.amber.withValues(alpha: 0.2)
                      : (isDark ? AppColors.slate800 : AppColors.slate100),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: repairedSlots.contains(i)
                        ? AppColors.emerald500
                        : activeRepairIndex == i
                        ? Colors.amber.shade600
                        : Colors.transparent,
                    width: 1.4,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      repairedSlots.contains(i)
                          ? Icons.check_circle_rounded
                          : (item.spotFirst && !spottedSlots.contains(i)
                                ? Icons.search_rounded
                                : Icons.edit_rounded),
                      size: 15.r,
                      color: repairedSlots.contains(i)
                          ? AppColors.emerald500
                          : Colors.amber.shade700,
                    ),
                    SizedBox(width: 6.w),
                    Flexible(
                      child: Text(
                        repairedSlots.contains(i)
                            ? item.repairs[i].polishedPhrase
                            : (item.spotFirst && !spottedSlots.contains(i)
                                  ? context.tr(
                                      'collocations_ui.find_error_chip',
                                      args: ['${i + 1}'],
                                      fallback: 'Find ${i + 1}',
                                    )
                                  : context.tr(
                                      'collocations_ui.fix_spot',
                                      args: ['${i + 1}'],
                                      fallback: 'Fix ${i + 1}',
                                    )),
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: repairedSlots.contains(i)
                              ? AppColors.emerald500
                              : (isDark ? Colors.white : AppColors.slate900),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Translatable hint banner shown above the Practice message when unlocked.
class CollocationPracticeHintBanner extends StatelessWidget {
  final String hint;
  final bool isDark;

  const CollocationPracticeHintBanner({
    super.key,
    required this.hint,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isDark ? Colors.amber.shade200 : Colors.amber.shade900;
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.45)),
      ),
      child: CollocationTranslatableArea(
        textToTranslate: hint,
        primaryColor: accent,
        buttonSize: 17,
        bannerMargin: EdgeInsets.only(top: 8.h),
        builder: (context, translateAction, translatedBanner) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lightbulb_rounded,
                    color: Colors.amber.shade600,
                    size: 18.r,
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      hint,
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? Colors.amber.shade100
                            : Colors.amber.shade900,
                      ),
                    ),
                  ),
                  SizedBox(width: 6.w),
                  translateAction,
                ],
              ),
              ?translatedBanner,
            ],
          );
        },
      ),
    );
  }
}
