import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/presentation/widgets/tts_speaker_button_widget.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/collocations/data/collocations_phase_models.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_message_polish_parts.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_practice_spot_chips.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_recall_spell_bar.dart';
import 'package:vowl/features/vocabulary/collocations/presentation/widgets/collocation_translatable_area.dart';

/// Interactive Practice card supporting highlighted swaps, Spot-the-Mistake, and spelling recall.
class CollocationMessagePolishCard extends StatelessWidget {
  final CollocationPracticeItem item;
  final int? activeRepairIndex;
  final Set<int> spottedSlots;
  final Set<int> repairedSlots;
  final String? trapFeedback;
  final String? wrongChoiceTried;
  final String? ruleTipBanner;
  final bool hintVisible;
  final int shakeCount;
  final bool isDrillComplete;
  final String recallDraft;
  final List<String> recallLetterBank;
  final bool recallFallbackToChoices;
  final ValueChanged<int> onSelectSlot;
  final ValueChanged<String> onChooseAnchor;
  final VoidCallback onSpeakFullMessage;
  final VoidCallback? onTapNaturalSegment;
  final ValueChanged<String>? onTapRecallLetter;
  final VoidCallback? onBackspaceRecall;
  final VoidCallback? onUseChoiceFallback;

  const CollocationMessagePolishCard({
    super.key,
    required this.item,
    required this.activeRepairIndex,
    this.spottedSlots = const {},
    required this.repairedSlots,
    required this.trapFeedback,
    required this.wrongChoiceTried,
    required this.ruleTipBanner,
    required this.hintVisible,
    required this.shakeCount,
    required this.isDrillComplete,
    this.recallDraft = '',
    this.recallLetterBank = const [],
    this.recallFallbackToChoices = false,
    required this.onSelectSlot,
    required this.onChooseAnchor,
    required this.onSpeakFullMessage,
    this.onTapNaturalSegment,
    this.onTapRecallLetter,
    this.onBackspaceRecall,
    this.onUseChoiceFallback,
  });

  String _buildMessageForTranslation() {
    if (isDrillComplete) {
      return item.textToSpeak.isNotEmpty
          ? item.textToSpeak
          : item.fullPolishedMessage;
    }
    if (item.repairs.isEmpty) return item.fullPolishedMessage;
    final buf = StringBuffer();
    for (int i = 0; i < item.repairs.length; i++) {
      final slot = item.repairs[i];
      buf.write(slot.prefixText);
      buf.write(
        repairedSlots.contains(i) ? slot.polishedPhrase : slot.flawedPhrase,
      );
      buf.write(slot.suffixText);
    }
    final built = buf.toString().trim();
    return built.isNotEmpty ? built : item.fullPolishedMessage;
  }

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
    final messageForTranslation = _buildMessageForTranslation();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hintVisible && item.hint.isNotEmpty)
          CollocationPracticeHintBanner(hint: item.hint, isDark: isDark),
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
          child: CollocationTranslatableArea(
            textToTranslate: messageForTranslation,
            resetKey: item.id,
            primaryColor: isDrillComplete
                ? AppColors.emerald600
                : (isDark ? AppColors.amber400 : AppColors.amber900),
            buttonSize: 17,
            bannerMargin: EdgeInsets.only(top: 12.h),
            builder: (context, translateAction, translatedBanner) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 8.w,
                          runSpacing: 6.h,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10.w,
                                vertical: 5.h,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.slate800
                                    : AppColors.slate100,
                                borderRadius: BorderRadius.circular(8.r),
                              ),
                              child: Text(
                                '${item.topicEmoji} ${item.senderRole} • ${item.cefr}',
                                softWrap: true,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? Colors.white
                                      : AppColors.slate800,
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
                      ),
                      SizedBox(width: 6.w),
                      translateAction,
                    ],
                  ),
                  SizedBox(height: 14.h),
                  CollocationInteractiveMessageBody(
                    item: item,
                    activeRepairIndex: activeRepairIndex,
                    spottedSlots: spottedSlots,
                    repairedSlots: repairedSlots,
                    isDark: isDark,
                    onSelectSlot: onSelectSlot,
                    onTapNaturalSegment: onTapNaturalSegment,
                  ),
                  ?translatedBanner,
                  SizedBox(height: 14.h),
                  CollocationPracticeSpotChips(
                    item: item,
                    activeRepairIndex: activeRepairIndex,
                    spottedSlots: spottedSlots,
                    repairedSlots: repairedSlots,
                    isDark: isDark,
                    onSelectSlot: onSelectSlot,
                  ),
                ],
              );
            },
          ),
        ),
        SizedBox(height: 14.h),
        if (activeTarget != null && !isDrillComplete)
          (activeTarget.isRecallSlot &&
                  !recallFallbackToChoices &&
                  recallLetterBank.isNotEmpty &&
                  onTapRecallLetter != null &&
                  onBackspaceRecall != null &&
                  onUseChoiceFallback != null)
              ? CollocationRecallSpellBar(
                  target: activeTarget,
                  draft: recallDraft,
                  letterBank: recallLetterBank,
                  shakeCount: shakeCount,
                  isDark: isDark,
                  onTapLetter: onTapRecallLetter!,
                  onBackspace: onBackspaceRecall!,
                  onShowChoices: onUseChoiceFallback!,
                )
              : CollocationQuickSwapBar(
                  target: activeTarget,
                  wrongChoiceTried: wrongChoiceTried,
                  shakeCount: shakeCount,
                  isDark: isDark,
                  onChooseAnchor: onChooseAnchor,
                )
        else if (item.spotFirst && activeTarget == null && !isDrillComplete)
          Container(
            padding: EdgeInsets.all(14.r),
            decoration: BoxDecoration(
              color: isDark ? AppColors.slate900 : Colors.white,
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(
                color: isDark ? AppColors.slate800 : AppColors.slate200,
                width: 1.2,
              ),
            ),
            child: Text(
              context.tr(
                'collocations_ui.spot_mistake_hint',
                fallback:
                    'Tap the awkward phrases in the message above to fix them.',
              ),
              textAlign: TextAlign.center,
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.5.sp,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.slate200 : AppColors.slate700,
              ),
            ),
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
