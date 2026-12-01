import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/collocations/data/collocations_phase_models.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_message_polish_parts.dart';

/// Interactive "Native Message Polish" card for the Collocations Practice phase.
class CollocationMessagePolishCard extends StatelessWidget {
  final CollocationPracticeItem item;
  final int? activeRepairIndex;
  final Set<int> repairedSlots;
  final String? trapFeedback;
  final String? wrongChoiceTried;
  final String? ruleTipBanner;
  final bool hintVisible;
  final int shakeCount;
  final bool isDrillComplete;
  final ValueChanged<int> onSelectSlot;
  final ValueChanged<String> onChooseAnchor;
  final VoidCallback onSpeakFullMessage;

  const CollocationMessagePolishCard({
    super.key,
    required this.item,
    required this.activeRepairIndex,
    required this.repairedSlots,
    required this.trapFeedback,
    required this.wrongChoiceTried,
    required this.ruleTipBanner,
    required this.hintVisible,
    required this.shakeCount,
    required this.isDrillComplete,
    required this.onSelectSlot,
    required this.onChooseAnchor,
    required this.onSpeakFullMessage,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final activeTarget =
        (activeRepairIndex != null &&
            activeRepairIndex! >= 0 &&
            activeRepairIndex! < item.repairs.length)
        ? item.repairs[activeRepairIndex!]
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hintVisible && item.hint.isNotEmpty) ...[
          Container(
            margin: EdgeInsets.only(bottom: 12.h),
            padding: EdgeInsets.all(12.r),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: isDark ? 0.18 : 0.12),
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(color: Colors.amber.withValues(alpha: 0.45)),
            ),
            child: Row(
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
                    item.hint,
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
              ],
            ),
          ),
        ],
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(16.r),
          decoration: BoxDecoration(
            color: isDark ? AppColors.slate900 : Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(6.r),
              topRight: Radius.circular(16.r),
              bottomLeft: Radius.circular(16.r),
              bottomRight: Radius.circular(16.r),
            ),
            border: Border.all(
              color:
                  (isDrillComplete
                          ? AppColors.emerald500
                          : Colors.amber.shade600)
                      .withValues(alpha: 0.4),
              width: isDrillComplete ? 1.5 : 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8.w,
                runSpacing: 6.h,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.slate800 : AppColors.slate100,
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      '${item.topicEmoji} ${item.senderRole} • ${item.cefr}',
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : AppColors.slate800,
                      ),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color:
                          (isDrillComplete
                                  ? AppColors.emerald500
                                  : Colors.amber.shade600)
                              .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      isDrillComplete
                          ? context.tr(
                              'collocations_ui.polished_done',
                              fallback: 'All fixed ✓',
                            )
                          : context.tr(
                              'collocations_ui.fixed_count',
                              args: [
                                '${repairedSlots.length}',
                                '${item.repairs.length}',
                              ],
                              fallback:
                                  '${repairedSlots.length}/${item.repairs.length} fixed',
                            ),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: isDrillComplete
                            ? AppColors.emerald500
                            : (isDark
                                  ? Colors.amber.shade200
                                  : Colors.amber.shade900),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 14.h),
              Text.rich(
                TextSpan(
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 16.sp,
                    height: 1.55,
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.white : AppColors.slate900,
                  ),
                  children: [
                    for (int i = 0; i < item.repairs.length; i++) ...[
                      TextSpan(text: item.repairs[i].prefixText),
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: CollocationInlinePhraseChip(
                          label: repairedSlots.contains(i)
                              ? item.repairs[i].polishedPhrase
                              : item.repairs[i].flawedPhrase,
                          isFixed: repairedSlots.contains(i),
                          isActive: activeRepairIndex == i,
                          isDark: isDark,
                          onTap: () => onSelectSlot(i),
                        ),
                      ),
                      TextSpan(text: item.repairs[i].suffixText),
                    ],
                  ],
                ),
              ),
              SizedBox(height: 14.h),
              Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: [
                  for (int i = 0; i < item.repairs.length; i++)
                    Semantics(
                      button: true,
                      label:
                          'Spot ${i + 1}: ${repairedSlots.contains(i) ? item.repairs[i].polishedPhrase : item.repairs[i].flawedPhrase}',
                      child: ScaleButton(
                        debounceDuration: const Duration(milliseconds: 120),
                        onTap: repairedSlots.contains(i)
                            ? null
                            : () => onSelectSlot(i),
                        child: Container(
                          constraints: BoxConstraints(
                            minHeight: 48.h,
                            maxWidth: 260.w,
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: 12.w,
                            vertical: 10.h,
                          ),
                          decoration: BoxDecoration(
                            color: repairedSlots.contains(i)
                                ? AppColors.emerald500.withValues(alpha: 0.14)
                                : activeRepairIndex == i
                                ? Colors.amber.withValues(alpha: 0.2)
                                : (isDark
                                      ? AppColors.slate800
                                      : AppColors.slate100),
                            borderRadius: BorderRadius.circular(12.r),
                            border: Border.all(
                              color: repairedSlots.contains(i)
                                  ? AppColors.emerald500
                                  : activeRepairIndex == i
                                  ? Colors.amber.shade600
                                  : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                repairedSlots.contains(i)
                                    ? Icons.check_circle_rounded
                                    : Icons.edit_rounded,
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
                                      : context.tr(
                                          'collocations_ui.fix_spot',
                                          args: ['${i + 1}'],
                                          fallback: 'Fix ${i + 1}',
                                        ),
                                  softWrap: true,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 13.sp,
                                    fontWeight: FontWeight.w600,
                                    color: repairedSlots.contains(i)
                                        ? AppColors.emerald500
                                        : (isDark
                                              ? Colors.white
                                              : AppColors.slate900),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(height: 14.h),
        if (activeTarget != null && !isDrillComplete)
          CollocationQuickSwapBar(
            target: activeTarget,
            wrongChoiceTried: wrongChoiceTried,
            shakeCount: shakeCount,
            isDark: isDark,
            onChooseAnchor: onChooseAnchor,
          ),
        if (trapFeedback != null) ...[
          SizedBox(height: 12.h),
          CollocationCoachingBanner(
            text: trapFeedback!,
            isPositive: false,
            isDark: isDark,
            reduceMotion: reduceMotion,
          ),
        ] else if (ruleTipBanner != null) ...[
          SizedBox(height: 12.h),
          CollocationCoachingBanner(
            text: ruleTipBanner!,
            isPositive: true,
            isDark: isDark,
            reduceMotion: reduceMotion,
          ),
        ],
        if (isDrillComplete) ...[
          SizedBox(height: 14.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: AppColors.emerald500.withValues(
                alpha: isDark ? 0.16 : 0.1,
              ),
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(
                color: AppColors.emerald500.withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              children: [
                TtsSpeakerButtonWidget(
                  text: item.textToSpeak.isNotEmpty
                      ? item.textToSpeak
                      : item.fullPolishedMessage,
                  color: AppColors.emerald500,
                  size: 36.r,
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: ScaleButton(
                    debounceDuration: const Duration(milliseconds: 120),
                    onTap: onSpeakFullMessage,
                    child: Text(
                      context.tr(
                        'collocations_ui.message_polished_hint',
                        fallback:
                            'Sounds natural! Tap to hear the full message.',
                      ),
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppColors.emerald400
                            : AppColors.emerald600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
