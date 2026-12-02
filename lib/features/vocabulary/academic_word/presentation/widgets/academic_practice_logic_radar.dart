import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/vowl_motion.dart';
import 'package:vowl/features/vocabulary/academic_word/academic_word_constants.dart';
import 'package:vowl/features/vocabulary/academic_word/data/models/academic_word_phase_models.dart';

/// Mode 3: Logic Error Radar where learners tap the contradictory word inside an abstract, then repair it.
class AcademicPracticeLogicRadar extends StatelessWidget {
  final LogicRadarExercise exercise;
  final Color primaryColor;
  final int? tappedTokenIndex;
  final bool flawSpotted;
  final String? selectedRepair;
  final bool hasChecked;
  final bool isCorrect;
  final ValueChanged<int> onTokenTap;
  final ValueChanged<String> onRepairTap;
  final VoidCallback? onSpeakRepaired;

  const AcademicPracticeLogicRadar({
    super.key,
    required this.exercise,
    required this.primaryColor,
    required this.tappedTokenIndex,
    required this.flawSpotted,
    required this.selectedRepair,
    required this.hasChecked,
    required this.isCorrect,
    required this.onTokenTap,
    required this.onRepairTap,
    this.onSpeakRepaired,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        VowlMotion.lowAnimationModeOverride.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'LOGIC ERROR RADAR',
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 10.5.sp,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.9,
            color: primaryColor,
          ),
        ),
        SizedBox(height: 6.h),
        Text(
          exercise.question,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 16.sp,
            fontWeight: FontWeight.w700,
            height: 1.35,
            color: AcademicWordPalette.primaryText(isDark),
          ),
        ),
        SizedBox(height: 8.h),
        Text(
          flawSpotted
              ? '1. FLAW SPOTTED • NOW PICK THE LOGICAL REPAIR BELOW'
              : '1. TAP THE ONE CONTRADICTORY WORD INSIDE THE REPORT:',
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 10.5.sp,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
            color: flawSpotted
                ? AcademicWordPalette.validEmerald
                : AcademicWordPalette.secondaryText(isDark),
          ),
        ),
        SizedBox(height: 10.h),
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(14.r),
          decoration: BoxDecoration(
            color: AcademicWordPalette.cardSurface(isDark),
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(
              color: flawSpotted
                  ? AcademicWordPalette.validEmerald.withValues(alpha: 0.6)
                  : AcademicWordPalette.cardBorder(isDark),
              width: 1.5,
            ),
          ),
          child: Wrap(
            spacing: 6.w,
            runSpacing: 8.h,
            children: List.generate(exercise.tokens.length, (i) {
              final token = exercise.tokens[i];
              final isSpottedFlaw = flawSpotted && token.isFlawed;
              final isWrongTap = !flawSpotted && tappedTokenIndex == i;

              final displayText = (isSpottedFlaw && selectedRepair != null)
                  ? selectedRepair!
                  : token.text;

              var chipBg = AcademicWordPalette.cardSubSurface(isDark);
              var chipBorder = AcademicWordPalette.cardBorder(isDark);
              var textColor = AcademicWordPalette.primaryText(isDark);

              if (isSpottedFlaw) {
                if (selectedRepair != null) {
                  final patchColor = hasChecked
                      ? (isCorrect
                            ? AcademicWordPalette.validEmerald
                            : AcademicWordPalette.flawRose)
                      : primaryColor;
                  chipBg = patchColor.withValues(alpha: isDark ? 0.24 : 0.14);
                  chipBorder = patchColor;
                  textColor = patchColor;
                } else {
                  chipBg = AcademicWordPalette.flawRose.withValues(
                    alpha: isDark ? 0.22 : 0.12,
                  );
                  chipBorder = AcademicWordPalette.flawRose;
                  textColor = AcademicWordPalette.flawRose;
                }
              } else if (isWrongTap) {
                chipBg = AcademicWordPalette.cautionAmber.withValues(
                  alpha: isDark ? 0.22 : 0.14,
                );
                chipBorder = AcademicWordPalette.cautionAmber;
              } else if (token.isAcademic) {
                chipBorder = primaryColor.withValues(alpha: 0.55);
              }

              return ScaleButton(
                key: Key('practice_radar_token_$i'),
                debounceDuration: const Duration(milliseconds: 120),
                onTap: () => onTokenTap(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  constraints: BoxConstraints(
                    minHeight: AcademicWordConstants.minTouchTarget,
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: chipBg,
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(
                      color: chipBorder,
                      width: isSpottedFlaw ? 1.8 : 1.1,
                    ),
                  ),
                  child: Text(
                    displayText,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 14.5.sp,
                      fontWeight: (token.isAcademic || isSpottedFlaw)
                          ? FontWeight.w800
                          : FontWeight.w500,
                      decoration: (isSpottedFlaw && selectedRepair == null)
                          ? TextDecoration.lineThrough
                          : null,
                      color: textColor,
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        if (flawSpotted) ...[
          SizedBox(height: 12.h),
          Row(
            children: [
              Expanded(
                child: Text(
                  '2. PICK THE LOGICAL REPAIR WORD:',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: AcademicWordPalette.validEmerald,
                  ),
                ),
              ),
              if (selectedRepair != null && onSpeakRepaired != null)
                Semantics(
                  button: true,
                  label: 'Hear repaired sentence aloud',
                  child: ScaleButton(
                    key: const Key('practice_radar_speak_btn'),
                    debounceDuration: const Duration(milliseconds: 120),
                    onTap: onSpeakRepaired,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: AcademicWordConstants.minTouchTarget,
                        minHeight: AcademicWordConstants.minTouchTarget,
                      ),
                      padding: EdgeInsets.symmetric(horizontal: 10.w),
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(
                          alpha: isDark ? 0.2 : 0.12,
                        ),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.volume_up_rounded,
                            size: 18.r,
                            color: primaryColor,
                          ),
                          SizedBox(width: 4.w),
                          Text(
                            'Hear',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w700,
                              color: primaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 8.h),
          _buildRepairRow(isDark, reduceMotion),
        ],
      ],
    );
  }

  Widget _buildRepairRow(bool isDark, bool reduceMotion) {
    final row = Row(
      children: List.generate(exercise.repairOptions.length, (i) {
        final opt = exercise.repairOptions[i];
        final isSelected = selectedRepair == opt;

        var borderColor = AcademicWordPalette.cardBorder(isDark);
        var bgColor = AcademicWordPalette.cardSurface(isDark);
        if (hasChecked && isSelected) {
          borderColor = isCorrect
              ? AcademicWordPalette.validEmerald
              : AcademicWordPalette.flawRose;
          bgColor = borderColor.withValues(alpha: isDark ? 0.2 : 0.12);
        } else if (isSelected) {
          borderColor = primaryColor;
          bgColor = primaryColor.withValues(alpha: isDark ? 0.2 : 0.1);
        }

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: i < exercise.repairOptions.length - 1 ? 10.w : 0,
            ),
            child: ScaleButton(
              key: Key('practice_radar_repair_$opt'),
              debounceDuration: const Duration(milliseconds: 120),
              onTap: () => onRepairTap(opt),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                constraints: BoxConstraints(
                  minHeight: AcademicWordConstants.minTouchTarget,
                ),
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(color: borderColor, width: 1.6),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        opt,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w800,
                          color: AcademicWordPalette.primaryText(isDark),
                        ),
                      ),
                    ),
                    if (hasChecked && isSelected) ...[
                      SizedBox(width: 6.w),
                      Icon(
                        isCorrect
                            ? Icons.check_circle_rounded
                            : Icons.cancel_rounded,
                        size: 18.r,
                        color: borderColor,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );

    if (reduceMotion) return row;
    return row
        .animate()
        .fadeIn(duration: 240.ms)
        .slideY(begin: 0.08, end: 0, duration: 240.ms);
  }
}
