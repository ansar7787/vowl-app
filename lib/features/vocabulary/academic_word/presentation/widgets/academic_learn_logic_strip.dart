import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/features/vocabulary/academic_word/academic_word_constants.dart';
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_models.dart';
import 'package:vowl/features/vocabulary/academic_word/presentation/widgets/academic_word_callout_banner.dart';

/// Header hero card + interactive 3-part semantic Logic Strip for Learn.
class AcademicLearnLogicStrip extends StatelessWidget {
  final AcademicLearnItem item;
  final Color primaryColor;
  final int activeStripSlot;
  final int? speakingSyllable;
  final ValueChanged<int> onSlotSelected;
  final VoidCallback onSpeakWord;
  final ValueChanged<int> onSpeakSyllable;
  final bool isWeakTarget;
  final bool hideWordForRecall;
  final VoidCallback? onToggleHideWord;

  const AcademicLearnLogicStrip({
    super.key,
    required this.item,
    required this.primaryColor,
    required this.activeStripSlot,
    required this.speakingSyllable,
    required this.onSlotSelected,
    required this.onSpeakWord,
    required this.onSpeakSyllable,
    this.isWeakTarget = false,
    this.hideWordForRecall = false,
    this.onToggleHideWord,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        VowlMotion.lowAnimationModeOverride.value;

    final strip = item.logicStrip;
    final maskedAction = hideWordForRecall
        ? strip.action.replaceAll(
            RegExp('\\b${RegExp.escape(item.word)}\\b', caseSensitive: false),
            '_____',
          )
        : strip.action;
    final slotTitles = [strip.subject, maskedAction, strip.target];
    final slotRoles = [strip.subjectRole, strip.actionRole, strip.targetRole];
    const slotLabels = [
      '1. WHO / WHAT',
      '2. ACADEMIC TERM',
      '3. TARGET / LINK',
    ];

    final heroCard = Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: AcademicWordPalette.cardSurface(isDark),
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: primaryColor.withValues(alpha: isDark ? 0.35 : 0.25),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8.w,
                  runSpacing: 6.h,
                  children: [
                    AcademicWordBadgePill(
                      label:
                          '${item.cefr} • ${item.academicField.toUpperCase()}',
                      color: primaryColor,
                    ),
                    AcademicWordBadgePill(
                      label: item.partOfSpeech.toUpperCase(),
                      color: AcademicWordPalette.infoIndigo,
                    ),
                    if (isWeakTarget)
                      const AcademicWordBadgePill(
                        label: 'REVIEW TARGET',
                        color: AcademicWordPalette.flawRose,
                      ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              if (onToggleHideWord != null) ...[
                Semantics(
                  button: true,
                  label: hideWordForRecall
                      ? 'Show word'
                      : 'Hide word to test recall',
                  child: ScaleButton(
                    key: const Key('academic_learn_hide_word_btn'),
                    debounceDuration: const Duration(milliseconds: 120),
                    onTap: onToggleHideWord,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: AcademicWordConstants.minTouchTarget,
                        minHeight: AcademicWordConstants.minTouchTarget,
                      ),
                      decoration: BoxDecoration(
                        color: AcademicWordPalette.cardSubSurface(isDark),
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Icon(
                        hideWordForRecall
                            ? Icons.visibility_rounded
                            : Icons.visibility_off_rounded,
                        color: AcademicWordPalette.secondaryText(isDark),
                        size: 20.r,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 6.w),
              ],
              Semantics(
                button: true,
                label: 'Hear pronunciation of ${item.word}',
                child: ScaleButton(
                  key: const Key('academic_learn_speak_word_btn'),
                  debounceDuration: const Duration(milliseconds: 120),
                  onTap: onSpeakWord,
                  child: Container(
                    constraints: BoxConstraints(
                      minWidth: AcademicWordConstants.minTouchTarget,
                      minHeight: AcademicWordConstants.minTouchTarget,
                    ),
                    padding: EdgeInsets.symmetric(horizontal: 12.w),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(
                        alpha: isDark ? 0.2 : 0.12,
                      ),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Icon(
                      Icons.volume_up_rounded,
                      color: primaryColor,
                      size: 22.r,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Text(
            hideWordForRecall ? '_____' : item.word,
            key: const Key('academic_learn_word_title'),
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 28.sp,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
              color: AcademicWordPalette.primaryText(isDark),
            ),
          ),
          if (item.phonetic.isNotEmpty) ...[
            SizedBox(height: 2.h),
            Text(
              item.phonetic,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.5.sp,
                fontWeight: FontWeight.w500,
                color: AcademicWordPalette.secondaryText(isDark),
              ),
            ),
          ],
          SizedBox(height: 10.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: List.generate(item.syllables.length, (i) {
              final isStressed = i == item.stressIndex;
              final isSpeaking = speakingSyllable == i;
              return Semantics(
                button: true,
                label: 'Hear syllable ${item.syllables[i]}',
                child: ScaleButton(
                  key: Key('academic_learn_syllable_$i'),
                  debounceDuration: const Duration(milliseconds: 120),
                  onTap: () => onSpeakSyllable(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    constraints: BoxConstraints(
                      minHeight: AcademicWordConstants.minTouchTarget,
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 10.h,
                    ),
                    decoration: BoxDecoration(
                      color: isSpeaking
                          ? primaryColor
                          : (isStressed
                                ? primaryColor.withValues(
                                    alpha: isDark ? 0.22 : 0.12,
                                  )
                                : AcademicWordPalette.cardSubSurface(isDark)),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: isStressed || isSpeaking
                            ? primaryColor
                            : AcademicWordPalette.cardBorder(isDark),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isStressed) ...[
                          Icon(
                            Icons.graphic_eq_rounded,
                            size: 14.r,
                            color: isSpeaking ? Colors.white : primaryColor,
                          ),
                          SizedBox(width: 4.w),
                        ],
                        Text(
                          item.syllables[i],
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 13.5.sp,
                            fontWeight: isStressed
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: isSpeaking
                                ? Colors.white
                                : (isStressed
                                      ? primaryColor
                                      : AcademicWordPalette.primaryText(
                                          isDark,
                                        )),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
          SizedBox(height: 16.h),
          Text(
            'TAP EACH BLOCK TO SEE HOW IT WORKS IN AN ARGUMENT:',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 11.sp,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: AcademicWordPalette.secondaryText(isDark),
            ),
          ),
          SizedBox(height: 8.h),
          Column(
            children: List.generate(3, (slot) {
              final isSelected = activeStripSlot == slot;
              final isCoreWord = slot == 1;
              return Padding(
                padding: EdgeInsets.only(bottom: slot < 2 ? 8.h : 0),
                child: Semantics(
                  button: true,
                  selected: isSelected,
                  label: '${slotLabels[slot]}: ${slotTitles[slot]}',
                  child: ScaleButton(
                    key: Key('academic_learn_strip_slot_$slot'),
                    debounceDuration: const Duration(milliseconds: 120),
                    onTap: () => onSlotSelected(slot),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: double.infinity,
                      constraints: BoxConstraints(
                        minHeight: AcademicWordConstants.minTouchTarget,
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 10.h,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? primaryColor.withValues(
                                alpha: isDark ? 0.22 : 0.11,
                              )
                            : AcademicWordPalette.cardSubSurface(isDark),
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: isSelected
                              ? primaryColor
                              : AcademicWordPalette.cardBorder(isDark),
                          width: isSelected ? 1.6 : 1.0,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  slotLabels[slot],
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 10.sp,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                    color: isSelected
                                        ? primaryColor
                                        : AcademicWordPalette.secondaryText(
                                            isDark,
                                          ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 6.w),
                              Icon(
                                isSelected
                                    ? Icons.volume_up_rounded
                                    : Icons.touch_app_rounded,
                                size: 15.r,
                                color: isSelected
                                    ? primaryColor
                                    : AcademicWordPalette.secondaryText(isDark),
                              ),
                            ],
                          ),
                          SizedBox(height: 3.h),
                          Text(
                            slotTitles[slot],
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: isCoreWord ? 16.sp : 14.5.sp,
                              fontWeight: isCoreWord
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: AcademicWordPalette.primaryText(isDark),
                            ),
                          ),
                          if (isSelected) ...[
                            SizedBox(height: 4.h),
                            Text(
                              'Role: ${slotRoles[slot]}',
                              key: Key('academic_learn_strip_role_$slot'),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 12.5.sp,
                                fontWeight: FontWeight.w600,
                                color: primaryColor,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );

    if (reduceMotion) return heroCard;
    return heroCard
        .animate()
        .fadeIn(duration: 280.ms)
        .slideY(
          begin: 0.04,
          end: 0,
          duration: 280.ms,
          curve: Curves.easeOutCubic,
        );
  }
}
